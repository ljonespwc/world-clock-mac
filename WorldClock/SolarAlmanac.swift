import Combine
import Foundation
import simd

enum SolarDayCondition: Equatable, Sendable {
  case regular
  case polarDay
  case polarNight
  case unavailable
}

enum SolarEventKind: Equatable, Sendable {
  case sunrise
  case sunset
}

struct SolarEvent: Equatable, Sendable {
  var kind: SolarEventKind
  var date: Date
}

struct DaylightRange: Equatable, Sendable {
  var start: Double
  var end: Double
}

struct SolarDay: Equatable, Sendable {
  var condition: SolarDayCondition
  var events: [SolarEvent]
  var startsInDaylight: Bool

  var sunrise: Date? {
    events.first { $0.kind == .sunrise }?.date
  }

  var sunset: Date? {
    events.first { $0.kind == .sunset }?.date
  }
}

enum LunarPhase: Int, CaseIterable, Equatable, Sendable {
  case newMoon
  case waxingCrescent
  case firstQuarter
  case waxingGibbous
  case fullMoon
  case waningGibbous
  case lastQuarter
  case waningCrescent

  var symbolName: String {
    switch self {
    case .newMoon: "moonphase.new.moon"
    case .waxingCrescent: "moonphase.waxing.crescent"
    case .firstQuarter: "moonphase.first.quarter"
    case .waxingGibbous: "moonphase.waxing.gibbous"
    case .fullMoon: "moonphase.full.moon"
    case .waningGibbous: "moonphase.waning.gibbous"
    case .lastQuarter: "moonphase.last.quarter"
    case .waningCrescent: "moonphase.waning.crescent"
    }
  }

  var accessibilityLabel: String {
    switch self {
    case .newMoon: "new moon"
    case .waxingCrescent: "waxing crescent moon"
    case .firstQuarter: "first quarter moon"
    case .waxingGibbous: "waxing gibbous moon"
    case .fullMoon: "full moon"
    case .waningGibbous: "waning gibbous moon"
    case .lastQuarter: "last quarter moon"
    case .waningCrescent: "waning crescent moon"
    }
  }
}

enum CelestialMarker: Equatable, Sendable {
  case sun
  case moon(LunarPhase)

  var accessibilityLabel: String {
    switch self {
    case .sun: "sun"
    case .moon(let phase): phase.accessibilityLabel
    }
  }
}

struct SolarAlmanacSnapshot: Equatable, Sendable {
  var day: SolarDay
  var daylightRanges: [DaylightRange]
  var markerPosition: Double
  var marker: CelestialMarker?
}

enum SolarTransitionCopy {
  static func description(
    at date: Date,
    snapshot: SolarAlmanacSnapshot,
    coordinates: WorldCoordinates,
    timeZone: TimeZone
  ) -> String {
    switch snapshot.day.condition {
    case .polarDay:
      return "Sun above the horizon all day"
    case .polarNight:
      return "Sun below the horizon all day"
    case .unavailable:
      return "Daylight transition unavailable"
    case .regular:
      if let event = nextEvent(after: date, in: snapshot.day) {
        return description(of: event, after: date)
      }

      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = timeZone
      guard let nextDayDate = calendar.date(byAdding: .day, value: 1, to: date) else {
        return "Next daylight transition unavailable"
      }
      let nextDay = SolarAlmanac.day(
        containing: nextDayDate,
        coordinates: coordinates,
        timeZone: timeZone
      )
      if let event = nextEvent(after: date, in: nextDay) {
        return description(of: event, after: date)
      }
      switch nextDay.condition {
      case .polarDay:
        return "Sun above the horizon all day tomorrow"
      case .polarNight:
        return "Sun below the horizon all day tomorrow"
      case .regular, .unavailable:
        return "Next daylight transition unavailable"
      }
    }
  }

  private static func nextEvent(after date: Date, in day: SolarDay) -> SolarEvent? {
    day.events
      .filter { $0.date > date }
      .min { $0.date < $1.date }
  }

