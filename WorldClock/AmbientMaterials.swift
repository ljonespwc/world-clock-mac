import SwiftUI

struct AmbientPalette {
  let backgroundTop: Color
  let backgroundBottom: Color
  let primary: Color
  let secondary: Color
  let faint: Color
  let accent: Color
  let celestial: Color

  static func resolve(
    phase: AmbientDaylightPhase,
    increasedContrast: Bool
  ) -> AmbientPalette {
    switch phase {
    case .day:
      return AmbientPalette(
        backgroundTop: Color(red: 0.98, green: 0.96, blue: 0.91),
        backgroundBottom: Color(red: 0.91, green: 0.94, blue: 0.91),
        primary: Color(red: 0.08, green: 0.10, blue: 0.12),
        secondary: increasedContrast ? .black : Color(red: 0.25, green: 0.28, blue: 0.27),
        faint: increasedContrast ? Color.black.opacity(0.58) : Color.black.opacity(0.34),
        accent: Color(red: 0.88, green: 0.52, blue: 0.08),
        celestial: Color(red: 0.98, green: 0.72, blue: 0.20)
      )
    case .twilight:
      return AmbientPalette(
        backgroundTop: Color(red: 0.20, green: 0.20, blue: 0.32),
        backgroundBottom: Color(red: 0.07, green: 0.11, blue: 0.19),
        primary: Color(red: 0.98, green: 0.91, blue: 0.79),
        secondary: increasedContrast ? .white : Color(red: 0.87, green: 0.78, blue: 0.76),
        faint: increasedContrast ? Color.white.opacity(0.72) : Color.white.opacity(0.46),
        accent: Color(red: 0.96, green: 0.50, blue: 0.30),
        celestial: Color(red: 0.88, green: 0.63, blue: 0.62)
      )
    case .night:
      return AmbientPalette(
        backgroundTop: Color(red: 0.018, green: 0.047, blue: 0.095),
        backgroundBottom: Color(red: 0.035, green: 0.025, blue: 0.09),
        primary: Color(red: 0.96, green: 0.90, blue: 0.80),
        secondary: increasedContrast ? .white : Color(red: 0.79, green: 0.78, blue: 0.87),
        faint: increasedContrast ? Color.white.opacity(0.72) : Color.white.opacity(0.42),
        accent: Color(red: 0.60, green: 0.52, blue: 0.86),
        celestial: Color(red: 0.94, green: 0.82, blue: 0.61)
      )
    }
  }
}

struct AmbientBackground: View {
  let phase: AmbientDaylightPhase
  let scene: LivingClockScene?
  let palette: AmbientPalette
  let increasedContrast: Bool

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        if let image = scene?.image() {
          Image(nsImage: image)
            .resizable()
            .scaledToFill()
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        } else {
          LinearGradient(
            colors: [palette.backgroundTop, palette.backgroundBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
          )
        }

        if scene == nil {
          AmbientCelestialArtwork(
            phase: phase,
            increasedContrast: increasedContrast
          )

          switch phase {
          case .day:
            Ellipse()
              .stroke(palette.accent.opacity(0.24), lineWidth: 1)
              .frame(width: proxy.size.width * 1.08, height: proxy.size.height * 0.74)
              .offset(x: proxy.size.width * 0.15, y: proxy.size.height * 0.31)

          case .twilight:
            Rectangle()
              .fill(
                LinearGradient(
                  colors: [.clear, palette.celestial.opacity(0.16), .clear],
                  startPoint: .leading,
                  endPoint: .trailing
                )
              )
              .frame(height: 2)
              .offset(y: proxy.size.height * 0.29)

          case .night:
            Ellipse()
              .stroke(
                LinearGradient(
                  colors: [.clear, palette.accent.opacity(0.54), .clear],
                  startPoint: .leading,
                  endPoint: .trailing
                ),
                lineWidth: 1
              )
              .frame(width: proxy.size.width * 1.05, height: proxy.size.height * 0.58)
              .offset(x: proxy.size.width * 0.33, y: proxy.size.height * 0.23)
          }
        }
      }
    }
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }
}

struct AmbientDriftModifier: ViewModifier {
  let reduceMotion: Bool
  @State private var step = 0

  func body(content: Content) -> some View {
    let offset = AmbientDrift.offset(step: step, reduceMotion: reduceMotion)
    content
      .offset(x: offset.x, y: offset.y)
      .task(id: reduceMotion) {
        step = 0
        guard !reduceMotion else { return }
        while !Task.isCancelled {
          do {
            try await Task.sleep(for: AmbientDrift.interval)
          } catch {
            return
          }
          guard !Task.isCancelled else { return }
          withAnimation(.easeInOut(duration: 4)) {
            step &+= 1
          }
        }
      }
  }
}

struct AmbientControlButtonStyle: ButtonStyle {
  let palette: AmbientPalette

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 14, weight: .medium))
      .foregroundStyle(palette.primary)
      .padding(.horizontal, 14)
      .frame(minHeight: MeridianNavigationStyle.height)
      .background {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
          .fill(palette.accent.opacity(configuration.isPressed ? 0.24 : 0.12))
      }
      .overlay {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
          .stroke(palette.accent.opacity(0.44), lineWidth: 1)
      }
      .scaleEffect(configuration.isPressed ? 0.985 : 1)
      .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
  }
}
