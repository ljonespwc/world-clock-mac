import AppKit
import Combine
import Foundation

struct ShortcutModifiers: OptionSet, Codable, Equatable, Hashable, Sendable {
  let rawValue: UInt

  static let command = ShortcutModifiers(rawValue: 1 << 0)
  static let option = ShortcutModifiers(rawValue: 1 << 1)
  static let control = ShortcutModifiers(rawValue: 1 << 2)
  static let shift = ShortcutModifiers(rawValue: 1 << 3)

  static let supported: ShortcutModifiers = [.command, .option, .control, .shift]

  var displayPrefix: String {
    var result = ""
    if contains(.control) { result += "⌃" }
    if contains(.option) { result += "⌥" }
    if contains(.shift) { result += "⇧" }
    if contains(.command) { result += "⌘" }
    return result
  }

  init(rawValue: UInt) {
    self.rawValue = rawValue
  }

  init(eventFlags: NSEvent.ModifierFlags) {
    var value: ShortcutModifiers = []
    let flags = eventFlags.intersection(.deviceIndependentFlagsMask)
    if flags.contains(.command) { value.insert(.command) }
    if flags.contains(.option) { value.insert(.option) }
    if flags.contains(.control) { value.insert(.control) }
    if flags.contains(.shift) { value.insert(.shift) }
    self = value
  }
}

enum GlobalShortcutValidationError: Error, Equatable, LocalizedError {
  case modifierRequired
  case voiceOverReserved
  case unsupportedKey

  var errorDescription: String? {
    switch self {
    case .modifierRequired:
      "Include Command, Option, Control, or Shift. Modifierless shortcuts are not allowed."
    case .voiceOverReserved:
      "Control–Option combinations are reserved for VoiceOver. Choose another shortcut."
    case .unsupportedKey:
      "That key cannot be used as Mondo’s global shortcut."
    }
  }
}

struct GlobalShortcutValue: Codable, Equatable, Hashable, Sendable {
  static let defaultValue = GlobalShortcutValue(
    keyCode: 49,
    key: "Space",
    modifiers: [.option]
  )

  let keyCode: UInt32
  let key: String
  let modifiers: ShortcutModifiers

  var displayName: String {
    modifiers.displayPrefix + key
  }

  func validate() throws {
    guard !modifiers.intersection(.supported).isEmpty else {
      throw GlobalShortcutValidationError.modifierRequired
    }
    guard !(modifiers.contains(.control) && modifiers.contains(.option)) else {
      throw GlobalShortcutValidationError.voiceOverReserved
    }
    guard !key.isEmpty, keyCode != 53 else {
      throw GlobalShortcutValidationError.unsupportedKey
    }
  }

  static func recorded(from event: NSEvent) throws -> GlobalShortcutValue {
    let modifiers = ShortcutModifiers(eventFlags: event.modifierFlags)
    let key = keyName(
      keyCode: event.keyCode,
      characters: event.charactersIgnoringModifiers
    )
    let value = GlobalShortcutValue(
      keyCode: UInt32(event.keyCode),
      key: key,
      modifiers: modifiers
    )
    try value.validate()
    return value
  }

  static func keyName(keyCode: UInt16, characters: String?) -> String {
    switch keyCode {
    case 36: return "Return"
    case 48: return "Tab"
    case 49: return "Space"
    case 51: return "Delete"
    case 115: return "Home"
    case 116: return "Page Up"
    case 117: return "Forward Delete"
    case 119: return "End"
    case 121: return "Page Down"
    case 123: return "←"
    case 124: return "→"
    case 125: return "↓"
    case 126: return "↑"
    default:
      let trimmed = (characters ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
      return trimmed.isEmpty ? "" : trimmed.uppercased()
    }
  }
}

enum MenuBarDisplayMode: String, Codable, CaseIterable, Identifiable, Sendable {
  case iconOnly
  case localTime
  case savedPlaceTime

  var id: String { rawValue }

  var title: String {
    switch self {
    case .iconOnly: "Icon only"
    case .localTime: "Local time"
    case .savedPlaceTime: "Saved place time"
    }
  }
}

enum MenuBarItemStyle {
  static let assetName = "MondoMenuBarIcon"
  static let iconPointSize: CGFloat = 18
  static let titlePointSize: CGFloat = 12

