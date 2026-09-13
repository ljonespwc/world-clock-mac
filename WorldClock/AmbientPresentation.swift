import CoreGraphics
import Foundation

enum AmbientDaylightPhase: String, CaseIterable, Equatable, Sendable {
  case day
  case twilight
  case night

  var spokenName: String {
    switch self {
    case .day: "Daylight"
    case .twilight: "Civil twilight"
    case .night: "Night"
    }
  }
}

enum AmbientDaylightClassifier {
  static let civilTwilightDuration: TimeInterval = 45 * 60

  static func phase(
    at date: Date,
    snapshot: SolarAlmanacSnapshot,
    twilightDuration: TimeInterval = civilTwilightDuration
  ) -> AmbientDaylightPhase {
    switch snapshot.day.condition {
    case .polarDay:
      return .day
    case .polarNight:
      return .night
    case .unavailable:
      if case .sun = snapshot.marker { return .day }
      return .night
    case .regular:
      if case .sun = snapshot.marker { return .day }
      let isNearHorizon = snapshot.day.events.contains {
        abs(date.timeIntervalSince($0.date)) <= twilightDuration
      }
      return isNearHorizon ? .twilight : .night
    }
  }
}

struct AmbientReviewOverrides: Equatable, Sendable {
  var reduceMotion = false
  var increasedContrast = false
  var accessibilityText = false
  var scene: LivingClockScene?
}

struct LivingClockStripLayout: Equatable, Sendable {
  static let maximumVisiblePlaces = 6
  static let cardSpacing: CGFloat = 10
  static let topBarHeight: CGFloat = 42
  static let topBarTopInset: CGFloat = 10
  static let minimumTopBarToRailGap: CGFloat = 10

  let visiblePlaces: Int
  let cardHeight: CGFloat
  let horizontalInset: CGFloat

  static func resolve(
    width: CGFloat,
    usesAccessibilityTextSize: Bool
  ) -> LivingClockStripLayout {
    if usesAccessibilityTextSize {
      return LivingClockStripLayout(
        visiblePlaces: width >= 1_180 ? 4 : 3,
        cardHeight: 250,
        horizontalInset: width >= 1_180 ? 36 : (width >= 900 ? 24 : 16)
      )
    }
    let visiblePlaces: Int
    switch width {
    case 1_180...: visiblePlaces = 6
    case 940...: visiblePlaces = 5
    case 760...: visiblePlaces = 4
    default: visiblePlaces = 3
    }
    return LivingClockStripLayout(
      visiblePlaces: visiblePlaces,
      cardHeight: 206,
      horizontalInset: width >= 1_180 ? 36 : (width >= 900 ? 24 : 16)
    )
  }

  func cardTopInset(in stripHeight: CGFloat) -> CGFloat {
    max(
      Self.topBarTopInset + Self.topBarHeight + Self.minimumTopBarToRailGap,
      (stripHeight - cardHeight) / 2
    )
  }
}

enum LivingClockCardCopy {
  static func dateLine(
    at date: Date,
    entryTimeZone: TimeZone,
    homeTimeZone: TimeZone,
    locale: Locale = Locale(identifier: "en_US_POSIX")
  ) -> String {
    let relationship = WorldTime.relativeDay(
      at: date,
      entryTimeZone: entryTimeZone,
      homeTimeZone: homeTimeZone
    ).label.uppercased()
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = entryTimeZone
    formatter.setLocalizedDateFormatFromTemplate("MMM d")
    return "\(relationship) · \(formatter.string(from: date).uppercased())"
  }
}

enum AmbientWeatherCopy {
  struct Components: Equatable, Sendable {
    let temperature: String?
    let detail: String
  }

  static func components(
    for presentation: WeatherPresentation,
    units: MeasurementUnits,
    includesUnavailableContext: Bool
  ) -> Components {
    guard let reading = presentation.reading else {
      let detail: String
      switch presentation.state {
      case .loading:
        detail = "Weather loading"
      default:
        detail = includesUnavailableContext
          ? "Weather unavailable · time and daylight remain live"
          : "Weather unavailable"
      }
      return Components(temperature: nil, detail: detail)
    }

    let temperature = WeatherTemperatureFormatter.string(
      celsius: reading.temperatureCelsius,
      units: units
    )
    let condition = WeatherCopy.condition(for: reading)
    let detail = switch presentation.state {
    case .current, .staleCurrent:
      condition
    case .forecast, .staleForecast:
      "Forecast · \(condition)"
    case .loading, .unavailable:
      includesUnavailableContext
        ? "Weather unavailable · time and daylight remain live"
        : "Weather unavailable"
    }
    return Components(temperature: temperature, detail: detail)
  }

