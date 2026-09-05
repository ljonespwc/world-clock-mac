#if DEBUG
import Foundation

enum AmbientReviewScenario: String, CaseIterable {
  case day
  case twilight
  case night
  case staleOffline
  case accessibility
  case exploring
}

@MainActor
struct AmbientReviewConfiguration {
  let applicationState: ApplicationState
  let weatherCoordinator: WeatherCoordinator
  let overrides: AmbientReviewOverrides

  init?(arguments: [String]) {
    guard
      let index = arguments.firstIndex(of: "-MeridianAmbientReview"),
      arguments.indices.contains(index + 1),
      let scenario = AmbientReviewScenario(rawValue: arguments[index + 1])
    else {
      return nil
    }

    let selection: (now: Date, selected: Date, mode: SelectedInstantMode)
    let weatherScenario: WeatherReviewScenario
    switch scenario {
    case .day:
      let date = Self.date("2026-09-01T17:18:00Z")
      selection = (date, date, .live)
      weatherScenario = .current
    case .twilight:
      let date = Self.date("2026-09-02T03:10:00Z")
      selection = (date, date, .live)
      weatherScenario = .current
    case .night:
      let date = Self.date("2026-09-02T08:18:00Z")
      selection = (date, date, .live)
      weatherScenario = .current
    case .staleOffline:
      let date = Self.date("2026-09-01T17:18:00Z")
      selection = (date, date, .live)
      weatherScenario = .staleOffline
    case .accessibility:
      let date = Self.date("2026-09-01T17:18:00Z")
      selection = (date, date, .live)
      weatherScenario = .unavailable
    case .exploring:
      let now = Self.date("2026-09-01T17:18:00Z")
      selection = (now, now.addingTimeInterval(15 * 60 * 60), .exploring)
      weatherScenario = .forecast
    }

    var weatherArguments = arguments
    if !weatherArguments.contains("-MeridianWeatherReview") {
      weatherArguments.append(contentsOf: ["-MeridianWeatherReview", weatherScenario.rawValue])
    }
    guard let weather = WeatherReviewConfiguration(
      arguments: weatherArguments,
      nowOverride: selection.now,
      selectedDateOverride: selection.selected,
      selectedInstantModeOverride: selection.mode
    ) else {
      return nil
    }
    applicationState = weather.applicationState
    weatherCoordinator = weather.weatherCoordinator
    overrides = AmbientReviewOverrides(
      reduceMotion: scenario == .accessibility,
      increasedContrast: scenario == .accessibility,
      accessibilityText: scenario == .accessibility,
      scene: Self.scene(arguments: arguments)
    )
  }

  static func scenario(arguments: [String]) -> AmbientReviewScenario? {
    guard
      let index = arguments.firstIndex(of: "-MeridianAmbientReview"),
      arguments.indices.contains(index + 1)
    else { return nil }
    return AmbientReviewScenario(rawValue: arguments[index + 1])
  }

  static func scene(arguments: [String]) -> LivingClockScene? {
    guard
      let index = arguments.firstIndex(of: "-MeridianLivingClockScene"),
      arguments.indices.contains(index + 1)
    else {
      return nil
    }
    return LivingClockScene(identifier: arguments[index + 1])
  }

  private static func date(_ value: String) -> Date {
    ISO8601DateFormatter().date(from: value)!
  }
}
#endif
