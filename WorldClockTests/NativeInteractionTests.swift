import AppKit
import XCTest
@testable import WorldClock

final class NativeInteractionTests: XCTestCase {
  func testShortcutEncodingDecodingAndValidation() throws {
    let shortcut = GlobalShortcutValue(
      keyCode: 3,
      key: "F",
      modifiers: [.command, .shift]
    )
    try shortcut.validate()
    let data = try JSONEncoder().encode(shortcut)
    XCTAssertEqual(try JSONDecoder().decode(GlobalShortcutValue.self, from: data), shortcut)
    XCTAssertEqual(shortcut.displayName, "⇧⌘F")

    XCTAssertThrowsError(
      try GlobalShortcutValue(keyCode: 3, key: "F", modifiers: []).validate()
    ) { error in
      XCTAssertEqual(error as? GlobalShortcutValidationError, .modifierRequired)
    }
    XCTAssertThrowsError(
      try GlobalShortcutValue(
        keyCode: 3,
        key: "F",
        modifiers: [.control, .option, .command]
      ).validate()
    ) { error in
      XCTAssertEqual(error as? GlobalShortcutValidationError, .voiceOverReserved)
    }
  }

  @MainActor
  func testReplacementFailurePreservesPreviousRegisteredAndPersistedShortcut() {
    let store = InteractionMemoryStore()
    let preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    let registrar = FakeShortcutRegistrar()
    let controller = GlobalShortcutController(
      registrar: registrar,
      preferences: preferences,
      invocation: {}
    )
    let previous = GlobalShortcutValue.defaultValue
    let conflicting = GlobalShortcutValue(keyCode: 3, key: "F", modifiers: [.command])
    registrar.failure = TestRegistrationError.conflict

    XCTAssertFalse(controller.replace(with: conflicting))
    XCTAssertEqual(controller.registeredShortcut, previous)
    XCTAssertEqual(preferences.shortcut, previous)
    XCTAssertEqual(registrar.current, previous)
    XCTAssertNotNil(controller.registrationError)
  }