  static func visibleDescription(
    for presentation: WeatherPresentation,
    units: MeasurementUnits
  ) -> String {
    let parts = components(
      for: presentation,
      units: units,
      includesUnavailableContext: true
    )
    guard let temperature = parts.temperature else { return parts.detail }
    let condition = presentation.reading.map(WeatherCopy.condition(for:)) ?? parts.detail
    switch presentation.state {
    case .current, .staleCurrent:
      return "\(temperature) · \(parts.detail)"
    case .forecast, .staleForecast:
      return "Forecast · \(temperature) · \(condition)"
    case .loading, .unavailable:
      return parts.detail
    }
  }

  static func remoteDescription(
    for presentation: WeatherPresentation,
    units: MeasurementUnits
  ) -> String {
    let parts = components(
      for: presentation,
      units: units,
      includesUnavailableContext: false
    )
    guard let temperature = parts.temperature else { return parts.detail }
    let condition = presentation.reading.map(WeatherCopy.condition(for:)) ?? parts.detail
    switch presentation.state {
    case .current, .staleCurrent:
      return "\(temperature) · \(parts.detail)"
    case .forecast, .staleForecast:
      return "Forecast · \(temperature) · \(condition)"
    case .loading, .unavailable:
      return parts.detail
    }
  }
}

enum AmbientSolarCopy {
  static func visibleDescription(
    phase: AmbientDaylightPhase,
    snapshot: SolarAlmanacSnapshot,
    timeZone: TimeZone,
    clockFormat: ClockFormat
  ) -> String {
    switch snapshot.day.condition {
    case .regular:
      switch phase {
      case .day:
        return "Daylight · Sunset \(time(snapshot.day.sunset, in: timeZone, clockFormat: clockFormat))"
      case .twilight:
        if let nearest = snapshot.day.events.min(by: {
          abs(SolarAlmanac.civilDayFraction(at: $0.date, in: timeZone) - snapshot.markerPosition)
            < abs(SolarAlmanac.civilDayFraction(at: $1.date, in: timeZone) - snapshot.markerPosition)
          }) {
          let transition = nearest.kind == .sunrise ? "Dawn" : "Dusk"
          let event = nearest.kind == .sunrise ? "Sunrise" : "Sunset"
          return "\(transition) · \(event) \(time(nearest.date, in: timeZone, clockFormat: clockFormat))"
        }
        return "Twilight"
      case .night:
        return "Night · Sunrise \(time(snapshot.day.sunrise, in: timeZone, clockFormat: clockFormat))"
      }
    case .polarDay:
      return "Daylight · Sun above the horizon all day"
    case .polarNight:
      return "Night · Sun below the horizon all day"
    case .unavailable:
      return "Daylight information unavailable"
    }
  }

  private static func time(
    _ date: Date?,
    in timeZone: TimeZone,
    clockFormat: ClockFormat
  ) -> String {
    guard let date else { return "—" }
    return WorldTime.timeString(at: date, in: timeZone, clockFormat: clockFormat)
  }
}

enum AmbientAccessibility {
  static func featuredLabel(
    entry: WorldEntry,
    isHome: Bool,
    selectedDate: Date,
    clockFormat: ClockFormat,
    phase: AmbientDaylightPhase,
    solar: SolarAlmanacSnapshot,
    weather: WeatherPresentation,
    units: MeasurementUnits,
    mode: SelectedInstantMode,
    distanceFromNow: String
  ) -> String {
    let timeZone = entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    let instant = mode == .live ? "Live time" : "Exploring, \(distanceFromNow)"
    let location = entry.displayName == entry.city
      ? entry.city
      : "\(entry.displayName), \(entry.city)"
    let role = isHome ? "Home" : "Featured place"
    return [
      "\(role), \(location)",
      WorldTime.timeString(at: selectedDate, in: timeZone, clockFormat: clockFormat),
      WorldTime.fullDateString(at: selectedDate, in: timeZone),
      instant,
      AmbientSolarCopy.visibleDescription(
        phase: phase,
        snapshot: solar,
        timeZone: timeZone,
        clockFormat: clockFormat
      ),
      WeatherCopy.accessibilityDescription(for: weather, units: units),
    ].joined(separator: ", ")
  }

  static func homeLabel(
    entry: WorldEntry,
    selectedDate: Date,
    clockFormat: ClockFormat,
    phase: AmbientDaylightPhase,
    solar: SolarAlmanacSnapshot,
    weather: WeatherPresentation,
    units: MeasurementUnits,
    mode: SelectedInstantMode,
    distanceFromNow: String
  ) -> String {
    featuredLabel(
      entry: entry,
      isHome: true,
      selectedDate: selectedDate,
      clockFormat: clockFormat,
      phase: phase,
      solar: solar,
      weather: weather,
      units: units,
      mode: mode,
      distanceFromNow: distanceFromNow
    )
  }

  static func remoteLabel(
    entry: WorldEntry,
    time: String,
    relativeDay: String,
    phase: AmbientDaylightPhase,
    weather: WeatherPresentation,
    units: MeasurementUnits
  ) -> String {
    [
      entry.displayName,
      time,
      relativeDay,
      phase.spokenName,
      WeatherCopy.accessibilityDescription(for: weather, units: units),
    ].joined(separator: ", ")
  }
}
