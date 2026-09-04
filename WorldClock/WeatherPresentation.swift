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
    let formatted: String
    switch units {
    case .system:
      formatter.unitOptions = .naturalScale
      formatted = formatter.string(from: temperature)
    case .metric:
      formatter.unitOptions = .providedUnit
      formatted = formatter.string(from: temperature.converted(to: .celsius))
    case .imperial:
      formatter.unitOptions = .providedUnit
      formatted = formatter.string(from: temperature.converted(to: .fahrenheit))
    }

    return formatted
      .replacingOccurrences(of: " °", with: "°")
      .replacingOccurrences(of: "\u{00A0}°", with: "°")
      .replacingOccurrences(of: "\u{202F}°", with: "°")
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

  static func surfaceStatusMessage(
    presentations: [WeatherPresentation],
    hasFailedRefresh: Bool,
    retryState: WeatherRetryState,
    now: Date
  ) -> String? {
    let staleDates = presentations.compactMap { presentation -> Date? in
      presentation.state.isStale ? presentation.fetchedAt : nil
    }
    if retryState == .refreshing {
      return "Updating weather for visible places. Times remain accurate."
    }
    if let oldest = staleDates.min(), hasFailedRefresh || retryState == .failed {
      return "Weather refresh failed. Showing the last update from \(ageDescription(fetchedAt: oldest, now: now)). Times remain accurate."
    }
    if hasFailedRefresh || retryState == .failed {
      return "Weather is unavailable. Times remain accurate."
    }
    return nil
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

  private var usesMeridianStyle: Bool {
    switch style {
    case .compact, .expanded, .homeCompact, .homeExpanded: true
    case .detail: false
    }
  }

  private var usesFilledSymbol: Bool {
    switch style {
    case .compact, .expanded, .homeCompact, .homeExpanded: true
    case .detail: false
    }
  }

  private var secondaryColor: Color {
    usesMeridianStyle ? MeridianVisualStyle.secondary : MeridianPalette.muted
  }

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
        symbol(reading, size: 17)
        Text(temperature(reading))
          .font(.system(size: 15, weight: .medium).monospacedDigit())
        Text(conditionLine(reading))
          .font(.system(size: 10, weight: .regular))
          .foregroundStyle(secondaryColor)
          .lineLimit(1)
      }
    case .expanded:
      HStack(spacing: 10) {
        symbol(reading, size: 32)
        VStack(alignment: .leading, spacing: 2) {
          Text(temperature(reading))
            .font(.system(size: 26, weight: .medium, design: .default).monospacedDigit())
          Text(conditionLine(reading))
            .font(.callout)
            .foregroundStyle(secondaryColor)
            .lineLimit(1)
        }
      }
    case .homeCompact:
      HStack(spacing: 6) {
        symbol(reading, size: 18)
        Text(temperature(reading))
          .font(.system(size: 15, weight: .medium).monospacedDigit())
        Text(conditionLine(reading))
          .font(.system(size: 11, weight: .regular))
          .foregroundStyle(secondaryColor)
          .lineLimit(1)
      }
    case .homeExpanded, .detail:
      HStack(spacing: 10) {
        symbol(reading, size: style == .detail ? 24 : 27)
        VStack(alignment: .leading, spacing: 2) {
          Text(temperature(reading))
            .font(.title2.weight(.medium).monospacedDigit())
          Text(conditionLine(reading))
            .font(.callout)
            .foregroundStyle(secondaryColor)
        }
      }
    }
  }

  @ViewBuilder
  private var unavailableBody: some View {
    switch presentation.state {
    case .loading:
      Text("Loading weather…")
        .font(style == .compact || style == .homeCompact ? .caption : .callout)
        .foregroundStyle(secondaryColor)
    default:
      Text("Weather unavailable")
        .font(style == .compact || style == .homeCompact ? .caption : .callout)
        .foregroundStyle(secondaryColor)
    }
  }

  @ViewBuilder
  private func symbol(_ reading: WeatherReading, size: CGFloat) -> some View {
    Group {
      if usesFilledSymbol {
        Image(systemName: reading.symbolName)
          .symbolVariant(.fill)
      } else {
        Image(systemName: reading.symbolName)
      }
    }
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
  enum Style {
    case standard
    case expandedPlaces
  }

  let mode: SelectedInstantMode
  var style: Style = .standard

  var body: some View {
    Label(
      mode == .live ? "Current weather" : "Hourly forecast at this shared instant",
      systemImage: mode == .live ? "location.fill" : "clock.badge"
    )
    .font(.footnote.weight(.medium))
    .foregroundStyle(summaryColor)
  }

  private var summaryColor: Color {
    switch style {
    case .standard:
      mode == .live ? MeridianPalette.muted : MeridianPalette.dusk
    case .expandedPlaces:
      mode == .live ? MeridianVisualStyle.secondary : MeridianVisualStyle.forecast
    }
  }
}

struct WeatherSurfaceFooter: View {
  let presentations: [WeatherPresentation]
  let hasFailedRefresh: Bool
  let retryState: WeatherRetryState
  let attribution: WeatherAttributionInfo?
  let now: Date
  var showsAttribution = true
  var usesMeridianStyle = false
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
          .foregroundStyle(
            usesMeridianStyle ? MeridianVisualStyle.secondary : MeridianPalette.muted
          )
          .fixedSize(horizontal: false, vertical: true)

        Button(retryState == .refreshing ? "Updating…" : "Try weather again", action: onRetry)
          .buttonStyle(.plain)
          .font(.caption.weight(.medium))
          .foregroundStyle(
            usesMeridianStyle ? MeridianVisualStyle.accent : MeridianPalette.storm
          )
          .disabled(retryState == .refreshing)
          .help("Retry current and hourly weather for visible places")
      }
    }
  }

  @ViewBuilder
  private var attributionView: some View {
    if showsAttribution, let attribution {
      WeatherAttributionLink(attribution: attribution)
    }
  }

  private var message: String? {
    WeatherCopy.surfaceStatusMessage(
      presentations: presentations,
      hasFailedRefresh: hasFailedRefresh,
      retryState: retryState,
      now: now
    )
  }
}

struct WeatherAttributionLink: View {
  @Environment(\.colorScheme) private var colorScheme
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
    .foregroundStyle(
      colorScheme == .dark ? MeridianVisualStyle.secondary : MeridianPalette.muted
    )
    .accessibilityLabel("\(attribution.serviceName) legal attribution")
    .help("Open Apple Weather legal attribution")
  }

  private var attributionImage: some View {
    AsyncImage(
      url: colorScheme == .dark
        ? attribution.combinedMarkDarkURL
        : attribution.combinedMarkLightURL
    ) { phase in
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
