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

struct AmbientChromePalette {
  let primary: Color
  let secondary: Color
  let fill: Color
  let stroke: Color
  let shadow: Color

  static func resolve(
    phase: AmbientDaylightPhase,
    increasedContrast: Bool
  ) -> AmbientChromePalette {
    let fillOpacity: Double
    switch phase {
    case .day:
      fillOpacity = increasedContrast ? 0.78 : 0.52
    case .twilight:
      fillOpacity = increasedContrast ? 0.72 : 0.42
    case .night:
      fillOpacity = increasedContrast ? 0.68 : 0.34
    }

    return AmbientChromePalette(
      primary: .white,
      secondary: Color.white.opacity(increasedContrast ? 0.94 : 0.78),
      fill: Color.black.opacity(fillOpacity),
      stroke: Color.white.opacity(increasedContrast ? 0.46 : 0.24),
      shadow: Color.black.opacity(increasedContrast ? 0.50 : 0.32)
    )
  }
}

struct AmbientBackground: View {
  let scene: LivingClockScene
  let palette: AmbientPalette

  var body: some View {
    GeometryReader { proxy in
      ZStack {
        if let image = scene.image() {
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

      }
    }
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }
}

struct AmbientControlButtonStyle: ButtonStyle {
  let chrome: AmbientChromePalette

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.system(size: 14, weight: .medium))
      .foregroundStyle(chrome.primary)
      .padding(.horizontal, 14)
      .frame(minHeight: MeridianNavigationStyle.height)
      .background {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
          .fill(chrome.fill.opacity(configuration.isPressed ? 0.84 : 1))
      }
      .overlay {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
          .stroke(chrome.stroke, lineWidth: 1)
      }
      .shadow(color: chrome.shadow, radius: 8, y: 2)
      .scaleEffect(configuration.isPressed ? 0.985 : 1)
      .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
  }
}
