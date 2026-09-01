import AppKit
import SwiftUI

@main
struct WorldClockApp: App {
  @NSApplicationDelegateAdaptor(MeridianAppDelegate.self) private var appDelegate
  @StateObject private var applicationState = ApplicationState()
  @State private var isMenuBarExtraInserted = true

  var body: some Scene {
    MenuBarExtra(
      "Meridian",
      systemImage: "globe.americas.fill",
      isInserted: $isMenuBarExtraInserted
    ) {
      WorldSurfaceView(presentation: .menuBar)
        .environmentObject(applicationState)
    }
    .menuBarExtraStyle(.window)

    Window("Meridian", id: "world") {
      WorldSurfaceView(presentation: .window)
        .environmentObject(applicationState)
    }
    .defaultSize(width: 1120, height: 760)
    .windowResizability(.contentMinSize)
  }
}

private final class MeridianAppDelegate: NSObject, NSApplicationDelegate {
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    false
  }
}
