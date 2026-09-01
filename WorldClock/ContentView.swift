import SwiftUI

struct ContentView: View {
  @StateObject private var model = GlobeViewModel.proof

  var body: some View {
    ZStack {
      Color(red: 0.055, green: 0.071, blue: 0.086)
        .ignoresSafeArea()

      MetalGlobeView(model: model)
        .accessibilityLabel("Interactive globe at the M1 proof instant")
        .accessibilityHint(
          "Drag to rotate. Scroll to zoom. Arrow keys rotate after selecting the globe.")

      GeometryReader { geometry in
        if model.cityProjection.isVisible {
          CityMarker(
            city: model.city,
            isDaylight: model.cityProjection.isDaylight
          )
          .position(
            x: model.cityProjection.unitPoint.x * geometry.size.width,
            y: model.cityProjection.unitPoint.y * geometry.size.height
          )
        }
      }
      .allowsHitTesting(false)

      VStack(alignment: .leading, spacing: 0) {
        proofHeader
        Spacer()
        proofFooter
      }
      .padding(28)
    }
    .frame(minWidth: 760, minHeight: 560)
    .preferredColorScheme(.dark)
  }

  private var proofHeader: some View {
    VStack(alignment: .leading, spacing: 7) {
      Text("MERIDIAN")
        .font(.system(size: 12, weight: .semibold, design: .rounded))
        .tracking(2.2)
        .foregroundStyle(Color(red: 0.93, green: 0.70, blue: 0.30))

      Text("The living terminator")
        .font(.system(size: 30, weight: .medium, design: .serif))
        .foregroundStyle(.white)

      Text(model.displayProofInstant)
        .font(.system(size: 13, weight: .regular, design: .monospaced))
        .foregroundStyle(.white.opacity(0.62))
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("Meridian globe proof. Known instant: \(model.accessibleProofInstant).")
  }

  private var proofFooter: some View {
    HStack(alignment: .bottom) {
      VStack(alignment: .leading, spacing: 7) {
        Label("Drag to rotate", systemImage: "hand.draw")
        Label("Scroll or use plus and minus to zoom", systemImage: "plus.magnifyingglass")
        Label("Arrow keys rotate when the globe is focused", systemImage: "keyboard")
      }
      .font(.system(size: 12, weight: .medium))
      .foregroundStyle(.white.opacity(0.67))
      .accessibilityElement(children: .combine)

      Spacer()

      HStack(spacing: 8) {
        Circle()
          .fill(model.isInteracting ? Color.orange : Color.green)
          .frame(width: 7, height: 7)
        Text(model.isInteracting ? "Rendering interaction" : "Idle at rest")
          .font(.system(size: 12, weight: .semibold, design: .rounded))
      }
      .foregroundStyle(.white.opacity(0.82))
      .accessibilityElement(children: .combine)
      .accessibilityLabel(
        model.isInteracting ? "Globe is rendering during interaction" : "Globe renderer is idle")
    }
  }
}

/// The accepted M1 globe remains available as a focused proof surface for M5 reuse.
typealias GlobeProofView = ContentView

private struct CityMarker: View {
  let city: GlobeCity
  let isDaylight: Bool

  var body: some View {
    HStack(spacing: 8) {
      ZStack {
        Circle()
          .fill(isDaylight ? Color(red: 0.96, green: 0.73, blue: 0.31) : .white)
          .frame(width: 10, height: 10)
        Circle()
          .stroke(.white.opacity(0.88), lineWidth: 1)
          .frame(width: 16, height: 16)
      }

      Text(city.name)
        .font(.system(size: 14, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.75), radius: 3, y: 1)
    }
    .padding(.vertical, 7)
    .padding(.horizontal, 9)
    .background(.black.opacity(0.34), in: RoundedRectangle(cornerRadius: 8))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(city.name) city marker, \(isDaylight ? "in daylight" : "in darkness")")
  }
}
