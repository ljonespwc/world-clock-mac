import Foundation
import SwiftUI
import WeatherKit

enum WeatherTemperatureFormatter {
  static func string(
    celsius: Double,
    units: MeasurementUnits,
    locale: Locale = .current
  ) -> String {
    let formatter = MeasurementFormatter()
    formatter.locale = locale
    formatter.numberFormatter.maximumFractionDigits = 0
    formatter.numberFormatter.minimumFractionDigits = 0

    let temperature = Measurement(value: celsius, unit: UnitTemperature.celsius)
    switch units {
    case .system:
      formatter.unitOptions = .naturalScale
      return formatter.string(from: temperature)
    case .metric:
      formatter.unitOptions = .providedUnit
      return formatter.string(from: temperature.converted(to: .celsius))
    case .imperial:
      formatter.unitOptions = .providedUnit
      return formatter.string(from: temperature.converted(to: .fahrenheit))
    }
  }
}

enum WeatherCopy {
  static func condition(for reading: WeatherReading) -> String {
    WeatherCondition(rawValue: reading.conditionCode)?.description
      ?? reading.conditionDescription
  }

  static func accessibilityCondition(for reading: WeatherReading) -> String {
    WeatherCondition(rawValue: reading.conditionCode)?.accessibilityDescription
      ?? reading.accessibilityDescription
  }

  static func accessibilityDescription(
    for presentation: WeatherPresentation,
    units: MeasurementUnits,
    locale: Locale = .current
  ) -> String {
    guard let reading = presentation.reading else {
      switch presentation.state {
      case .loading: return "Weather loading"
      case .unavailable: return "Weather unavailable for this instant"
      default: return "Weather unavailable"
      }
    }

    let temperature = WeatherTemperatureFormatter.string(
      celsius: reading.temperatureCelsius,
      units: units,
      locale: locale
    )
    let state: String
    switch presentation.state {
    case .current: state = "Current weather"
    case .forecast: state = "Hourly forecast for the selected instant"
    case .staleCurrent: state = "Stale current weather"
    case .staleForecast: state = "Stale hourly forecast for the selected instant"
    case .loading: state = "Weather loading"
    case .unavailable: state = "Weather unavailable"
    }
    return "\(state), \(temperature), \(accessibilityCondition(for: reading))"
  }

  static func ageDescription(fetchedAt: Date, now: Date, locale: Locale = .current) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.locale = locale
    formatter.dateTimeStyle = .named
    return formatter.localizedString(for: fetchedAt, relativeTo: now)
  }
}

struct WeatherReadout: View {
  enum Style: Equatable {
    case compact
    case expanded
    case homeCompact
    case homeExpanded
    case detail
  }

  let presentation: WeatherPresentation
  let units: MeasurementUnits
  let style: Style

