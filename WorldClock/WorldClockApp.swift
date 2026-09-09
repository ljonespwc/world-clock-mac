import AppKit
import SwiftUI

@main
struct WorldClockApp: App {
  @NSApplicationDelegateAdaptor(MeridianAppDelegate.self) private var appDelegate
  @StateObject private var applicationState: ApplicationState
  @StateObject private var weatherCoordinator: WeatherCoordinator
  @StateObject private var interactionPreferences: NativeInteractionPreferences
  @StateObject private var presentationCoordinator: NativePresentationCoordinator
  @StateObject private var shortcutController: GlobalShortcutController

  init() {
    let state: ApplicationState
    let weather: WeatherCoordinator
    let clockSurfaceReviewOverrides: ClockSurfaceReviewOverrides?
    #if DEBUG
    let ambientReview: AmbientReviewConfiguration?
    #endif
    #if DEBUG
    ambientReview = AmbientReviewConfiguration(arguments: ProcessInfo.processInfo.arguments)
    let m10Review = M10ReviewConfiguration(arguments: ProcessInfo.processInfo.arguments)
    if let ambientReview {
      state = ambientReview.applicationState
      weather = ambientReview.weatherCoordinator
      clockSurfaceReviewOverrides = nil
    } else if let m10Review {
      state = m10Review.applicationState
      weather = m10Review.weatherCoordinator
      clockSurfaceReviewOverrides = m10Review.clockSurfaceOverrides
    } else if let review = WeatherReviewConfiguration(arguments: ProcessInfo.processInfo.arguments) {
      state = review.applicationState
      weather = review.weatherCoordinator
      clockSurfaceReviewOverrides = nil
    } else {
      state = ApplicationState()
      weather = WeatherCoordinator()
      clockSurfaceReviewOverrides = nil
    }
    #else
    state = ApplicationState()
    weather = WeatherCoordinator()
    clockSurfaceReviewOverrides = nil
    #endif

    let preferences = NativeInteractionPreferences()
    let presentation = NativePresentationCoordinator(
      applicationState: state,
      weatherCoordinator: weather,
      preferences: preferences,
      clockSurfaceReviewOverrides: clockSurfaceReviewOverrides
    )
    let shortcuts = GlobalShortcutController(
      preferences: preferences,
      invocation: { [weak presentation] in presentation?.toggleCompactPanel() }
    )
    presentation.attachShortcutController(shortcuts)
    #if DEBUG
    if let ambientReview {
      Task { @MainActor in
        await Task.yield()
        presentation.showAmbientWindow(reviewOverrides: ambientReview.overrides)
      }
    }
    #endif

    _applicationState = StateObject(wrappedValue: state)
    _weatherCoordinator = StateObject(wrappedValue: weather)
    _interactionPreferences = StateObject(wrappedValue: preferences)
    _presentationCoordinator = StateObject(wrappedValue: presentation)
    _shortcutController = StateObject(wrappedValue: shortcuts)
  }

  var body: some Scene {
    Settings {
      NativeInteractionSettingsView()
        .environmentObject(applicationState)
        .environmentObject(interactionPreferences)
        .environmentObject(shortcutController)
        .environmentObject(weatherCoordinator)
        .environmentObject(presentationCoordinator)
    }
    .commands {
      MeridianCommands(
        applicationState: applicationState,
        presentationCoordinator: presentationCoordinator
      )
    }
  }
}

private struct MeridianCommands: Commands {
  @ObservedObject var applicationState: ApplicationState
  let presentationCoordinator: NativePresentationCoordinator

  var body: some Commands {
    CommandGroup(after: .newItem) {
      Button("Open Mondo") {
        presentationCoordinator.showExpandedWindow()
      }
      .keyboardShortcut("o", modifiers: .command)

      Button("Open Living Clock") {
        presentationCoordinator.showAmbientWindow()
      }
      .keyboardShortcut("a", modifiers: [.command, .shift])

      Divider()

      Button("Open Shared World…") {
        presentationCoordinator.showSharedWorldLink()
      }
      .keyboardShortcut("i", modifiers: [.command, .shift])
    }

    CommandGroup(replacing: .appSettings) {
      Button("Settings…") {
        presentationCoordinator.showSettings()
      }
      .keyboardShortcut(",", modifiers: .command)
    }

    CommandGroup(replacing: .appInfo) {
      Button("About Mondo") {
        presentationCoordinator.showSettings(section: .about)
      }
    }

    CommandMenu("Navigate") {
      Button("Find Place…") {
        presentationCoordinator.showSearch()
      }
      .keyboardShortcut("f", modifiers: .command)

      Divider()

      Button("Places") {
        _ = applicationState.setWorldView(.list)
        presentationCoordinator.showExpandedWindow()
      }
      .keyboardShortcut("1", modifiers: .command)

      Button("Globe") {
        _ = applicationState.setWorldView(.globe)
        presentationCoordinator.showExpandedWindow()
      }
      .keyboardShortcut("2", modifiers: .command)

      Divider()

      Button("Return to Now") {
        applicationState.returnToLive()
      }
      .keyboardShortcut("r", modifiers: .command)
      .disabled(applicationState.selectedInstantMode == .live)
    }

    CommandMenu("World") {
      Button("Manage Worlds…") {
        presentationCoordinator.showWorldManagement()
      }
      .keyboardShortcut("w", modifiers: [.command, .shift])

      Button("Share \(applicationState.activeWorld.name)…") {
        presentationCoordinator.showWorldShare()
      }
      .keyboardShortcut("s", modifiers: [.command, .shift])
    }
  }
}

private final class MeridianAppDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    false
  }

  func application(_ application: NSApplication, open urls: [URL]) {
    guard let url = urls.first(where: {
      SharedWorldImportLink(url: $0) != nil
    }) else { return }
    NotificationCenter.default.post(
      name: .meridianOpenSharedWorld,
      object: nil,
      userInfo: ["url": url]
    )
  }

  func applicationShouldHandleReopen(
    _ sender: NSApplication,
    hasVisibleWindows flag: Bool
  ) -> Bool {
    NotificationCenter.default.post(name: .mondoReopenApplication, object: nil)
    return false
  }
}
