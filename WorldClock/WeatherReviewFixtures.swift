#if DEBUG
import Foundation

enum WeatherReviewScenario: String {
  case current
  case forecast
  case unforecastable
  case staleOffline
  case unavailable
}

@MainActor
struct M10ReviewConfiguration {
  let applicationState: ApplicationState
  let weatherCoordinator: WeatherCoordinator
  let clockSurfaceOverrides: ClockSurfaceReviewOverrides

  init?(arguments: [String]) {
    guard
      let index = arguments.firstIndex(of: "-MeridianM10Review"),
      arguments.indices.contains(index + 1),
      arguments[index + 1] == "accessibility"
    else { return nil }

    var weatherArguments = arguments
    weatherArguments.append(contentsOf: ["-MeridianWeatherReview", "staleOffline"])
    guard let weather = WeatherReviewConfiguration(arguments: weatherArguments) else { return nil }
    applicationState = weather.applicationState
    weatherCoordinator = weather.weatherCoordinator
    clockSurfaceOverrides = ClockSurfaceReviewOverrides(
      reduceMotion: true,
      increasedContrast: true,
      accessibilityText: true
    )
  }
}

@MainActor
struct WeatherReviewConfiguration {
  let applicationState: ApplicationState
  let weatherCoordinator: WeatherCoordinator

  init?(
    arguments: [String],
    nowOverride: Date? = nil,
    selectedDateOverride: Date? = nil,
    selectedInstantModeOverride: SelectedInstantMode? = nil
  ) {
    guard
      let flagIndex = arguments.firstIndex(of: "-MeridianWeatherReview"),
      arguments.indices.contains(flagIndex + 1),
      let scenario = WeatherReviewScenario(rawValue: arguments[flagIndex + 1])
    else {
      return nil
    }

    let now = nowOverride ?? Self.referenceNow
    let selection: (Date, SelectedInstantMode)
    switch scenario {
    case .forecast:
      selection = (now.addingTimeInterval(30 * 60 * 60), .exploring)
    case .unforecastable:
      selection = (now.addingTimeInterval(-7 * 24 * 60 * 60), .exploring)
    case .current, .staleOffline, .unavailable:
      selection = (now, .live)
    }

    applicationState = ApplicationState(
      persistence: WorldPersistence(
        store: ReviewWorldDataStore(units: Self.reviewUnits(arguments: arguments))
      ),
      selectedDate: selectedDateOverride ?? selection.0,
      selectedInstantMode: selectedInstantModeOverride ?? selection.1,
      startsLiveClock: false,
      nowProvider: { now }
    )

    let cacheStore = ReviewWeatherCacheDataStore()
    let cachePersistence = WeatherCachePersistence(store: cacheStore)
    if scenario == .staleOffline {
      _ = cachePersistence.save(
        WeatherCacheEnvelope(
          version: WeatherCacheEnvelope.currentVersion,
          records: PersistedApplicationData.seed.worlds[0].orderedEntries.map {
            WeatherCacheRecord(
              location: WeatherLocationKey(coordinates: $0.coordinates),
              payload: ReviewWeatherProvider.payload(
                for: $0.coordinates,
                now: now,
                stale: true
              )
            )
          },
          attribution: ReviewWeatherProvider.attributionInfo
        ))
    }

    weatherCoordinator = WeatherCoordinator(
      provider: ReviewWeatherProvider(scenario: scenario, now: now),
      persistence: cachePersistence,
      nowProvider: { now }
    )
  }

  static let referenceNow = ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z")!

  private static func reviewUnits(arguments: [String]) -> MeasurementUnits {
    guard
      let flagIndex = arguments.firstIndex(of: "-MeridianReviewUnits"),
      arguments.indices.contains(flagIndex + 1),
      let units = MeasurementUnits(rawValue: arguments[flagIndex + 1])
    else {
      return .system
    }
    return units
  }
}

@MainActor
private final class ReviewWeatherProvider: WeatherProviding {
  static let attributionInfo = WeatherAttributionInfo(
    serviceName: "Apple Weather",
    legalPageURL: URL(string: "https://weather.apple.com/legal-attribution.html")!,
    combinedMarkLightURL: URL(string: "https://review.invalid/apple-weather-mark-light")!,
    combinedMarkDarkURL: URL(string: "https://review.invalid/apple-weather-mark-dark")!
  )

  private let scenario: WeatherReviewScenario
  private let now: Date
  private var requestCount = 0

  init(scenario: WeatherReviewScenario, now: Date) {
    self.scenario = scenario
    self.now = now
  }

  func weather(for location: WeatherLocation) async throws -> CachedWeatherPayload {
    requestCount += 1
    Self.log(
      "weather-request \(location.key.latitudeE4),\(location.key.longitudeE4) "
        + "count=\(requestCount)"
    )
    switch scenario {
    case .staleOffline, .unavailable:
      throw ReviewWeatherError.offline
    case .current, .forecast, .unforecastable:
      return Self.payload(for: location.coordinates, now: now, stale: false)
    }
  }

