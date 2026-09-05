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

enum AmbientLayoutKind: Equatable, Sendable {
  case panorama
  case landscape
  case compact
}

enum AmbientHeroPlacement: Equatable, Sendable {
  case leading
  case centered
  case trailing

  static func resolve(
    phase: AmbientDaylightPhase,
    usesEnvironmentalScene: Bool
  ) -> AmbientHeroPlacement {
    if usesEnvironmentalScene { return .leading }
    switch phase {
    case .day: return .leading
    case .twilight: return .centered
    case .night: return .trailing
    }
  }
}

struct AmbientReviewOverrides: Equatable, Sendable {
  var reduceMotion = false
  var increasedContrast = false
  var accessibilityText = false
  var scene: LivingClockScene?
}

struct AmbientLayoutDecision: Equatable, Sendable {
  let kind: AmbientLayoutKind
  let remotePlaceLimit: Int
  let usesHorizontalRemotePlaces: Bool

  static func resolve(
    width: CGFloat,
    height: CGFloat,
    usesAccessibilityTextSize: Bool
  ) -> AmbientLayoutDecision {
    if !usesAccessibilityTextSize, width >= 1_180, height >= 680 {
      return AmbientLayoutDecision(
        kind: .panorama,
        remotePlaceLimit: 5,
        usesHorizontalRemotePlaces: true
      )
    }
    if width >= 760, height >= 500 {
      return AmbientLayoutDecision(
        kind: .landscape,
        remotePlaceLimit: usesAccessibilityTextSize ? 2 : 3,
        usesHorizontalRemotePlaces: !usesAccessibilityTextSize
      )
    }
    if !usesAccessibilityTextSize, width >= 1_100 {
      return AmbientLayoutDecision(
        kind: .compact,
        remotePlaceLimit: 5,
        usesHorizontalRemotePlaces: true
      )
    }
    return AmbientLayoutDecision(
      kind: .compact,
      remotePlaceLimit: 2,
      usesHorizontalRemotePlaces: false
    )
  }
}

struct AmbientHomeIdentity: Equatable, Sendable {
  let primary: String
  let secondary: String

  static func resolve(entry: WorldEntry, date: String) -> AmbientHomeIdentity {
    if entry.displayName == entry.city {
      return AmbientHomeIdentity(primary: entry.city, secondary: date)
    }
    return AmbientHomeIdentity(
      primary: entry.displayName,
      secondary: "\(entry.city) · \(date)"
    )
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
    case .current:
      condition
    case .forecast:
      "Forecast · \(condition)"
    case .staleCurrent:
      "Last weather · \(condition)"
    case .staleForecast:
      "Stale forecast · \(condition)"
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
    case .current:
      return "\(temperature) · \(parts.detail)"
    case .forecast:
      return "Forecast · \(temperature) · \(condition)"
    case .staleCurrent:
      return "Last weather · \(temperature) · \(condition)"
    case .staleForecast:
      return "Stale forecast · \(temperature) · \(condition)"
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
    case .current:
      return "\(temperature) · \(parts.detail)"
    case .forecast:
      return "Forecast · \(temperature) · \(condition)"
    case .staleCurrent:
      return "Last weather · \(temperature) · \(condition)"
    case .staleForecast:
      return "Stale forecast · \(temperature) · \(condition)"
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
          let name = nearest.kind == .sunrise ? "Sunrise" : "Sunset"
          return "Civil twilight · \(name) \(time(nearest.date, in: timeZone, clockFormat: clockFormat))"
        }
        return "Civil twilight"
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

enum AmbientDrift {
  static let interval: Duration = .seconds(11 * 60)
  static let maximumOffset: CGFloat = 7

  private static let unitOffsets: [CGPoint] = [
    .zero,
    CGPoint(x: 0.65, y: -0.35),
    CGPoint(x: -0.45, y: 0.55),
    CGPoint(x: 0.25, y: 0.75),
    CGPoint(x: -0.75, y: -0.2),
    CGPoint(x: 0.5, y: 0.35),
    CGPoint(x: -0.2, y: -0.7),
    CGPoint(x: 0.75, y: 0.05),
    .zero,
  ]

  static func offset(step: Int, reduceMotion: Bool) -> CGPoint {
    guard !reduceMotion else { return .zero }
    let index = abs(step) % unitOffsets.count
    return CGPoint(
      x: unitOffsets[index].x * maximumOffset,
      y: unitOffsets[index].y * maximumOffset
    )
  }

  static func isWithinBounds(_ offset: CGPoint) -> Bool {
    abs(offset.x) <= maximumOffset && abs(offset.y) <= maximumOffset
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
