import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

extension Notification.Name {
  static let meridianOpenSearch = Notification.Name("MeridianOpenSearch")
  static let meridianManagePlaces = Notification.Name("MeridianManagePlaces")
  static let meridianManageWorlds = Notification.Name("MeridianManageWorlds")
  static let meridianShareWorld = Notification.Name("MeridianShareWorld")
  static let meridianOpenWorldDocument = Notification.Name("MeridianOpenWorldDocument")
}

@MainActor
final class NativePresentationCoordinator: NSObject, ObservableObject {
  private let applicationState: ApplicationState
  private let weatherCoordinator: WeatherCoordinator
  private let preferences: NativeInteractionPreferences
  private let clockSurfaceReviewOverrides: ClockSurfaceReviewOverrides?
  private weak var shortcutController: GlobalShortcutController?

  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private var compactPanel: MeridianCompactPanel?
  private var compactHostingController: NSViewController?
  private var expandedWindow: NSWindow?
  private var expandedHostingController: NSViewController?
  private var ambientWindow: NSWindow?
  private var ambientHostingController: NSViewController?
  private var settingsWindow: NSWindow?
  private var settingsHostingController: NSViewController?
  private var importWindow: NSWindow?
  private var importHostingController: NSViewController?
  private var keyMonitor: Any?
  private var outsideClickMonitor: Any?
  private var cancellables: Set<AnyCancellable> = []

  init(
    applicationState: ApplicationState,
    weatherCoordinator: WeatherCoordinator,
    preferences: NativeInteractionPreferences,
    clockSurfaceReviewOverrides: ClockSurfaceReviewOverrides? = nil
  ) {
    self.applicationState = applicationState
    self.weatherCoordinator = weatherCoordinator
    self.preferences = preferences
    self.clockSurfaceReviewOverrides = clockSurfaceReviewOverrides
    super.init()
    configureStatusItem()
    observeMenuBarLabel()
    observeWorldDocuments()
    installKeyboardMonitor()
  }

  func toggleCompactPanel() {
    compactPanel?.isVisible == true ? dismissCompactPanel() : showCompactPanel()
  }

  func attachShortcutController(_ controller: GlobalShortcutController) {
    shortcutController = controller
  }

  func showCompactPanel() {
    guard let button = statusItem.button, compactPanel?.isVisible != true else { return }
    activateApplication()
    let screen = button.window?.screen ?? NSScreen.main
    guard let screen else { return }
    let availableHeight = max(screen.visibleFrame.height - 16, 1)
    let preferredController = makeCompactHostingController(
      visibleRowLimit: CompactPanelStyle.preferredVisibleRows
    )
    let preferredHeight = max(preferredController.view.fittingSize.height, 1)
    let visibleRowLimit = CompactPanelStyle.visibleRowLimit(
      preferredPanelHeight: preferredHeight,
      availablePanelHeight: availableHeight
    )
    let controller = visibleRowLimit == CompactPanelStyle.preferredVisibleRows
      ? preferredController
      : makeCompactHostingController(visibleRowLimit: visibleRowLimit)
    let fittingHeight = min(
      max(controller.view.fittingSize.height, 1),
      availableHeight
    )
    let panel = compactPanel ?? makeCompactPanel()
    compactPanel = panel
    compactHostingController = controller
    panel.contentViewController = controller
    panel.setFrame(
      compactPanelFrame(
        size: NSSize(width: 460, height: fittingHeight),
        button: button,
        screen: screen
      ),
      display: true
    )
    panel.makeKeyAndOrderFront(nil)
    panel.orderFrontRegardless()
    panel.makeKey()
    installPanelMonitors()
  }

  func dismissCompactPanel() {
    guard let panel = compactPanel else { return }
    let controller = compactHostingController
    panel.orderOut(nil)
    removePanelMonitors()
    Task { @MainActor [weak self, weak panel, weak controller] in
      await Task.yield()
      guard
        let self,
        let panel,
        panel.isVisible == false,
        self.compactHostingController === controller
      else {
        return
      }
      panel.contentViewController = NSViewController()
      self.compactHostingController = nil
    }
  }

  func showExpandedWindow() {
    dismissCompactPanel()
    let window = expandedWindow ?? makeExpandedWindow()
    if expandedHostingController == nil {
      let controller = expandedContentController()
      expandedHostingController = controller
      window.contentViewController = controller
    }
    #if DEBUG
    if ProcessInfo.processInfo.arguments.contains("-MeridianM10_5Review") {
      window.setContentSize(StandardWindowPositioning.idealSize)
      window.center()
    } else {
      repairExpandedWindowFrame(window)
    }
    #else
    repairExpandedWindowFrame(window)
    #endif
    activateApplication()
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    window.orderFrontRegardless()
    window.makeKey()
  }

