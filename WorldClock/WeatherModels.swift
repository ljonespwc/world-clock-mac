import Foundation

struct WeatherLocation: Equatable, Sendable {
  let coordinates: WorldCoordinates

  var key: WeatherLocationKey {
    WeatherLocationKey(coordinates: coordinates)
  }
}

struct WeatherLocationKey: Codable, Equatable, Hashable, Sendable {
  private static let coordinateScale = 10_000.0

  let latitudeE4: Int
  let longitudeE4: Int

  init(coordinates: WorldCoordinates) {
    latitudeE4 = Int((coordinates.latitude * Self.coordinateScale).rounded())
    longitudeE4 = Int((coordinates.longitude * Self.coordinateScale).rounded())
  }

  var coordinates: WorldCoordinates {
    WorldCoordinates(
      latitude: Double(latitudeE4) / Self.coordinateScale,
      longitude: Double(longitudeE4) / Self.coordinateScale
    )
  }

  var isValid: Bool {
    (-900_000...900_000).contains(latitudeE4)
      && (-1_800_000...1_800_000).contains(longitudeE4)
  }
}

struct WeatherReading: Codable, Equatable, Sendable {
  let date: Date
  let temperatureCelsius: Double
  let conditionCode: String
  let conditionDescription: String
  let accessibilityDescription: String
  let symbolName: String
  var apparentTemperatureCelsius: Double? = nil
  var precipitationChance: Double? = nil
  var humidity: Double? = nil
  var windSpeedKilometresPerHour: Double? = nil
  var windDirection: String? = nil
  var visibilityKilometres: Double? = nil
  var uvIndex: Int? = nil

  var isValid: Bool {
    date.timeIntervalSinceReferenceDate.isFinite
      && temperatureCelsius.isFinite
      && !conditionDescription.isEmpty
      && !accessibilityDescription.isEmpty
      && !symbolName.isEmpty
      && apparentTemperatureCelsius.map(\.isFinite) ?? true
      && precipitationChance.map { $0.isFinite && (0...1).contains($0) } ?? true
      && humidity.map { $0.isFinite && (0...1).contains($0) } ?? true
      && windSpeedKilometresPerHour.map { $0.isFinite && $0 >= 0 } ?? true
      && visibilityKilometres.map { $0.isFinite && $0 >= 0 } ?? true
      && uvIndex.map { $0 >= 0 } ?? true
  }
}

struct WeatherDayReading: Codable, Equatable, Sendable {
  let date: Date
  let lowTemperatureCelsius: Double
  let highTemperatureCelsius: Double
  let conditionCode: String
  let conditionDescription: String
  let accessibilityDescription: String
  let symbolName: String
  let precipitationChance: Double

  var isValid: Bool {
    date.timeIntervalSinceReferenceDate.isFinite
      && lowTemperatureCelsius.isFinite
      && highTemperatureCelsius.isFinite
      && !conditionDescription.isEmpty
      && !accessibilityDescription.isEmpty
      && !symbolName.isEmpty
      && precipitationChance.isFinite
      && (0...1).contains(precipitationChance)
  }
}

struct CachedWeatherPayload: Codable, Equatable, Sendable {
  let current: WeatherReading
  let currentExpiresAt: Date
  let hourly: [WeatherReading]
  let hourlyExpiresAt: Date
  var daily: [WeatherDayReading] = []
  var dailyExpiresAt: Date? = nil
  let fetchedAt: Date

  var isValid: Bool {
    current.isValid
      && currentExpiresAt.timeIntervalSinceReferenceDate.isFinite
      && hourlyExpiresAt.timeIntervalSinceReferenceDate.isFinite
      && (dailyExpiresAt?.timeIntervalSinceReferenceDate.isFinite ?? true)
      && fetchedAt.timeIntervalSinceReferenceDate.isFinite
      && hourly.allSatisfy(\.isValid)
      && hourly.map(\.date) == hourly.map(\.date).sorted()
      && daily.allSatisfy(\.isValid)
      && daily.map(\.date) == daily.map(\.date).sorted()
  }
}

enum WeatherOutlookState: Equatable, Sendable {
  case available
  case stale
  case loading
  case unavailable
}

struct WeatherOutlook: Equatable, Sendable {
  let state: WeatherOutlookState
  let current: WeatherReading?
  let hourly: [WeatherReading]
  let daily: [WeatherDayReading]
  let fetchedAt: Date?

  static let loading = WeatherOutlook(
    state: .loading,
    current: nil,
    hourly: [],
    daily: [],
    fetchedAt: nil
  )
  static let unavailable = WeatherOutlook(
    state: .unavailable,
    current: nil,
    hourly: [],
    daily: [],
    fetchedAt: nil
  )
}