  private static func description(of event: SolarEvent, after date: Date) -> String {
    let totalMinutes = max(1, Int(ceil(event.date.timeIntervalSince(date) / 60)))
    let hours = totalMinutes / 60
    let minutes = totalMinutes % 60
    let eventName = event.kind == .sunrise ? "Sunrise" : "Sunset"

    if hours == 0 {
      return "\(eventName) in \(minutes) min"
    }
    if minutes == 0 {
      return "\(eventName) in \(hours) hr"
    }
    return "\(eventName) in \(hours) hr \(minutes) min"
  }
}

enum SolarAlmanac {
  /// The standard apparent altitude of the Sun's centre at sunrise and sunset.
  private static let apparentHorizonSine = sin(-0.833 * .pi / 180)
  private static let searchStep: TimeInterval = 10 * 60
  private static let synodicMonth = 29.530588853
  private static let knownNewMoon = Date(timeIntervalSince1970: 947_182_440)

  static func day(
    containing date: Date,
    coordinates: WorldCoordinates,
    timeZone: TimeZone
  ) -> SolarDay {
    guard coordinates.isValid, let interval = civilDay(containing: date, in: timeZone) else {
      return SolarDay(condition: .unavailable, events: [], startsInDaylight: false)
    }

    let startsInDaylight = altitudeIndicator(
      at: interval.start,
      coordinates: coordinates
    ) >= 0
    var events: [SolarEvent] = []
    var previousDate = interval.start
    var previousValue = altitudeIndicator(at: previousDate, coordinates: coordinates)
    var minimumValue = previousValue
    var maximumValue = previousValue

    while previousDate < interval.end {
      let nextDate = min(previousDate.addingTimeInterval(searchStep), interval.end)
      let nextValue = altitudeIndicator(at: nextDate, coordinates: coordinates)
      minimumValue = min(minimumValue, nextValue)
      maximumValue = max(maximumValue, nextValue)

      if previousValue < 0, nextValue >= 0 {
        events.append(
          SolarEvent(
            kind: .sunrise,
            date: crossing(
              from: previousDate,
              to: nextDate,
              coordinates: coordinates,
              rising: true
            )
          ))
      } else if previousValue >= 0, nextValue < 0 {
        events.append(
          SolarEvent(
            kind: .sunset,
            date: crossing(
              from: previousDate,
              to: nextDate,
              coordinates: coordinates,
              rising: false
            )
          ))
      }

      previousDate = nextDate
      previousValue = nextValue
    }

    if !events.isEmpty {
      return SolarDay(
        condition: .regular,
        events: events.sorted { $0.date < $1.date },
        startsInDaylight: startsInDaylight
      )
    }

    if minimumValue >= 0 {
      return SolarDay(condition: .polarDay, events: [], startsInDaylight: true)
    }
    if maximumValue < 0 {
      return SolarDay(condition: .polarNight, events: [], startsInDaylight: false)
    }
    return SolarDay(condition: .unavailable, events: [], startsInDaylight: false)
  }

  static func snapshot(
    at date: Date,
    coordinates: WorldCoordinates,
    timeZone: TimeZone,
    day: SolarDay? = nil
  ) -> SolarAlmanacSnapshot {
    let resolvedDay = day ?? self.day(
      containing: date,
      coordinates: coordinates,
      timeZone: timeZone
    )
    let marker: CelestialMarker?
    if resolvedDay.condition == .unavailable || !coordinates.isValid {
      marker = nil
    } else if altitudeIndicator(at: date, coordinates: coordinates) >= 0 {
      marker = .sun
    } else {
      marker = .moon(lunarPhase(at: date))
    }
    return SolarAlmanacSnapshot(
      day: resolvedDay,
      daylightRanges: daylightRanges(for: resolvedDay, in: timeZone),
      markerPosition: civilDayFraction(at: date, in: timeZone),
      marker: marker
    )
  }

  static func civilDayFraction(at date: Date, in timeZone: TimeZone) -> Double {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let components = calendar.dateComponents([.hour, .minute, .second, .nanosecond], from: date)
    let seconds = Double((components.hour ?? 0) * 3_600)
      + Double((components.minute ?? 0) * 60)
      + Double(components.second ?? 0)
      + Double(components.nanosecond ?? 0) / 1_000_000_000
    return min(max(seconds / 86_400, 0), 1)
  }