  static func symbolImage() -> NSImage? {
    if let image = NSImage(named: assetName)?.copy() as? NSImage {
      image.size = NSSize(width: iconPointSize, height: iconPointSize)
      image.isTemplate = false
      return image
    }

    guard let image = NSImage(
      systemSymbolName: "globe.americas.fill",
      accessibilityDescription: nil
    ) else { return nil }
    let size = NSImage.SymbolConfiguration(
      pointSize: 17,
      weight: .semibold
    )
    let palette = NSImage.SymbolConfiguration(paletteColors: [
      NSColor(
        calibratedRed: MeridianVisualStyle.accentRed,
        green: MeridianVisualStyle.accentGreen,
        blue: MeridianVisualStyle.accentBlue,
        alpha: 1
      ),
      NSColor(calibratedRed: 0.22, green: 0.53, blue: 0.90, alpha: 1),
    ])
    let configured = image.withSymbolConfiguration(size.applying(palette))
    configured?.isTemplate = false
    return configured
  }
}

struct NativeInteractionPreferencesSnapshot: Codable, Equatable, Sendable {
  static let currentVersion = 2

  var version: Int
  var shortcut: GlobalShortcutValue?
  var menuBarDisplayMode: MenuBarDisplayMode
  var menuBarSavedPlaceID: UUID?

  static let defaults = NativeInteractionPreferencesSnapshot(
    version: currentVersion,
    shortcut: .defaultValue,
    menuBarDisplayMode: .iconOnly,
    menuBarSavedPlaceID: nil
  )

  var isValid: Bool {
    guard version == Self.currentVersion else { return false }
    do {
      try shortcut?.validate()
      return true
    } catch {
      return false
    }
  }
}

private struct NativeInteractionPreferencesV1: Codable {
  var version: Int
  var shortcutKeyCode: UInt32?
  var shortcutKey: String?
  var shortcutModifiers: UInt?
  var menuBarDisplayMode: MenuBarDisplayMode?
  var menuBarSavedPlaceID: UUID?
}

protocol NativeInteractionDataStore {
  func loadData() throws -> Data?
  func saveData(_ data: Data) throws
}

struct UserDefaultsNativeInteractionDataStore: NativeInteractionDataStore {
  static let storageKey = "worldClock.nativeInteractionPreferences.v2"
  var defaults: UserDefaults = .standard

  func loadData() throws -> Data? {
    defaults.data(forKey: Self.storageKey)
  }

  func saveData(_ data: Data) throws {
    defaults.set(data, forKey: Self.storageKey)
  }
}

struct NativeInteractionPreferencesPersistence {
  private let store: any NativeInteractionDataStore
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()

  init(store: any NativeInteractionDataStore = UserDefaultsNativeInteractionDataStore()) {
    self.store = store
  }

  func restore() -> NativeInteractionPreferencesSnapshot {
    do {
      guard let data = try store.loadData() else { return repairWithDefaults() }
      if
        let snapshot = try? decoder.decode(NativeInteractionPreferencesSnapshot.self, from: data),
        snapshot.isValid
      {
        return snapshot
      }
      if let migrated = migrateV1(data), migrated.isValid {
        _ = save(migrated)
        return migrated
      }
      return repairWithDefaults()
    } catch {
      return repairWithDefaults()
    }
  }

  @discardableResult
  func save(_ snapshot: NativeInteractionPreferencesSnapshot) -> Bool {
    guard snapshot.isValid else { return false }
    do {
      try store.saveData(try encoder.encode(snapshot))
      return true
    } catch {
      return false
    }
  }

  private func migrateV1(_ data: Data) -> NativeInteractionPreferencesSnapshot? {
    guard
      let legacy = try? decoder.decode(NativeInteractionPreferencesV1.self, from: data),
      legacy.version == 1
    else { return nil }

    let shortcut: GlobalShortcutValue?
    if
      let keyCode = legacy.shortcutKeyCode,
      let key = legacy.shortcutKey,
      let modifierRawValue = legacy.shortcutModifiers
    {
      shortcut = GlobalShortcutValue(
        keyCode: keyCode,
        key: key,
        modifiers: ShortcutModifiers(rawValue: modifierRawValue)
      )
    } else {
      shortcut = nil
    }
    return NativeInteractionPreferencesSnapshot(
      version: NativeInteractionPreferencesSnapshot.currentVersion,
      shortcut: shortcut,
      menuBarDisplayMode: legacy.menuBarDisplayMode ?? .iconOnly,
      menuBarSavedPlaceID: legacy.menuBarSavedPlaceID
    )
  }