  func showSettings() {
    guard let shortcutController else { return }
    dismissCompactPanel()
    let window = settingsWindow ?? makeSettingsWindow()
    if settingsHostingController == nil {
      let root = NativeInteractionSettingsView()
        .environmentObject(applicationState)
        .environmentObject(preferences)
        .environmentObject(shortcutController)
      let controller = NSHostingController(rootView: root)
      settingsHostingController = controller
      window.contentViewController = controller
    }
    repairSettingsWindowFrame(window)
    activateApplication()
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    window.orderFrontRegardless()
    window.makeKey()
  }

  func showAmbientWindow(reviewOverrides: AmbientReviewOverrides? = nil) {
    dismissCompactPanel()
    let window = ambientWindow ?? makeAmbientWindow()
    let wasVisible = window.isVisible
    if !wasVisible {
      repairAmbientWindowFrame(window)
    }
    if ambientHostingController == nil {
      let root = AmbientDisplayView(reviewOverrides: reviewOverrides)
        .environmentObject(applicationState)
        .environmentObject(weatherCoordinator)
      let controller = NSHostingController(rootView: root)
      ambientHostingController = controller
      window.contentViewController = controller
    }
    activateApplication()
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.makeKeyAndOrderFront(nil)
    window.orderFrontRegardless()
    window.makeKey()
    if !wasVisible {
      Task { @MainActor [weak self, weak window] in
        await Task.yield()
        guard let self, let window, window.isVisible else { return }
        self.repairAmbientWindowFrame(window)
      }
    }
  }

  var ambientWindowIdentity: ObjectIdentifier? {
    ambientWindow.map(ObjectIdentifier.init)
  }

  func showSearch() {
    showExpandedWindow()
    Task { @MainActor in
      await Task.yield()
      NotificationCenter.default.post(name: .meridianOpenSearch, object: nil)
    }
  }

  func showWorldManagement() {
    showExpandedWindow()
    Task { @MainActor in
      await Task.yield()
      NotificationCenter.default.post(name: .meridianManageWorlds, object: nil)
    }
  }

  func showWorldShare() {
    showExpandedWindow()
    Task { @MainActor in
      await Task.yield()
      NotificationCenter.default.post(name: .meridianShareWorld, object: nil)
    }
  }

  func showImportPicker() {
    dismissCompactPanel()
    let panel = NSOpenPanel()
    panel.title = "Import Meridian World"
    panel.prompt = "Preview"
    panel.allowsMultipleSelection = false
    panel.canChooseDirectories = false
    panel.allowedContentTypes = [.meridianWorld]
    activateApplication()
    panel.begin { [weak self] response in
      guard response == .OK, let url = panel.url else { return }
      Task { @MainActor in self?.showWorldImport(url: url) }
    }
  }

  func showWorldImport(url: URL) {
    dismissCompactPanel()
    let isNewWindow = importWindow == nil
    let window = importWindow ?? makeImportWindow()
    let root = WorldImportView(url: url) { [weak self] in self?.closeImportWindow() }
      .environmentObject(applicationState)
    let controller = NSHostingController(rootView: root)
    importHostingController = controller
    window.contentViewController = controller
    if isNewWindow {
      window.setContentSize(
        NSSize(width: WorldImportStyle.idealWidth, height: WorldImportStyle.idealHeight)
      )
    }
    activateApplication()
    if window.isMiniaturized { window.deminiaturize(nil) }
    window.center()
    window.makeKeyAndOrderFront(nil)
    window.orderFrontRegardless()
  }

  private func closeImportWindow() {
    importWindow?.close()
  }

  private func configureStatusItem() {
    guard let button = statusItem.button else { return }
    button.target = self
    button.action = #selector(statusItemPressed)
    button.toolTip = "Meridian — open the world clock"
    button.setAccessibilityLabel("Meridian world clock")
    updateMenuBarLabel()
  }

  private func activateApplication() {
    NSApplication.shared.activate()
    _ = NSRunningApplication.current.activate(options: [.activateAllWindows])
  }

  private func observeMenuBarLabel() {
    Publishers.CombineLatest4(
      applicationState.$selectedDate,
      applicationState.$worlds,
      preferences.$menuBarDisplayMode,
      preferences.$menuBarSavedPlaceID
    )
    .receive(on: RunLoop.main)
    .sink { [weak self] _, _, _, _ in self?.updateMenuBarLabel() }
    .store(in: &cancellables)
  }