  func attribution() async throws -> WeatherAttributionInfo {
    Self.log("attribution-request")
    return Self.attributionInfo
  }

  private static func log(_ message: String) {
    guard let data = "MERIDIAN_REVIEW \(message)\n".data(using: .utf8) else { return }
    try? FileHandle.standardError.write(contentsOf: data)
  }

  static func payload(
    for coordinates: WorldCoordinates,
    now: Date,
    stale: Bool
  ) -> CachedWeatherPayload {
    let place = fixture(for: coordinates)
    let firstHour = Date(
      timeIntervalSince1970: floor(now.timeIntervalSince1970 / 3_600) * 3_600
    )
    let fetchedAt = now.addingTimeInterval(stale ? -42 * 60 : -60)
    let expiration = now.addingTimeInterval(stale ? -12 * 60 : 25 * 60)

    return CachedWeatherPayload(
      current: reading(
        date: now,
        temperature: place.temperature,
        condition: place.condition,
        symbol: place.symbol
      ),
      currentExpiresAt: expiration,
      hourly: (0..<72).map { hour in
        let phase = (hour / 6) % 4
        let condition: (String, String, String)
        switch phase {
        case 0: condition = place.condition
        case 1: condition = ("rain", "Rain", "cloud.rain.fill")
        case 2: condition = ("partlyCloudy", "Partly Cloudy", "cloud.sun.fill")
        default: condition = ("clear", "Clear", "sun.max.fill")
        }
        return reading(
          date: firstHour.addingTimeInterval(Double(hour * 3_600)),
          temperature: place.temperature + Double((hour % 8) - 3),
          condition: condition,
          symbol: condition.2
        )
      },
      hourlyExpiresAt: expiration,
      daily: (0..<7).map { day in
        let conditions: [(String, String, String)] = [
          place.condition,
          ("partlyCloudy", "Partly Cloudy", "cloud.sun.fill"),
          ("rain", "Rain", "cloud.rain.fill"),
          ("clear", "Clear", "sun.max.fill"),
        ]
        let condition = conditions[day % conditions.count]
        return WeatherDayReading(
          date: now.addingTimeInterval(Double(day * 86_400)),
          lowTemperatureCelsius: place.temperature - 5 + Double(day % 2),
          highTemperatureCelsius: place.temperature + 3 + Double(day % 3),
          conditionCode: condition.0,
          conditionDescription: condition.1,
          accessibilityDescription: condition.1,
          symbolName: condition.2,
          precipitationChance: condition.0 == "rain" ? 0.7 : 0.1
        )
      },
      dailyExpiresAt: expiration,
      fetchedAt: fetchedAt
    )
  }

  private static func fixture(
    for coordinates: WorldCoordinates
  ) -> (temperature: Double, condition: (String, String, String), symbol: String) {
    switch coordinates.longitude {
    case ..<(-100): return (17, ("rain", "Light Rain", "cloud.rain.fill"), "cloud.rain.fill")
    case -100..<(-30): return (28, ("clear", "Sunny", "sun.max.fill"), "sun.max.fill")
    case -30..<60: return (21, ("partlyCloudy", "Partly Cloudy", "cloud.sun.fill"), "cloud.sun.fill")
    case 60..<145: return (26, ("cloudy", "Cloudy", "cloud.fill"), "cloud.fill")
    default: return (12, ("mostlyClear", "Mostly Clear", "moon.stars.fill"), "moon.stars.fill")
    }
  }

  private static func reading(
    date: Date,
    temperature: Double,
    condition: (String, String, String),
    symbol: String
  ) -> WeatherReading {
    WeatherReading(
      date: date,
      temperatureCelsius: temperature,
      conditionCode: condition.0,
      conditionDescription: condition.1,
      accessibilityDescription: condition.1,
      symbolName: symbol,
      apparentTemperatureCelsius: temperature - 1,
      precipitationChance: condition.0 == "rain" ? 0.65 : 0.08,
      humidity: condition.0 == "rain" ? 0.84 : 0.58,
      windSpeedKilometresPerHour: 14,
      windDirection: "SW",
      visibilityKilometres: 18,
      uvIndex: condition.0 == "clear" ? 5 : 2
    )
  }
}

private enum ReviewWeatherError: Error {
  case offline
}

private final class ReviewWorldDataStore: WorldDataStore {
  private var data: Data?

  init(units: MeasurementUnits) {
    var snapshot = PersistedApplicationData.seed
    snapshot.worlds[0].viewPreferences.units = units
    data = try? JSONEncoder().encode(snapshot)
  }

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private final class ReviewWeatherCacheDataStore: WeatherCacheDataStore {
  private var data: Data?

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}
#endif