  static func lunarPhase(at date: Date) -> LunarPhase {
    let elapsedDays = date.timeIntervalSince(knownNewMoon) / 86_400
    let normalizedAge = positiveRemainder(elapsedDays, dividedBy: synodicMonth) / synodicMonth
    let phaseIndex = Int((normalizedAge * 8 + 0.5).rounded(.down)) % 8
    return LunarPhase(rawValue: phaseIndex) ?? .newMoon
  }

  private static func civilDay(containing date: Date, in timeZone: TimeZone) -> DateInterval? {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let start = calendar.startOfDay(for: date)
    guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
    return DateInterval(start: start, end: end)
  }

  private static func altitudeIndicator(
    at date: Date,
    coordinates: WorldCoordinates
  ) -> Double {
    let latitude = coordinates.latitude * .pi / 180
    let longitude = coordinates.longitude * .pi / 180
    let observer = SIMD3(
      cos(latitude) * sin(longitude),
      sin(latitude),
      cos(latitude) * cos(longitude)
    )
    return simd_dot(observer, SunPosition.direction(at: date)) - apparentHorizonSine
  }

  private static func crossing(
    from start: Date,
    to end: Date,
    coordinates: WorldCoordinates,
    rising: Bool
  ) -> Date {
    var lower = start
    var upper = end
    for _ in 0..<28 {
      let midpoint = lower.addingTimeInterval(upper.timeIntervalSince(lower) / 2)
      let value = altitudeIndicator(at: midpoint, coordinates: coordinates)
      if rising {
        if value >= 0 {
          upper = midpoint
        } else {
          lower = midpoint
        }
      } else if value >= 0 {
        lower = midpoint
      } else {
        upper = midpoint
      }
    }
    return lower.addingTimeInterval(upper.timeIntervalSince(lower) / 2)
  }

  private static func daylightRanges(
    for day: SolarDay,
    in timeZone: TimeZone
  ) -> [DaylightRange] {
    switch day.condition {
    case .polarDay:
      return [DaylightRange(start: 0, end: 1)]
    case .polarNight, .unavailable:
      return []
    case .regular:
      var ranges: [DaylightRange] = []
      var isDaylight = day.startsInDaylight
      var rangeStart = isDaylight ? 0.0 : nil

      for event in day.events.sorted(by: { $0.date < $1.date }) {
        let position = civilDayFraction(at: event.date, in: timeZone)
        switch event.kind {
        case .sunrise:
          if !isDaylight {
            rangeStart = position
            isDaylight = true
          }
        case .sunset:
          if isDaylight {
            ranges.append(DaylightRange(start: rangeStart ?? 0, end: position))
            rangeStart = nil
            isDaylight = false
          }
        }
      }

      if isDaylight {
        ranges.append(DaylightRange(start: rangeStart ?? 0, end: 1))
      }
      return ranges
    }
  }

  private static func positiveRemainder(_ value: Double, dividedBy divisor: Double) -> Double {
    let remainder = value.truncatingRemainder(dividingBy: divisor)
    return remainder >= 0 ? remainder : remainder + divisor
  }
}

@MainActor
final class SolarAlmanacCache: ObservableObject {
  private struct Key: Hashable {
    var latitude: UInt64
    var longitude: UInt64
    var timeZoneIdentifier: String
    var year: Int
    var month: Int
    var day: Int
  }

  private var days: [Key: SolarDay] = [:]

  func snapshot(
    at date: Date,
    entry: WorldEntry,
    timeZone: TimeZone
  ) -> SolarAlmanacSnapshot {
    snapshot(
      at: date,
      coordinates: entry.coordinates,
      timeZone: timeZone
    )
  }

  func snapshot(
    at date: Date,
    coordinates: WorldCoordinates,
    timeZone: TimeZone
  ) -> SolarAlmanacSnapshot {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let components = calendar.dateComponents([.year, .month, .day], from: date)
    let key = Key(
      latitude: coordinates.latitude.bitPattern,
      longitude: coordinates.longitude.bitPattern,
      timeZoneIdentifier: timeZone.identifier,
      year: components.year ?? 0,
      month: components.month ?? 0,
      day: components.day ?? 0
    )
    let day = days[key] ?? SolarAlmanac.day(
      containing: date,
      coordinates: coordinates,
      timeZone: timeZone
    )
    days[key] = day
    return SolarAlmanac.snapshot(
      at: date,
      coordinates: coordinates,
      timeZone: timeZone,
      day: day
    )
  }
}
