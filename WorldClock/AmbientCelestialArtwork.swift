import AppKit
import SwiftUI

enum AmbientCelestialAsset: String, Equatable, Sendable {
  case sunCinematic = "ambient-sun-cinematic"
  case moonCinematic = "ambient-moon-cinematic"

  func image(bundle: Bundle = .main) -> NSImage? {
    guard let url = bundle.url(forResource: rawValue, withExtension: "png") else {
      return nil
    }
    return NSImage(contentsOf: url)
  }
}

struct AmbientCelestialPlacement: Equatable, Sendable {
  let asset: AmbientCelestialAsset
  let diameter: CGFloat
  let center: CGPoint
  let opacity: Double

  static func resolve(
    phase: AmbientDaylightPhase,
    canvasSize: CGSize,
    increasedContrast: Bool
  ) -> AmbientCelestialPlacement {
    let width = max(canvasSize.width, 1)
    let height = max(canvasSize.height, 1)
    let contrastBoost = increasedContrast ? 0.10 : 0

    switch phase {
    case .day:
      return AmbientCelestialPlacement(
        asset: .sunCinematic,
        diameter: min(width * 0.52, height * 0.99),
        center: CGPoint(x: width * 0.96, y: height * 0.07),
        opacity: min(0.74 + contrastBoost, 1)
      )
    case .twilight:
      return AmbientCelestialPlacement(
        asset: .sunCinematic,
        diameter: min(width * 0.50, height * 0.78),
        center: CGPoint(x: width * 0.87, y: height * 0.39),
        opacity: min(0.44 + contrastBoost, 1)
      )
    case .night:
      let usesLeftComposition = width >= 2_200
      return AmbientCelestialPlacement(
        asset: .moonCinematic,
        diameter: usesLeftComposition
          ? min(width * 0.52, height * 0.96)
          : min(width * 0.46, height * 0.80),
        center: usesLeftComposition
          ? CGPoint(x: width * 0.13, y: height * 0.17)
          : CGPoint(x: width * 0.90, y: height * 0.12),
        opacity: min(0.88 + contrastBoost, 1)
      )
    }
  }
}

struct AmbientCelestialArtwork: View {
  let phase: AmbientDaylightPhase
  let increasedContrast: Bool

  var body: some View {
    GeometryReader { proxy in
      let placement = AmbientCelestialPlacement.resolve(
        phase: phase,
        canvasSize: proxy.size,
        increasedContrast: increasedContrast
      )

      if let image = placement.asset.image() {
        Image(nsImage: image)
          .resizable()
          .interpolation(.high)
          .scaledToFit()
          .frame(width: placement.diameter, height: placement.diameter)
          .position(placement.center)
          .opacity(placement.opacity)
          .blendMode(blendMode(for: placement.asset, phase: phase))
      }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func blendMode(
    for asset: AmbientCelestialAsset,
    phase: AmbientDaylightPhase
  ) -> BlendMode {
    switch asset {
    case .sunCinematic:
      return phase == .twilight ? .screen : .multiply
    case .moonCinematic:
      return .normal
    }
  }
}