  private func repairWithDefaults() -> NativeInteractionPreferencesSnapshot {
    _ = save(.defaults)
    return .defaults
  }
}

@MainActor
final class NativeInteractionPreferences: ObservableObject {
  @Published private(set) var shortcut: GlobalShortcutValue?
  @Published private(set) var menuBarDisplayMode: MenuBarDisplayMode
  @Published private(set) var menuBarSavedPlaceID: UUID?

  private let persistence: NativeInteractionPreferencesPersistence

  init(persistence: NativeInteractionPreferencesPersistence = NativeInteractionPreferencesPersistence()) {
    self.persistence = persistence
    let restored = persistence.restore()
    shortcut = restored.shortcut
    menuBarDisplayMode = restored.menuBarDisplayMode
    menuBarSavedPlaceID = restored.menuBarSavedPlaceID
  }

  @discardableResult
  func setMenuBarDisplayMode(_ mode: MenuBarDisplayMode) -> Bool {
    persist(shortcut: shortcut, mode: mode, placeID: menuBarSavedPlaceID)
  }

  @discardableResult
  func setMenuBarSavedPlaceID(_ id: UUID?) -> Bool {
    persist(shortcut: shortcut, mode: menuBarDisplayMode, placeID: id)
  }

  @discardableResult
  func commitShortcut(_ value: GlobalShortcutValue?) -> Bool {
    persist(shortcut: value, mode: menuBarDisplayMode, placeID: menuBarSavedPlaceID)
  }

  private func persist(
    shortcut: GlobalShortcutValue?,
    mode: MenuBarDisplayMode,
    placeID: UUID?
  ) -> Bool {
    let snapshot = NativeInteractionPreferencesSnapshot(
      version: NativeInteractionPreferencesSnapshot.currentVersion,
      shortcut: shortcut,
      menuBarDisplayMode: mode,
      menuBarSavedPlaceID: placeID
    )
    guard persistence.save(snapshot) else { return false }
    self.shortcut = shortcut
    menuBarDisplayMode = mode
    menuBarSavedPlaceID = placeID
    return true
  }
}

enum KeyboardPlaceNavigation {
  static func adjacentID(in ids: [UUID], from current: UUID?, direction: Int) -> UUID? {
    guard !ids.isEmpty else { return nil }
    guard let current, let index = ids.firstIndex(of: current) else {
      return direction < 0 ? ids.last : ids.first
    }
    return ids[min(max(index + direction, 0), ids.count - 1)]
  }
}

enum SearchResultSelection {
  static func adjacentID(
    in ids: [String],
    from current: String?,
    direction: Int
  ) -> String? {
    guard !ids.isEmpty else { return nil }
    guard let current, let index = ids.firstIndex(of: current) else {
      return direction < 0 ? ids.last : ids.first
    }
    return ids[min(max(index + direction, 0), ids.count - 1)]
  }
}

enum PanelPositioning {
  static func frame(
    size: NSSize,
    statusFrame: NSRect,
    visibleFrame: NSRect
  ) -> NSRect {
    let horizontalMargin: CGFloat = 8
    let proposedX = statusFrame.midX - size.width / 2
    let x = min(
      max(proposedX, visibleFrame.minX + horizontalMargin),
      visibleFrame.maxX - size.width - horizontalMargin
    )
    let y = min(
      statusFrame.minY - size.height - 6,
      visibleFrame.maxY - size.height
    )
    return NSRect(
      x: x,
      y: max(y, visibleFrame.minY),
      width: size.width,
      height: size.height
    )
  }
}

enum StandardWindowPositioning {
  static let idealSize = NSSize(width: 1_120, height: 920)
  static let preferredMinimumSize = NSSize(width: 900, height: 600)

  static func minimumSize(visibleFrame: NSRect, margin: CGFloat = 16) -> NSSize {
    NSSize(
      width: min(preferredMinimumSize.width, max(1, visibleFrame.width - margin * 2)),
      height: min(preferredMinimumSize.height, max(1, visibleFrame.height - margin * 2))
    )
  }