enum WeatherOutlookSelection {
  static func outlook(
    from outlook: WeatherOutlook,
    mode: SelectedInstantMode,
    selectedDate: Date,
    timeZone: TimeZone
  ) -> WeatherOutlook {
    guard mode == .exploring else { return outlook }
    guard outlook.state != .loading else { return .loading }
    guard outlook.state != .unavailable,
      let selectedHour = WeatherSelection.applicableHour(
        at: selectedDate,
        in: outlook.hourly
      )
    else {
      return .unavailable
    }

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let selectedDay = calendar.startOfDay(for: selectedDate)

    return WeatherOutlook(
      state: outlook.state,
      current: selectedHour,
      hourly: outlook.hourly.filter { $0.date >= selectedHour.date },
      daily: outlook.daily.filter {
        calendar.startOfDay(for: $0.date) >= selectedDay
      },
      fetchedAt: outlook.fetchedAt
    )
  }
}

struct WeatherAttributionInfo: Codable, Equatable, Sendable {
  let serviceName: String
  let legalPageURL: URL
  let combinedMarkLightURL: URL
  let combinedMarkDarkURL: URL

  var isValid: Bool {
    !serviceName.isEmpty
      && legalPageURL.scheme == "https"
      && combinedMarkLightURL.scheme == "https"
      && combinedMarkDarkURL.scheme == "https"
  }
}

enum WeatherFreshness {
  static let fallbackLifetime: TimeInterval = 25 * 60

  static func expiration(providerDate: Date, fetchedAt: Date) -> Date {
    guard providerDate > fetchedAt else {
      return fetchedAt.addingTimeInterval(fallbackLifetime)
    }
    return providerDate
  }
}

enum WeatherPresentationState: Equatable, Sendable {
  case current
  case forecast
  case staleCurrent
  case staleForecast
  case loading
  case unavailable

  var isForecast: Bool {
    self == .forecast || self == .staleForecast
  }

  var isStale: Bool {
    self == .staleCurrent || self == .staleForecast
  }
}

struct WeatherPresentation: Equatable, Sendable {
  let state: WeatherPresentationState
  let reading: WeatherReading?
  let fetchedAt: Date?

  static let loading = WeatherPresentation(state: .loading, reading: nil, fetchedAt: nil)
  static let unavailable = WeatherPresentation(state: .unavailable, reading: nil, fetchedAt: nil)
}

enum WeatherSelection {
  static func presentation(
    from payload: CachedWeatherPayload?,
    mode: SelectedInstantMode,
    selectedDate: Date,
    now: Date
  ) -> WeatherPresentation {
    guard let payload else { return .unavailable }

    switch mode {
    case .live:
      return WeatherPresentation(
        state: payload.currentExpiresAt > now ? .current : .staleCurrent,
        reading: payload.current,
        fetchedAt: payload.fetchedAt
      )
    case .exploring:
      guard let hour = applicableHour(at: selectedDate, in: payload.hourly) else {
        return .unavailable
      }
      return WeatherPresentation(
        state: payload.hourlyExpiresAt > now ? .forecast : .staleForecast,
        reading: hour,
        fetchedAt: payload.fetchedAt
      )
    }
  }

  static func applicableHour(at selectedDate: Date, in hourly: [WeatherReading])
    -> WeatherReading?
  {
    guard let candidate = hourly.last(where: { $0.date <= selectedDate }) else {
      return nil
    }
    let intervalEnd = candidate.date.addingTimeInterval(60 * 60)
    guard selectedDate < intervalEnd else { return nil }
    return candidate
  }
}

enum WeatherAtmosphere: Equatable, Sendable {
  case clear
  case cloud
  case rain
  case storm
  case snow

  init?(conditionCode: String) {
    switch conditionCode {
    case "clear", "mostlyClear", "hot": self = .clear
    case "cloudy", "mostlyCloudy", "partlyCloudy", "foggy", "haze", "smoky":
      self = .cloud
    case "drizzle", "freezingDrizzle", "freezingRain", "heavyRain", "rain", "sunShowers":
      self = .rain
    case "hurricane", "isolatedThunderstorms", "scatteredThunderstorms", "strongStorms",
      "thunderstorms", "tropicalStorm":
      self = .storm
    case "blizzard", "blowingSnow", "flurries", "heavySnow", "sleet", "snow", "sunFlurries",
      "wintryMix":
      self = .snow
    default:
      return nil
    }
  }
}
