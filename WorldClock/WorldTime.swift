import Foundation

enum RelativeDay: Equatable, Sendable {
  case yesterday
  case today
  case tomorrow
  case other(Int)

  var label: String {
    switch self {
    case .yesterday: "Yesterday"
    case .today: "Today"
    case .tomorrow: "Tomorrow"
    case .other(let difference): difference < 0 ? "Earlier" : "Later"
    }
  }
}

enum WorldTime {
  static func localComponents(
    at date: Date,
    in timeZone: TimeZone,
    calendarIdentifier: Calendar.Identifier = .gregorian
  ) -> DateComponents {
    var calendar = Calendar(identifier: calendarIdentifier)
    calendar.timeZone = timeZone
    return calendar.dateComponents(
      [.era, .year, .month, .day, .hour, .minute, .second],
      from: date
    )
  }

  static func relativeDay(
    at date: Date,
    entryTimeZone: TimeZone,
    homeTimeZone: TimeZone
  ) -> RelativeDay {
    let home = localComponents(at: date, in: homeTimeZone)
    let entry = localComponents(at: date, in: entryTimeZone)

    var comparisonCalendar = Calendar(identifier: .gregorian)
    comparisonCalendar.locale = Locale(identifier: "en_US_POSIX")
    comparisonCalendar.timeZone = TimeZone(secondsFromGMT: 0)!

    guard
      let homeDate = comparisonCalendar.date(
        from: DateComponents(year: home.year, month: home.month, day: home.day)),
      let entryDate = comparisonCalendar.date(
        from: DateComponents(year: entry.year, month: entry.month, day: entry.day)),
      let difference = comparisonCalendar.dateComponents(
        [.day], from: homeDate, to: entryDate
      ).day
    else {
      return .today
    }

    switch difference {
    case -1: return .yesterday
    case 0: return .today
    case 1: return .tomorrow
    default: return .other(difference)
    }
  }

  static func offsetSeconds(
    at date: Date,
    entryTimeZone: TimeZone,
    referenceTimeZone: TimeZone
  ) -> Int {
    entryTimeZone.secondsFromGMT(for: date) - referenceTimeZone.secondsFromGMT(for: date)
  }

  static func offsetLabel(
    at date: Date,
    entryTimeZone: TimeZone,
    homeTimeZone: TimeZone,
    mode: OffsetMode
  ) -> String {
    switch mode {
    case .relativeToHome:
      let seconds = offsetSeconds(
        at: date,
        entryTimeZone: entryTimeZone,
        referenceTimeZone: homeTimeZone
      )
      return signedOffset(seconds, suffix: "h")
    case .utc:
      let seconds = entryTimeZone.secondsFromGMT(for: date)
      return seconds == 0 ? "UTC" : "UTC\(signedOffset(seconds))"
    }
  }

  static func timeZoneAbbreviation(at date: Date, in timeZone: TimeZone) -> String {
    let systemAbbreviation = timeZone.abbreviation(for: date) ?? ""
    let isNumericOffset = systemAbbreviation.hasPrefix("GMT+")
      || systemAbbreviation.hasPrefix("GMT-")
      || systemAbbreviation.hasPrefix("UTC+")
      || systemAbbreviation.hasPrefix("UTC-")

    if !systemAbbreviation.isEmpty, !isNumericOffset {
      return systemAbbreviation
    }

    let nameStyle: TimeZone.NameStyle = timeZone.isDaylightSavingTime(for: date)
      ? .daylightSaving
      : .standard
    if let longName = timeZone.localizedName(
      for: nameStyle,
      locale: Locale(identifier: "en_CA")
    ) {
      let initials = longName
        .split(whereSeparator: { !$0.isLetter })
        .compactMap(\.first)
        .map(String.init)
        .joined()
        .uppercased()
      if (2...6).contains(initials.count) {
        return initials
      }
    }

    return systemAbbreviation.isEmpty ? timeZone.identifier : systemAbbreviation
  }

  static func timeString(
    at date: Date,
    in timeZone: TimeZone,
    clockFormat: ClockFormat,
    locale: Locale = .autoupdatingCurrent
  ) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone

    switch clockFormat {
    case .system:
      formatter.setLocalizedDateFormatFromTemplate("jmm")
    case .twelveHour:
      formatter.dateFormat = "h:mm a"
    case .twentyFourHour:
      formatter.dateFormat = "HH:mm"
    }
    return formatter.string(from: date)
  }

  static func dateString(
    at date: Date,
    in timeZone: TimeZone,
    locale: Locale = .autoupdatingCurrent
  ) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("EEE MMM d")
    return formatter.string(from: date)
  }

  static func fullDateString(
    at date: Date,
    in timeZone: TimeZone,
    locale: Locale = .autoupdatingCurrent
  ) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("EEEE MMMM d")
    return formatter.string(from: date)
  }

  static func fullDateWithYearString(
    at date: Date,
    in timeZone: TimeZone,
    locale: Locale = .autoupdatingCurrent
  ) -> String {
    let formatter = DateFormatter()
    formatter.locale = locale
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("EEEE MMMM d y")
    return formatter.string(from: date)
  }

  static func instantString(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "yyyy-MM-dd HH:mm:ss 'UTC'"
    return formatter.string(from: date)
  }


  private static func signedOffset(_ seconds: Int, suffix: String = "") -> String {
    let sign = seconds < 0 ? "−" : "+"
    let absoluteMinutes = abs(seconds) / 60
    let hours = absoluteMinutes / 60
    let minutes = absoluteMinutes % 60
    if minutes == 0 {
      return "\(sign)\(hours)\(suffix)"
    }
    return String(format: "%@%d:%02d%@", sign, hours, minutes, suffix)
  }
}