  var body: some View {
    Group {
      if let reading = presentation.reading {
        readingBody(reading)
      } else {
        unavailableBody
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(WeatherCopy.accessibilityDescription(for: presentation, units: units))
  }

  @ViewBuilder
  private func readingBody(_ reading: WeatherReading) -> some View {
    switch style {
    case .compact:
      HStack(spacing: 6) {
        symbol(reading, size: 15)
        Text(temperature(reading))
          .font(.callout.weight(.medium).monospacedDigit())
        if presentation.state.isStale {
          Text("Stale")
            .font(.caption2.weight(.medium))
            .foregroundStyle(MeridianPalette.muted)
        }
      }
    case .expanded:
      HStack(spacing: 9) {
        symbol(reading, size: 23)
        VStack(alignment: .leading, spacing: 1) {
          Text(temperature(reading))
            .font(.title3.weight(.medium).monospacedDigit())
          Text(conditionLine(reading))
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
            .lineLimit(1)
        }
      }
    case .homeCompact:
      HStack(spacing: 5) {
        Text(temperature(reading)).fontWeight(.medium)
        Text("·")
        Text(WeatherCopy.condition(for: reading))
      }
      .font(.callout)
      .foregroundStyle(MeridianPalette.muted)
    case .homeExpanded, .detail:
      HStack(spacing: 10) {
        symbol(reading, size: style == .detail ? 24 : 27)
        VStack(alignment: .leading, spacing: 2) {
          Text(temperature(reading))
            .font(.title2.weight(.medium).monospacedDigit())
          Text(conditionLine(reading))
            .font(.callout)
            .foregroundStyle(MeridianPalette.muted)
        }
      }
    }
  }

  @ViewBuilder
  private var unavailableBody: some View {
    switch presentation.state {
    case .loading:
      Text("Loading weather…")
        .font(style == .compact ? .caption : .callout)
        .foregroundStyle(MeridianPalette.muted)
    default:
      Text("Weather unavailable")
        .font(style == .compact ? .caption : .callout)
        .foregroundStyle(MeridianPalette.muted)
    }
  }

  private func symbol(_ reading: WeatherReading, size: CGFloat) -> some View {
    Image(systemName: reading.symbolName)
      .font(.system(size: size, weight: .regular))
      .symbolRenderingMode(.multicolor)
      .frame(width: size + 5)
      .accessibilityHidden(true)
  }

  private func temperature(_ reading: WeatherReading) -> String {
    WeatherTemperatureFormatter.string(
      celsius: reading.temperatureCelsius,
      units: units
    )
  }

  private func conditionLine(_ reading: WeatherReading) -> String {
    let condition = WeatherCopy.condition(for: reading)
    return presentation.state.isStale ? "\(condition) · Stale" : condition
  }
}

struct WeatherModeSummary: View {
  let mode: SelectedInstantMode

  var body: some View {
    Label(
      mode == .live ? "Current weather" : "Hourly forecast at this shared instant",
      systemImage: mode == .live ? "location.fill" : "clock.badge"
    )
    .font(.footnote.weight(.medium))
    .foregroundStyle(mode == .live ? MeridianPalette.muted : MeridianPalette.dusk)
  }
}

struct WeatherSurfaceFooter: View {
  let presentations: [WeatherPresentation]
  let hasFailedRefresh: Bool
  let retryState: WeatherRetryState
  let attribution: WeatherAttributionInfo?
  let now: Date
  let onRetry: () -> Void

  var body: some View {
    ViewThatFits(in: .horizontal) {
      HStack(spacing: 14) {
        statusAndRetry
        Spacer(minLength: 8)
        attributionView
      }

      VStack(alignment: .leading, spacing: 8) {
        statusAndRetry
        attributionView
      }
    }
  }

  @ViewBuilder
  private var statusAndRetry: some View {
    if let message {
      HStack(spacing: 10) {
        Label(message, systemImage: retryState == .refreshing ? "arrow.triangle.2.circlepath" : "cloud")
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
          .fixedSize(horizontal: false, vertical: true)

        Button(retryState == .refreshing ? "Updating…" : "Try weather again", action: onRetry)
          .buttonStyle(.plain)
          .font(.caption.weight(.medium))
          .foregroundStyle(MeridianPalette.storm)
          .disabled(retryState == .refreshing)
          .help("Retry current and hourly weather for visible places")
      }
    }
  }

  @ViewBuilder
  private var attributionView: some View {
    if let attribution {
      WeatherAttributionLink(attribution: attribution)
    }
  }

  private var message: String? {
    let staleDates = presentations.compactMap { presentation -> Date? in
      presentation.state.isStale ? presentation.fetchedAt : nil
    }
    if retryState == .refreshing {
      return "Updating weather for visible places. Times remain accurate."
    }
    if let oldest = staleDates.min(), hasFailedRefresh || retryState == .failed {
      return "Weather refresh failed. Showing the last update from \(WeatherCopy.ageDescription(fetchedAt: oldest, now: now)). Times remain accurate."
    }
    if let oldest = staleDates.min() {
      return "Weather last updated \(WeatherCopy.ageDescription(fetchedAt: oldest, now: now)). Times remain accurate."
    }
    if hasFailedRefresh || retryState == .failed {
      return "Weather is unavailable. Times remain accurate."
    }
    return nil
  }
}

struct WeatherAttributionLink: View {
  let attribution: WeatherAttributionInfo

  var body: some View {
    Link(destination: attribution.legalPageURL) {
      HStack(spacing: 6) {
        #if DEBUG
        if attribution.combinedMarkLightURL.host == "review.invalid" {
          Text(attribution.serviceName)
            .font(.caption2.weight(.medium))
        } else {
          attributionImage
        }
        #else
        attributionImage
        #endif

        Image(systemName: "arrow.up.right")
          .font(.caption2)
      }
    }
    .buttonStyle(.plain)
    .foregroundStyle(MeridianPalette.muted)
    .accessibilityLabel("\(attribution.serviceName) legal attribution")
    .help("Open Apple Weather legal attribution")
  }

  private var attributionImage: some View {
    AsyncImage(url: attribution.combinedMarkLightURL) { phase in
      if let image = phase.image {
        image.resizable().scaledToFit()
      } else {
        Text(attribution.serviceName)
          .font(.caption2.weight(.medium))
      }
    }
    .frame(maxWidth: 78, maxHeight: 18)
  }
}

struct WeatherAtmosphericWash: View {
  let presentation: WeatherPresentation

  var body: some View {
    if
      !presentation.state.isStale,
      let code = presentation.reading?.conditionCode,
      let atmosphere = WeatherAtmosphere(conditionCode: code)
    {
      LinearGradient(
        colors: [color(for: atmosphere).opacity(0.11), .clear],
        startPoint: .leading,
        endPoint: .trailing
      )
      .allowsHitTesting(false)
      .accessibilityHidden(true)
    }
  }

  private func color(for atmosphere: WeatherAtmosphere) -> Color {
    switch atmosphere {
    case .clear: MeridianPalette.solar
    case .cloud: Color.gray
    case .rain: MeridianPalette.storm
    case .storm: MeridianPalette.dusk
    case .snow: Color.blue.opacity(0.5)
    }
  }
}