  private func observeWorldDocuments() {
    NotificationCenter.default.publisher(for: .meridianOpenWorldDocument)
      .compactMap { $0.userInfo?["url"] as? URL }
      .receive(on: RunLoop.main)
      .sink { [weak self] url in self?.showWorldImport(url: url) }
      .store(in: &cancellables)
  }

  private func updateMenuBarLabel() {
    guard let button = statusItem.button else { return }
    let image = NSImage(systemSymbolName: "globe.americas.fill", accessibilityDescription: nil)
    image?.isTemplate = true
    button.image = image
    button.imageScaling = .scaleProportionallyDown
    let title = MenuBarLabelFormatter.title(
      mode: preferences.menuBarDisplayMode,
      selectedDate: applicationState.selectedDate,
      world: applicationState.activeWorld,
      selectedSavedPlaceID: preferences.menuBarSavedPlaceID
    )
    button.title = title.map { " \($0)" } ?? ""
    button.imagePosition = title == nil ? .imageOnly : .imageLeading
    button.setAccessibilityValue(title ?? "Icon only")
  }

  private func makeCompactHostingController(visibleRowLimit: Int) -> NSViewController {
    let root = WorldSurfaceView(
      presentation: .menuBar,
      onDismiss: { [weak self] in self?.dismissCompactPanel() },
      onOpenExpanded: { [weak self] in self?.showExpandedWindow() },
      onOpenAmbient: { [weak self] in self?.showAmbientWindow() },
      onOpenSettings: { [weak self] in self?.showSettings() },
      onSearch: { [weak self] in self?.showSearch() },
      compactVisibleRowLimit: visibleRowLimit,
      reviewOverrides: clockSurfaceReviewOverrides
    )
    .environmentObject(applicationState)
    .environmentObject(weatherCoordinator)
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    return NSHostingController(rootView: root)
  }

  private func makeCompactPanel() -> MeridianCompactPanel {
    let panel = MeridianCompactPanel(
      contentRect: .zero,
      styleMask: [.titled, .fullSizeContentView, .utilityWindow],
      backing: .buffered,
      defer: false
    )
    panel.title = "Meridian"
    panel.titleVisibility = .hidden
    panel.titlebarAppearsTransparent = true
    panel.standardWindowButton(.closeButton)?.isHidden = true
    panel.standardWindowButton(.miniaturizeButton)?.isHidden = true
    panel.standardWindowButton(.zoomButton)?.isHidden = true
    panel.level = .popUpMenu
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
    panel.backgroundColor = .clear
    panel.hasShadow = true
    panel.isOpaque = false
    panel.hidesOnDeactivate = false
    panel.isMovable = false
    panel.animationBehavior = .none
    panel.becomesKeyOnlyIfNeeded = false
    return panel
  }

  private func compactPanelFrame(
    size: NSSize,
    button: NSStatusBarButton,
    screen: NSScreen
  ) -> NSRect {
    let statusFrame = button.window?.frame ?? NSRect(
      x: screen.visibleFrame.maxX - size.width,
      y: screen.frame.maxY,
      width: 1,
      height: 1
    )
    return PanelPositioning.frame(
      size: size,
      statusFrame: statusFrame,
      visibleFrame: screen.visibleFrame
    )
  }

  private func expandedContentController() -> NSViewController {
    let root = WorldSurfaceView(
      presentation: .window,
      onDismiss: {},
      onOpenExpanded: {},
      onOpenAmbient: { [weak self] in self?.showAmbientWindow() },
      onOpenSettings: { [weak self] in self?.showSettings() },
      onSearch: { [weak self] in self?.showSearch() },
      reviewOverrides: clockSurfaceReviewOverrides
    )
    .environmentObject(applicationState)
    .environmentObject(weatherCoordinator)
    return NSHostingController(rootView: root)
  }