  @MainActor
  func testDisableResetInvocationAndNoDuplicateRegistration() async {
    let preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: InteractionMemoryStore())
    )
    let registrar = FakeShortcutRegistrar()
    var invocationCount = 0
    var isPanelPresented = false
    let controller = GlobalShortcutController(
      registrar: registrar,
      preferences: preferences,
      invocation: {
        invocationCount += 1
        isPanelPresented.toggle()
      }
    )

    XCTAssertEqual(registrar.registrationCount, 1)
    XCTAssertTrue(controller.replace(with: .defaultValue))
    XCTAssertEqual(registrar.registrationCount, 1)

    registrar.handler?()
    await Task.yield()
    XCTAssertEqual(invocationCount, 1)
    XCTAssertTrue(isPanelPresented)

    registrar.handler?()
    await Task.yield()
    XCTAssertEqual(invocationCount, 2)
    XCTAssertFalse(isPanelPresented)

    controller.disable()
    XCTAssertNil(controller.registeredShortcut)
    XCTAssertNil(preferences.shortcut)

    controller.reset()
    XCTAssertEqual(controller.registeredShortcut, .defaultValue)
    XCTAssertEqual(preferences.shortcut, .defaultValue)
  }

  @MainActor
  func testDisabledAndResetShortcutPersistAcrossPreferenceRecreation() {
    let store = InteractionMemoryStore()
    var preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    var controller: GlobalShortcutController? = GlobalShortcutController(
      registrar: FakeShortcutRegistrar(),
      preferences: preferences,
      invocation: {}
    )
    controller?.disable()
    controller = nil

    preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    XCTAssertNil(preferences.shortcut)

    controller = GlobalShortcutController(
      registrar: FakeShortcutRegistrar(),
      preferences: preferences,
      invocation: {}
    )
    controller?.reset()
    controller = nil

    let restored = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    XCTAssertEqual(restored.shortcut, .defaultValue)
  }

  func testPersistenceMigratesV1AndRepairsCorruption() throws {
    let migratedStore = InteractionMemoryStore()
    migratedStore.data = try JSONSerialization.data(withJSONObject: [
      "version": 1,
      "shortcutKeyCode": 49,
      "shortcutKey": "Space",
      "shortcutModifiers": ShortcutModifiers.option.rawValue,
      "menuBarDisplayMode": "localTime",
    ])
    let migrated = NativeInteractionPreferencesPersistence(store: migratedStore).restore()
    XCTAssertEqual(migrated.version, NativeInteractionPreferencesSnapshot.currentVersion)
    XCTAssertEqual(migrated.shortcut, .defaultValue)
    XCTAssertEqual(migrated.menuBarDisplayMode, .localTime)

    let corruptStore = InteractionMemoryStore()
    corruptStore.data = Data("not json".utf8)
    XCTAssertEqual(
      NativeInteractionPreferencesPersistence(store: corruptStore).restore(),
      .defaults
    )
    XCTAssertNotEqual(corruptStore.data, Data("not json".utf8))
  }

  @MainActor
  func testMenuBarModeAndPlacePersistAcrossPreferenceRecreation() {
    let store = InteractionMemoryStore()
    var preferences: NativeInteractionPreferences? = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    XCTAssertTrue(preferences?.setMenuBarDisplayMode(.savedPlaceTime) == true)
    XCTAssertTrue(
      preferences?.setMenuBarSavedPlaceID(PersistedApplicationData.londonID) == true
    )
    preferences = nil

    let restored = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: store)
    )
    XCTAssertEqual(restored.menuBarDisplayMode, .savedPlaceTime)
    XCTAssertEqual(restored.menuBarSavedPlaceID, PersistedApplicationData.londonID)
  }

  func testMenuBarFormattingUsesCanonicalDateClockFormatAndSavedPlaceIdentity() {
    var world = PersistedApplicationData.seed.worlds[0]
    world.viewPreferences.clockFormat = .twentyFourHour
    let date = Date(timeIntervalSince1970: 1_767_225_600)

    XCTAssertNil(
      MenuBarLabelFormatter.title(
        mode: .iconOnly,
        selectedDate: date,
        world: world,
        selectedSavedPlaceID: nil
      )
    )
    let remote = MenuBarLabelFormatter.title(
      mode: .savedPlaceTime,
      selectedDate: date,
      world: world,
      selectedSavedPlaceID: PersistedApplicationData.tokyoID
    )
    XCTAssertTrue(remote?.hasPrefix("Tokyo ") == true)
    XCTAssertFalse(remote?.contains("AM") == true)
    XCTAssertFalse(remote?.contains("PM") == true)

    XCTAssertEqual(
      MenuBarLabelFormatter.title(
        mode: .localTime,
        selectedDate: date,
        world: world,
        selectedSavedPlaceID: nil
      ),
      WorldTime.timeString(
        at: date,
        in: .current,
        clockFormat: .twentyFourHour
      )
    )
  }

  func testMenuBarItemUsesTheAcceptedMondoColourMark() {
    XCTAssertEqual(MenuBarItemStyle.assetName, "MondoMenuBarIcon")
    XCTAssertEqual(MenuBarItemStyle.iconPointSize, 18)
    XCTAssertEqual(MenuBarItemStyle.titlePointSize, 12)

    let image = MenuBarItemStyle.symbolImage()
    XCTAssertNotNil(image)
    XCTAssertFalse(image?.isTemplate ?? true)
    XCTAssertEqual(image?.size, NSSize(width: 18, height: 18))

    let bitmap = image?.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:))
    XCTAssertLessThan(bitmap?.colorAt(x: 0, y: 0)?.alphaComponent ?? 1, 0.05)
    XCTAssertGreaterThan(bitmap?.colorAt(x: 9, y: 9)?.alphaComponent ?? 0, 0.95)
  }

  func testKeyboardPlaceAndSearchNavigationClampAtVisibleEdges() {
    let ids = [UUID(), UUID(), UUID()]
    XCTAssertEqual(KeyboardPlaceNavigation.adjacentID(in: ids, from: nil, direction: 1), ids[0])
    XCTAssertEqual(KeyboardPlaceNavigation.adjacentID(in: ids, from: ids[0], direction: -1), ids[0])
    XCTAssertEqual(KeyboardPlaceNavigation.adjacentID(in: ids, from: ids[1], direction: 1), ids[2])
    XCTAssertEqual(KeyboardPlaceNavigation.adjacentID(in: ids, from: ids[2], direction: 1), ids[2])

    let results = ["a", "b", "c"]
    XCTAssertEqual(SearchResultSelection.adjacentID(in: results, from: nil, direction: -1), "c")
    XCTAssertEqual(SearchResultSelection.adjacentID(in: results, from: "b", direction: -1), "a")
  }

  func testPanelPositioningClampsToSecondaryDisplayVisibleFrames() {
    let size = NSSize(width: 460, height: 762)
    let leftVisibleFrame = NSRect(x: -1_920, y: 0, width: 1_920, height: 1_055)
    let leftFrame = PanelPositioning.frame(
      size: size,
      statusFrame: NSRect(x: -110, y: 1_055, width: 20, height: 25),
      visibleFrame: leftVisibleFrame
    )
    XCTAssertGreaterThanOrEqual(leftFrame.minX, leftVisibleFrame.minX + 8)
    XCTAssertLessThanOrEqual(leftFrame.maxX, leftVisibleFrame.maxX - 8)
    XCTAssertGreaterThanOrEqual(leftFrame.minY, leftVisibleFrame.minY)
    XCTAssertLessThanOrEqual(leftFrame.maxY, leftVisibleFrame.maxY)

    let lowerVisibleFrame = NSRect(x: 0, y: -1_056, width: 1_920, height: 1_056)
    let lowerFrame = PanelPositioning.frame(
      size: size,
      statusFrame: NSRect(x: 1_880, y: -24, width: 20, height: 24),
      visibleFrame: lowerVisibleFrame
    )
    XCTAssertGreaterThanOrEqual(lowerFrame.minX, lowerVisibleFrame.minX + 8)
    XCTAssertLessThanOrEqual(lowerFrame.maxX, lowerVisibleFrame.maxX - 8)
    XCTAssertGreaterThanOrEqual(lowerFrame.minY, lowerVisibleFrame.minY)
    XCTAssertLessThanOrEqual(lowerFrame.maxY, lowerVisibleFrame.maxY)
  }

  func testStandardWindowFitsShortVisibleFrameAndKeepsMargins() {
    let visible = NSRect(x: 0, y: 25, width: 1_280, height: 675)
    let frame = StandardWindowPositioning.frame(restoredFrame: nil, visibleFrame: visible)

    XCTAssertEqual(frame.height, 643)
    XCTAssertGreaterThanOrEqual(frame.minX, visible.minX + 16)
    XCTAssertLessThanOrEqual(frame.maxX, visible.maxX - 16)
    XCTAssertGreaterThanOrEqual(frame.minY, visible.minY + 16)
    XCTAssertLessThanOrEqual(frame.maxY, visible.maxY - 16)
  }

  func testStandardWindowClampsRestoredFrameOnNegativeOriginDisplay() {
    let visible = NSRect(x: -1_920, y: 0, width: 1_920, height: 1_055)
    let restored = NSRect(x: -2_500, y: -300, width: 1_400, height: 1_200)
    let frame = StandardWindowPositioning.frame(
      restoredFrame: restored,
      visibleFrame: visible
    )

    XCTAssertGreaterThanOrEqual(frame.minX, visible.minX + 16)
    XCTAssertLessThanOrEqual(frame.maxX, visible.maxX - 16)
    XCTAssertGreaterThanOrEqual(frame.minY, visible.minY + 16)
    XCTAssertLessThanOrEqual(frame.maxY, visible.maxY - 16)
  }

  func testStandardWindowClampsRestoredFrameAndExpandsSmallOpeningSize() {
    let visible = NSRect(x: 0, y: -1_056, width: 1_920, height: 1_056)
    let restored = NSRect(x: 1_800, y: -1_300, width: 500, height: 400)
    let frame = StandardWindowPositioning.frame(
      restoredFrame: restored,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.width, StandardWindowPositioning.idealSize.width)
    XCTAssertEqual(frame.height, StandardWindowPositioning.idealSize.height)
    XCTAssertGreaterThanOrEqual(frame.minX, visible.minX + 16)
    XCTAssertLessThanOrEqual(frame.maxX, visible.maxX - 16)
    XCTAssertGreaterThanOrEqual(frame.minY, visible.minY + 16)
    XCTAssertLessThanOrEqual(frame.maxY, visible.maxY - 16)
  }

  func testStandardWindowKeepsRestoredTopEdgeWhenExpandingOpeningHeight() {
    let visible = NSRect(x: 0, y: 25, width: 1_920, height: 1_055)
    let restored = NSRect(x: 400, y: 361, width: 1_120, height: 600)
    let frame = StandardWindowPositioning.frame(
      restoredFrame: restored,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.height, StandardWindowPositioning.idealSize.height)
    XCTAssertEqual(frame.maxY, restored.maxY)
  }

  func testStandardWindowKeepsLargerRestoredSize() {
    let visible = NSRect(x: 0, y: 25, width: 2_560, height: 1_415)
    let restored = NSRect(x: 300, y: 185, width: 1_420, height: 1_120)
    let frame = StandardWindowPositioning.frame(
      restoredFrame: restored,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.size, restored.size)
  }

  func testSettingsWindowRepairsZeroWidthOffscreenAutosaveFrame() {
    let visible = NSRect(x: 0, y: 90, width: 3_840, height: 1_480)
    let corrupted = NSRect(x: 1_660, y: 1_538, width: 0, height: 32)
    let frame = SettingsWindowPositioning.frame(
      restoredFrame: corrupted,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.size, SettingsWindowPositioning.size)
    XCTAssertGreaterThanOrEqual(frame.minX, visible.minX + 16)
    XCTAssertLessThanOrEqual(frame.maxX, visible.maxX - 16)
    XCTAssertGreaterThanOrEqual(frame.minY, visible.minY + 16)
    XCTAssertLessThanOrEqual(frame.maxY, visible.maxY - 16)
  }

  func testSettingsWindowCentersWithoutRestoredFrame() {
    let visible = NSRect(x: -1_920, y: 0, width: 1_920, height: 1_055)
    let frame = SettingsWindowPositioning.frame(
      restoredFrame: nil,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.size, SettingsWindowPositioning.size)
    XCTAssertEqual(frame.midX, visible.midX, accuracy: 0.001)
    XCTAssertEqual(frame.midY, visible.midY, accuracy: 0.001)
  }

  func testSettingsWindowExpandsAnOlderSmallRestoredFrame() {
    let visible = NSRect(x: 0, y: 25, width: 2_560, height: 1_415)
    let restored = NSRect(x: 740, y: 720, width: 520, height: 390)
    let frame = SettingsWindowPositioning.frame(
      restoredFrame: restored,
      visibleFrame: visible
    )

    XCTAssertEqual(frame.size, SettingsWindowPositioning.size)
    XCTAssertEqual(frame.maxY, restored.maxY, accuracy: 0.001)
  }

  func testPanelClickDismissalKeepsEveryInsideClickAlive() {
    let panel = NSRect(x: 3_259, y: 756, width: 460, height: 808)

    XCTAssertFalse(
      PanelClickDismissal.shouldDismiss(
        panelFrame: panel,
        mouseLocation: NSPoint(x: 3_663, y: 782)
      )
    )
    XCTAssertFalse(
      PanelClickDismissal.shouldDismiss(
        panelFrame: panel,
        mouseLocation: NSPoint(x: panel.midX, y: panel.midY)
      )
    )
    XCTAssertTrue(
      PanelClickDismissal.shouldDismiss(
        panelFrame: panel,
        mouseLocation: NSPoint(x: panel.minX - 1, y: panel.midY)
      )
    )
  }

  @MainActor
  func testKeyboardSelectionAndViewCommandsUseCanonicalApplicationState() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: NativeInteractionWorldStore()),
      startsLiveClock: false
    )
    state.focusSavedPlace(id: PersistedApplicationData.londonID)
    XCTAssertEqual(state.focusedPlace?.source, .saved(PersistedApplicationData.londonID))
    XCTAssertTrue(state.setWorldView(WorldView.globe))
    XCTAssertEqual(state.activeWorld.viewPreferences.lastUsedView, WorldView.globe)
    XCTAssertTrue(state.setWorldView(WorldView.list))
    XCTAssertEqual(state.activeWorld.viewPreferences.lastUsedView, WorldView.list)
  }

  @MainActor
  func testUnsavedSearchAddAndReturnToNowUseCanonicalApplicationState() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let state = ApplicationState(
      persistence: WorldPersistence(store: NativeInteractionWorldStore()),
      startsLiveClock: false,
      nowProvider: { now }
    )
    let paris = PlaceSearchResult(
      id: "keyboard-paris",
      name: "Paris",
      city: "Paris",
      context: "France",
      timeZoneIdentifier: "Europe/Paris",
      coordinates: WorldCoordinates(latitude: 48.8566, longitude: 2.3522)
    )

    state.focusSearchResult(paris)
    XCTAssertEqual(state.focusedPlace?.source, .search("keyboard-paris"))
    XCTAssertTrue(state.setWorldView(.globe))

    let savedID = try XCTUnwrap(state.addPlace(paris))
    XCTAssertEqual(state.focusedPlace?.source, .saved(savedID))
    XCTAssertTrue(state.activeWorld.entries.contains { $0.id == savedID })

    state.explore(now.addingTimeInterval(3_600))
    XCTAssertEqual(state.selectedInstantMode, .exploring)
    state.returnToLive()
    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertEqual(state.selectedDate, now)
    XCTAssertEqual(state.focusedPlace?.source, .saved(savedID))
    XCTAssertEqual(state.activeWorld.viewPreferences.lastUsedView, .globe)
  }

  @MainActor
  func testRegistrarCallbackDoesNotRetainShortcutController() {
    let registrar = FakeShortcutRegistrar()
    weak var weakController: GlobalShortcutController?

    do {
      let controller = GlobalShortcutController(
        registrar: registrar,
        preferences: NativeInteractionPreferences(
          persistence: NativeInteractionPreferencesPersistence(
            store: InteractionMemoryStore()
          )
        ),
        invocation: {}
      )
      weakController = controller
      XCTAssertNotNil(weakController)
    }

    XCTAssertNil(weakController)
    registrar.handler?()
  }
}

private final class InteractionMemoryStore: NativeInteractionDataStore {
  var data: Data?
  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private final class NativeInteractionWorldStore: WorldDataStore {
  private var data: Data?
  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private enum TestRegistrationError: Error {
  case conflict
}

private final class FakeShortcutRegistrar: GlobalShortcutRegistering {
  var handler: (() -> Void)?
  var current: GlobalShortcutValue?
  var failure: Error?
  var registrationCount = 0

  func register(_ shortcut: GlobalShortcutValue) throws {
    if let failure {
      self.failure = nil
      throw failure
    }
    current = shortcut
    registrationCount += 1
  }

  func unregister() {
    current = nil
  }
}
