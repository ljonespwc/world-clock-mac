import Foundation

enum TimeTravelIncrement: Equatable, Sendable {
  case thirtyMinutes
  case oneHour
  case oneDay

  var timeInterval: TimeInterval {
    switch self {
    case .thirtyMinutes: 30 * 60
    case .oneHour: 60 * 60
    case .oneDay: 24 * 60 * 60
    }
  }
}

enum TimeTravel {
  static func rulerSpan(forSelectedOffset offset: TimeInterval) -> TimeInterval {
    max(3 * 86_400, ceil(abs(offset) / 86_400) * 86_400)
  }

  static func rulerInstant(
    at fraction: Double,
    referenceNow: Date,
    span: TimeInterval
  ) -> Date {
    let clamped = min(max(fraction, 0), 1)
    let offset = (clamped * 2 - 1) * max(span, 0)
    return referenceNow.addingTimeInterval(offset)
  }

  static func instant(
    atCivilDayFraction fraction: Double,
    onCivilDayContaining anchor: Date,
    in timeZone: TimeZone
  ) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.locale = Locale(identifier: "en_US_POSIX")
    calendar.timeZone = timeZone

    let dayStart = calendar.startOfDay(for: anchor)
    let clamped = min(max(fraction, 0), 1)
    if clamped == 1 {
      return calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart
    }

    let totalSeconds = min(Int((clamped * 86_400).rounded()), 86_399)
    let hour = totalSeconds / 3_600
    let minute = (totalSeconds % 3_600) / 60
    let second = totalSeconds % 60
    let day = calendar.dateComponents([.era, .year, .month, .day], from: dayStart)
    var target = DateComponents()
    target.calendar = calendar
    target.timeZone = timeZone
    target.era = day.era
    target.year = day.year
    target.month = day.month
    target.day = day.day
    target.hour = hour
    target.minute = minute
    target.second = second

    return calendar.nextDate(
      after: dayStart.addingTimeInterval(-1),
      matching: target,
      matchingPolicy: .nextTimePreservingSmallerComponents,
      repeatedTimePolicy: .first,
      direction: .forward
    ) ?? dayStart
  }

  static func increment(
    _ date: Date,
    direction: Int,
    amount: TimeTravelIncrement
  ) -> Date {
    date.addingTimeInterval(Double(direction.signum()) * amount.timeInterval)
  }

  static func distanceDescription(from now: Date, to selectedDate: Date) -> String {
    let interval = selectedDate.timeIntervalSince(now)
    let absolute = abs(interval)
    guard absolute >= 30 else { return "At now" }

    let value: Int
    let unit: String
    if absolute < 90 * 60 {
      value = max(Int((absolute / 60).rounded()), 1)
      unit = value == 1 ? "minute" : "minutes"
    } else if absolute < 36 * 60 * 60 {
      value = max(Int((absolute / 3_600).rounded()), 1)
      unit = value == 1 ? "hour" : "hours"
    } else {
      value = max(Int((absolute / 86_400).rounded()), 1)
      unit = value == 1 ? "day" : "days"
    }

    return interval < 0 ? "\(value) \(unit) ago" : "\(value) \(unit) from now"
  }
}
