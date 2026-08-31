import SwiftUI

@main
struct WorldClockApp: App {
  var body: some Scene {
    WindowGroup("Meridian") {
      ContentView()
    }
    .defaultSize(width: 1_120, height: 760)
    .windowResizability(.contentMinSize)
  }
}