  static func frame(
    restoredFrame: NSRect?,
    visibleFrame: NSRect,
    margin: CGFloat = 16
  ) -> NSRect {
    let available = visibleFrame.insetBy(dx: margin, dy: margin)
    let candidate: NSRect
    if let restoredFrame {
      let openingWidth = max(restoredFrame.width, idealSize.width)
      let openingHeight = max(restoredFrame.height, idealSize.height)
      candidate = NSRect(
        x: restoredFrame.minX,
        y: restoredFrame.maxY - openingHeight,
        width: openingWidth,
        height: openingHeight
      )
    } else {
      candidate = NSRect(
        x: available.midX - idealSize.width / 2,
        y: available.midY - idealSize.height / 2,
        width: idealSize.width,
        height: idealSize.height
      )
    }
    let minimum = minimumSize(visibleFrame: visibleFrame, margin: margin)
    let width = min(max(candidate.width, minimum.width), max(available.width, 1))
    let height = min(max(candidate.height, minimum.height), max(available.height, 1))
    let x = min(max(candidate.minX, available.minX), available.maxX - width)
    let y = min(max(candidate.minY, available.minY), available.maxY - height)
    return NSRect(x: x, y: y, width: width, height: height)
  }
}

enum SettingsWindowPositioning {
  static let size = NSSize(
    width: SettingsAboutStyle.idealWidth,
    height: SettingsAboutStyle.idealHeight
  )
  static let minimumSize = NSSize(
    width: SettingsAboutStyle.minimumWidth,
    height: SettingsAboutStyle.minimumHeight
  )

  static func frame(
    restoredFrame: NSRect?,
    visibleFrame: NSRect,
    margin: CGFloat = 16
  ) -> NSRect {
    let available = visibleFrame.insetBy(dx: margin, dy: margin)
    let minimumWidth = min(minimumSize.width, max(available.width, 1))
    let minimumHeight = min(minimumSize.height, max(available.height, 1))
    let usableRestoredFrame = restoredFrame.flatMap { frame in
      frame.width >= 1 && frame.height >= 1 ? frame : nil
    }
    let candidate: NSRect
    if let usableRestoredFrame {
      let openingWidth = max(usableRestoredFrame.width, size.width)
      let openingHeight = max(usableRestoredFrame.height, size.height)
      candidate = NSRect(
        x: usableRestoredFrame.minX,
        y: usableRestoredFrame.maxY - openingHeight,
        width: openingWidth,
        height: openingHeight
      )
    } else {
      candidate = NSRect(
        x: available.midX - size.width / 2,
        y: available.midY - size.height / 2,
        width: size.width,
        height: size.height
      )
    }
    let width = min(max(candidate.width, minimumWidth), max(available.width, 1))
    let height = min(max(candidate.height, minimumHeight), max(available.height, 1))
    let x = min(max(candidate.minX, available.minX), available.maxX - width)
    let y = min(max(candidate.minY, available.minY), available.maxY - height)
    return NSRect(x: x, y: y, width: width, height: height)
  }
}

enum PanelClickDismissal {
  static func shouldDismiss(panelFrame: NSRect, mouseLocation: NSPoint) -> Bool {
    !panelFrame.contains(mouseLocation)
  }
}

enum MenuBarLabelFormatter {
  static func title(
    mode: MenuBarDisplayMode,
    selectedDate: Date,
    world: World,
    selectedSavedPlaceID: UUID?,
    localTimeZone: TimeZone = .autoupdatingCurrent
  ) -> String? {
    switch mode {
    case .iconOnly:
      return nil
    case .localTime:
      return WorldTime.timeString(
        at: selectedDate,
        in: localTimeZone,
        clockFormat: world.viewPreferences.clockFormat
      )
    case .savedPlaceTime:
      let candidates = world.orderedEntries.filter { $0.id != world.homeEntryID }
      guard
        let entry = candidates.first(where: { $0.id == selectedSavedPlaceID }) ?? candidates.first,
        let timeZone = entry.timeZone
      else { return nil }
      let shortName = String(entry.displayName.prefix(12))
      let time = WorldTime.timeString(
        at: selectedDate,
        in: timeZone,
        clockFormat: world.viewPreferences.clockFormat
      )
      return "\(shortName) \(time)"
    }
  }
}
