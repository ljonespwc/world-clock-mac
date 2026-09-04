import AppKit
import SwiftUI

enum ExpandedPlacesStyle {
  static let heroHeight: CGFloat = 256
  static let accessibilityHeroHeight: CGFloat = 360
  static let horizontalInset: CGFloat = 42
  static let rowVerticalInset: CGFloat = 13
  static let rulerVerticalInset: CGFloat = 6
}

private enum ExpandedPlacesAsset {
  static func earth(bundle: Bundle = .main) -> NSImage? {
    guard let url = bundle.url(forResource: "expanded-places-earth", withExtension: "png") else {
      return nil
    }
    return NSImage(contentsOf: url)
  }
}

struct ExpandedPlacesHeroArtwork: View {
  var body: some View {
    GeometryReader { geometry in
      let diameter = min(max(geometry.size.width * 0.55, 500), 680)

      ZStack {
        MeridianVisualStyle.surface

        if let earth = ExpandedPlacesAsset.earth() {
          Image(nsImage: earth)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: diameter, height: diameter)
            .opacity(0.34)
            .blendMode(.screen)
            .position(
              x: geometry.size.width * 0.83,
              y: geometry.size.height * 1.34
            )
        }
      }
    }
    .clipped()
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }
}
