import AppKit
import Foundation

enum LivingClockWeatherFamily: String, CaseIterable, Equatable, Sendable {
  case clear
  case partialCloud = "partial-cloud"
  case overcast
  case lowVisibility = "low-visibility"
  case wind
  case rain
  case storm
  case snow
  case iceWintry = "ice-wintry"
  case extremeHeat = "extreme-heat"

  init?(conditionCode: String) {
    switch conditionCode {
    case "clear", "mostlyClear": self = .clear
    case "partlyCloudy": self = .partialCloud
    case "cloudy", "mostlyCloudy": self = .overcast
    case "blowingDust", "foggy", "haze", "smoky": self = .lowVisibility
    case "breezy", "windy": self = .wind
    case "drizzle", "heavyRain", "rain", "sunShowers": self = .rain
    case "hail", "hurricane", "isolatedThunderstorms", "scatteredThunderstorms",
      "strongStorms", "thunderstorms", "tropicalStorm":
      self = .storm
    case "blizzard", "blowingSnow", "flurries", "heavySnow", "snow", "sunFlurries":
      self = .snow
    case "freezingDrizzle", "freezingRain", "frigid", "sleet", "wintryMix":
      self = .iceWintry
    case "hot": self = .extremeHeat
    default: return nil
    }
  }
}

enum LivingClockForegroundTone: Equatable, Sendable {
  case dark
  case light
}

struct LivingClockScene: Hashable, Sendable {
  let phase: AmbientDaylightPhase
  let family: LivingClockWeatherFamily

  var identifier: String {
    "\(phase.rawValue)-\(family.rawValue)"
  }

  var resourceName: String {
    "living-clock-\(identifier)"
  }

  var foregroundTone: LivingClockForegroundTone {
    switch phase {
    case .day: return .dark
    case .twilight, .night: return .light
    }
  }

  static var allScenes: [LivingClockScene] {
    AmbientDaylightPhase.allCases.flatMap { phase in
      LivingClockWeatherFamily.allCases.map { family in
        LivingClockScene(phase: phase, family: family)
      }
    }
  }

  init(phase: AmbientDaylightPhase, family: LivingClockWeatherFamily) {
    self.phase = phase
    self.family = family
  }

  init?(identifier: String) {
    guard let phase = AmbientDaylightPhase.allCases.first(where: {
      identifier.hasPrefix("\($0.rawValue)-")
    }) else {
      return nil
    }
    let familyName = String(identifier.dropFirst(phase.rawValue.count + 1))
    guard let family = LivingClockWeatherFamily(rawValue: familyName) else { return nil }
    self.init(phase: phase, family: family)
  }

  func image(in bundle: Bundle = .main) -> NSImage? {
    guard let url = bundle.url(
      forResource: resourceName,
      withExtension: "png",
      subdirectory: "LivingClockScenes"
    ) else {
      return nil
    }
    return NSImage(contentsOf: url)
  }
}

enum LivingClockSceneSelection {
  static func resolve(
    phase: AmbientDaylightPhase,
    weather: WeatherPresentation
  ) -> LivingClockScene? {
    guard
      let code = weather.reading?.conditionCode,
      let family = LivingClockWeatherFamily(conditionCode: code)
    else {
      return nil
    }
    return LivingClockScene(phase: phase, family: family)
  }
}

enum LivingClockRotation {
  static let interval: Duration = .seconds(60)
  static let transitionDuration: TimeInterval = 1.2

  static func featuredEntry(
    in world: World,
    selectedEntryID: UUID?
  ) -> WorldEntry? {
    let entries = world.orderedEntries
    return entries.first(where: { $0.id == selectedEntryID })
      ?? world.homeEntry
      ?? entries.first
  }

  static func nextEntryID(
    after selectedEntryID: UUID?,
    in world: World
  ) -> UUID? {
    let entries = world.orderedEntries
    guard !entries.isEmpty else { return nil }
    guard let index = entries.firstIndex(where: { $0.id == selectedEntryID }) else {
      return world.homeEntry?.id ?? entries[0].id
    }
    return entries[(index + 1) % entries.count].id
  }

  static func navigationEntries(in world: World) -> [WorldEntry] {
    world.orderedEntries
  }
}