  private func makeExpandedWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1_120, height: 820),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )
    window.title = "Meridian World Clock"
    window.titlebarAppearsTransparent = true
    window.titlebarSeparatorStyle = .none
    window.backgroundColor = NSColor(
      red: CGFloat(MeridianVisualStyle.surfaceRed),
      green: CGFloat(MeridianVisualStyle.surfaceGreen),
      blue: CGFloat(MeridianVisualStyle.surfaceBlue),
      alpha: 1
    )
    window.isReleasedWhenClosed = false
    window.tabbingMode = .disallowed
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenPrimary]
    window.setFrameAutosaveName("MeridianExpandedWindow")
    #if DEBUG
    let usesM105ReviewFrame = ProcessInfo.processInfo.arguments.contains("-MeridianM10_5Review")
    let restoredFrame = !usesM105ReviewFrame && window.setFrameUsingName("MeridianExpandedWindow")
      ? window.frame
      : nil
    #else
    let restoredFrame = window.setFrameUsingName("MeridianExpandedWindow") ? window.frame : nil
    #endif
    if let screen = NSApp.keyWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first {
      window.minSize = StandardWindowPositioning.minimumSize(visibleFrame: screen.visibleFrame)
      window.setFrame(
        StandardWindowPositioning.frame(
          restoredFrame: restoredFrame,
          visibleFrame: screen.visibleFrame
        ),
        display: false
      )
    } else {
      window.minSize = StandardWindowPositioning.preferredMinimumSize
    }
    #if DEBUG
    if usesM105ReviewFrame {
      window.setContentSize(StandardWindowPositioning.idealSize)
      window.center()
    }
    #endif
    window.delegate = self
    expandedWindow = window
    return window
  }

  private func makeSettingsWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: SettingsWindowPositioning.size),
      styleMask: [.titled, .closable],
      backing: .buffered,
      defer: false
    )
    window.title = "Meridian Settings"
    window.isReleasedWhenClosed = false
    window.tabbingMode = .disallowed
    window.collectionBehavior = [.moveToActiveSpace]
    window.setFrameAutosaveName("MeridianSettingsWindow")
    _ = window.setFrameUsingName("MeridianSettingsWindow")
    repairSettingsWindowFrame(window)
    window.delegate = self
    settingsWindow = window
    return window
  }

  private func makeImportWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(
        origin: .zero,
        size: NSSize(width: WorldImportStyle.idealWidth, height: WorldImportStyle.idealHeight)
      ),
      styleMask: [.titled, .closable, .miniaturizable, .resizable],
      backing: .buffered,
      defer: false
    )
    window.title = "Import Meridian World"
    window.isReleasedWhenClosed = false
    window.tabbingMode = .disallowed
    window.collectionBehavior = [.moveToActiveSpace]
    window.appearance = NSAppearance(named: .darkAqua)
    window.backgroundColor = NSColor(
      calibratedRed: MeridianVisualStyle.surfaceRed,
      green: MeridianVisualStyle.surfaceGreen,
      blue: MeridianVisualStyle.surfaceBlue,
      alpha: 1
    )
    window.titlebarSeparatorStyle = .none
    window.minSize = NSSize(
      width: WorldImportStyle.minimumWidth,
      height: WorldImportStyle.minimumHeight
    )
    window.delegate = self
    importWindow = window
    return window
  }

  private func makeAmbientWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: AmbientWindowPositioning.idealSize),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )
    window.title = "Meridian — Living Clock"
    window.titleVisibility = .hidden
    window.titlebarAppearsTransparent = true
    window.titlebarSeparatorStyle = .none
    window.isReleasedWhenClosed = false
    window.tabbingMode = .disallowed
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenPrimary]
    window.setFrameAutosaveName("MeridianAmbientWindow")
    let restoredFrame = window.setFrameUsingName("MeridianAmbientWindow") ? window.frame : nil
    let visibleFrames = NSScreen.screens.map(\.visibleFrame)
    let preferredFrame = (NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame
    window.minSize = AmbientWindowPositioning.minimumSize(
      visibleFrame: preferredFrame ?? visibleFrames.first ?? NSRect(origin: .zero, size: AmbientWindowPositioning.idealSize)
    )
    window.setFrame(
      AmbientWindowPositioning.largestFrame(
        restoredFrame: restoredFrame,
        visibleFrames: visibleFrames,
        preferredVisibleFrame: preferredFrame
      ),
      display: false
    )
    window.delegate = self
    ambientWindow = window
    return window
  }

  private func repairExpandedWindowFrame(_ window: NSWindow) {
    guard let screen = window.screen ?? NSApp.keyWindow?.screen ?? NSScreen.main else { return }
    window.minSize = StandardWindowPositioning.minimumSize(visibleFrame: screen.visibleFrame)
    window.setFrame(
      StandardWindowPositioning.frame(
        restoredFrame: window.frame,
        visibleFrame: screen.visibleFrame
      ),
      display: false
    )
  }

  private func repairSettingsWindowFrame(_ window: NSWindow) {
    guard let screen = window.screen ?? NSApp.keyWindow?.screen ?? NSScreen.main else { return }
    window.minSize = NSSize(
      width: min(SettingsWindowPositioning.size.width, screen.visibleFrame.width),
      height: min(SettingsWindowPositioning.size.height, screen.visibleFrame.height)
    )
    window.setFrame(
      SettingsWindowPositioning.frame(
        restoredFrame: window.frame,
        visibleFrame: screen.visibleFrame
      ),
      display: false
    )
  }

  private func repairAmbientWindowFrame(_ window: NSWindow) {
    let visibleFrames = NSScreen.screens.map(\.visibleFrame)
    let preferredFrame = (window.screen ?? NSApp.keyWindow?.screen ?? NSScreen.main)?.visibleFrame
    guard !visibleFrames.isEmpty || preferredFrame != nil else { return }
    let selectedFrame = AmbientWindowPositioning.screenForRestoredFrame(
      window.frame,
      visibleFrames: visibleFrames,
      preferredVisibleFrame: preferredFrame
    ) ?? preferredFrame!
    window.minSize = AmbientWindowPositioning.minimumSize(visibleFrame: selectedFrame)
    window.setFrame(
      AmbientWindowPositioning.largestFrame(
        restoredFrame: window.frame,
        visibleFrames: visibleFrames,
        preferredVisibleFrame: preferredFrame
      ),
      display: false
    )
  }

  private func installPanelMonitors() {
    removePanelMonitors()
    Task { @MainActor [weak self] in
      try? await Task.sleep(for: .milliseconds(150))
      guard let self, self.compactPanel?.isVisible == true, self.outsideClickMonitor == nil else {
        return
      }
      self.outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(
        matching: [.leftMouseDown, .rightMouseDown]
      ) { [weak self] _ in
        let mouseLocation = NSEvent.mouseLocation
        Task { @MainActor in
          guard let self, let panel = self.compactPanel, panel.isVisible else { return }
          guard PanelClickDismissal.shouldDismiss(
            panelFrame: panel.frame,
            mouseLocation: mouseLocation
          ) else { return }
          self.dismissCompactPanel()
        }
      }
    }
  }

  private func installKeyboardMonitor() {
    keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      guard let self else { return event }
      if event.keyCode == 53, self.compactPanel?.isVisible == true {
        self.dismissCompactPanel()
        return nil
      }
      guard self.compactPanel?.isVisible == true else { return event }
      guard !(self.compactPanel?.firstResponder is NSTextView) else { return event }
      switch event.keyCode {
      case 125:
        return self.moveCompactSelection(direction: 1) ? nil : event
      case 126:
        return self.moveCompactSelection(direction: -1) ? nil : event
      default:
        return event
      }
    }
  }

  private func removePanelMonitors() {
    if let outsideClickMonitor {
      NSEvent.removeMonitor(outsideClickMonitor)
      self.outsideClickMonitor = nil
    }
  }

  private func moveCompactSelection(direction: Int) -> Bool {
    let ids = applicationState.activeWorld.orderedEntries
      .filter { $0.id != applicationState.activeWorld.homeEntryID }
      .map(\.id)
    guard !ids.isEmpty else { return false }
    let currentID: UUID? = if case .saved(let id) = applicationState.focusedPlace?.source {
      id
    } else {
      nil
    }
    let nextID = KeyboardPlaceNavigation.adjacentID(
      in: ids,
      from: currentID,
      direction: direction
    ) ?? (direction > 0 ? ids.first : ids.last)
    guard let nextID else { return false }
    applicationState.focusSavedPlace(id: nextID)
    return true
  }

  @objc private func statusItemPressed() {
    toggleCompactPanel()
  }
}

extension NativePresentationCoordinator: NSWindowDelegate {
  nonisolated func windowWillClose(_ notification: Notification) {
    guard let closingWindow = notification.object as? NSWindow else { return }
    Task { @MainActor [weak self] in
      guard
        let self,
        closingWindow.isVisible == false
      else {
        return
      }
      if self.expandedWindow === closingWindow {
        closingWindow.contentViewController = NSViewController()
        self.expandedHostingController = nil
      } else if self.settingsWindow === closingWindow {
        closingWindow.contentViewController = NSViewController()
        self.settingsHostingController = nil
      } else if self.ambientWindow === closingWindow {
        closingWindow.contentViewController = NSViewController()
        self.ambientHostingController = nil
      } else if self.importWindow === closingWindow {
        closingWindow.contentViewController = NSViewController()
        self.importHostingController = nil
      }
    }
  }
}

private final class MeridianCompactPanel: NSPanel {
  override var canBecomeKey: Bool { true }
  override var canBecomeMain: Bool { false }
}
