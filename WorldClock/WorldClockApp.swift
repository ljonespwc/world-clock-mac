import AppKit
import SwiftUI

@main
struct WorldClockApp: App {
  @NSApplicationDelegateAdaptor(MeridianAppDelegate.self) private var appDelegate
  @StateObject private var applicationState: ApplicationState
  @StateObject private var weatherCoordinator: WeatherCoordinator
  @State private var isMenuBarExtraInserted = true

  init() {
    #if DEBUG
    if let review = WeatherReviewConfiguration(arguments: ProcessInfo.processInfo.arguments) {
      _applicationState = StateObject(wrappedValue: review.applicationState)
      _weatherCoordinator = StateObject(wrappedValue: review.weatherCoordinator)
      return
    }
    #endif
    _applicationState = StateObject(wrappedValue: ApplicationState())
    _weatherCoordinator = StateObject(wrappedValue: WeatherCoordinator())
  }

  var body: some Scene {
    MenuBarExtra(
      "Meridian",
      systemImage: "globe.americas.fill",
      isInserted: $isMenuBarExtraInserted
    ) {
      WorldSurfaceView(presentation: .menuBar)
        .environmentObject(applicationState)
        .environmentObject(weatherCoordinator)
    }
    .menuBarExtraStyle(.window)

    Window("Meridian", id: "world") {
      WorldSurfaceView(presentation: .window)
        .environmentObject(applicationState)
        .environmentObject(weatherCoordinator)
    }
    .defaultSize(width: 1120, height: 820)
    .windowResizability(.contentMinSize)
  }
}

private final class MeridianAppDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    false
  }
}
