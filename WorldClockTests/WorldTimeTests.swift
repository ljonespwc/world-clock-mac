import XCTest

@testable import WorldClock

final class WorldTimeTests: XCTestCase {
  func testVancouverSpringForwardSkipsTwoOClockHour() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let before = try date("2026-03-08T09:59:00Z")
    let after = try date("2026-03-08T10:00:00Z")

    let beforeComponents = WorldTime.localComponents(at: before, in: vancouver)
    let afterComponents = WorldTime.localComponents(at: after, in: vancouver)

    XCTAssertEqual(beforeComponents.hour, 1)
    XCTAssertEqual(beforeComponents.minute, 59)
    XCTAssertEqual(afterComponents.hour, 3)
    XCTAssertEqual(afterComponents.minute, 0)
  }

  func testLondonFallBackRepeatsOneOClockHour() throws {
    let london = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
    let before = try date("2026-10-25T00:59:00Z")
    let after = try date("2026-10-25T01:00:00Z")

    let beforeComponents = WorldTime.localComponents(at: before, in: london)
    let afterComponents = WorldTime.localComponents(at: after, in: london)

    XCTAssertEqual(beforeComponents.hour, 1)
    XCTAssertEqual(beforeComponents.minute, 59)
    XCTAssertEqual(afterComponents.hour, 1)
    XCTAssertEqual(afterComponents.minute, 0)
    XCTAssertEqual(london.secondsFromGMT(for: before), 3_600)
    XCTAssertEqual(london.secondsFromGMT(for: after), 0)
  }

  func testLocalDateComponentsCrossTheInternationalDateBoundary() throws {
    let instant = try date("2026-01-01T07:30:00Z")
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))

    let home = WorldTime.localComponents(at: instant, in: vancouver)
    let remote = WorldTime.localComponents(at: instant, in: tokyo)

    XCTAssertEqual(home.year, 2025)
    XCTAssertEqual(home.month, 12)
    XCTAssertEqual(home.day, 31)
    XCTAssertEqual(remote.year, 2026)
    XCTAssertEqual(remote.month, 1)
    XCTAssertEqual(remote.day, 1)
  }

  func testRelativeDayLabelsUseEachPlacesCivilDate() throws {
    let instant = try date("2026-01-01T07:30:00Z")
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))

    XCTAssertEqual(
      WorldTime.relativeDay(
        at: instant,
        entryTimeZone: vancouver,
        homeTimeZone: vancouver
      ),
      .today
    )
    XCTAssertEqual(
      WorldTime.relativeDay(
        at: instant,
        entryTimeZone: tokyo,
        homeTimeZone: vancouver
      ),
      .tomorrow
    )
    XCTAssertEqual(
      WorldTime.relativeDay(
        at: instant,
        entryTimeZone: vancouver,
        homeTimeZone: tokyo
      ),
      .yesterday
    )
  }

  func testRelativeOffsetUsesFoundationDaylightSavingRulesAtSelectedInstant() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let london = try XCTUnwrap(TimeZone(identifier: "Europe/London"))

    XCTAssertEqual(
      WorldTime.offsetSeconds(
        at: try date("2026-03-20T12:00:00Z"),
        entryTimeZone: london,
        referenceTimeZone: vancouver
      ),
      7 * 3_600
    )
    XCTAssertEqual(
      WorldTime.offsetSeconds(
        at: try date("2026-04-01T12:00:00Z"),
        entryTimeZone: london,
        referenceTimeZone: vancouver
      ),
      8 * 3_600
    )
  }

  func testOffsetLabelsSupportRelativeHomeUTCAndFractionalOffsets() throws {
    let instant = try date("2026-01-15T12:00:00Z")
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let newYork = try XCTUnwrap(TimeZone(identifier: "America/New_York"))
    let kathmandu = try XCTUnwrap(TimeZone(identifier: "Asia/Kathmandu"))

    XCTAssertEqual(
      WorldTime.offsetLabel(
        at: instant,
        entryTimeZone: vancouver,
        homeTimeZone: vancouver,
        mode: .relativeToHome
      ),
      "+0h"
    )
    XCTAssertEqual(
      WorldTime.offsetLabel(
        at: instant,
        entryTimeZone: newYork,
        homeTimeZone: vancouver,
        mode: .relativeToHome
      ),
      "+3h"
    )
    XCTAssertEqual(
      WorldTime.offsetLabel(
        at: instant,
        entryTimeZone: kathmandu,
        homeTimeZone: vancouver,
        mode: .utc
      ),
      "UTC+5:45"
    )
  }

  func testNamedTimeZonesUseFamiliarAbbreviationsInsteadOfNumericGMTLabels() throws {
    let summer = try date("2026-09-02T17:18:00Z")
    let winter = try date("2026-01-15T12:00:00Z")
    let london = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
    let auckland = try XCTUnwrap(TimeZone(identifier: "Pacific/Auckland"))

    XCTAssertEqual(WorldTime.timeZoneAbbreviation(at: summer, in: london), "BST")
    XCTAssertEqual(WorldTime.timeZoneAbbreviation(at: winter, in: london), "GMT")
    XCTAssertEqual(WorldTime.timeZoneAbbreviation(at: summer, in: tokyo), "JST")
    XCTAssertEqual(WorldTime.timeZoneAbbreviation(at: winter, in: auckland), "NZDT")
  }

  func testExplicitTwelveAndTwentyFourHourFormats() throws {
    let instant = try date("2026-09-02T13:05:00Z")
    let utc = try XCTUnwrap(TimeZone(identifier: "UTC"))
    let locale = Locale(identifier: "en_US")

    let twelve = WorldTime.timeString(
      at: instant,
      in: utc,
      clockFormat: .twelveHour,
      locale: locale
    )
    let twentyFour = WorldTime.timeString(
      at: instant,
      in: utc,
      clockFormat: .twentyFourHour,
      locale: locale
    )

    XCTAssertEqual(twelve, "1:05 PM")
    XCTAssertEqual(twentyFour, "13:05")
  }

  func testArabicLocaleUsesLocalizedStructureAndPeriodSplitting() throws {
    let instant = try date("2026-09-02T13:05:00Z")
    let utc = try XCTUnwrap(TimeZone(identifier: "UTC"))
    let arabic = Locale(identifier: "ar_EG")

    let localizedTime = WorldTime.timeString(
      at: instant,
      in: utc,
      clockFormat: .system,
      locale: arabic
    )
    let localizedDate = WorldTime.fullDateString(at: instant, in: utc, locale: arabic)
    let pieces = ClockTimeText.pieces(for: "١:٠٥ م")

    XCTAssertFalse(localizedTime.isEmpty)
    XCTAssertFalse(localizedDate.isEmpty)
    XCTAssertNotEqual(localizedDate, WorldTime.fullDateString(
      at: instant,
      in: utc,
      locale: Locale(identifier: "en_CA")
    ))
    XCTAssertEqual(pieces.clock, "١:٠٥")
    XCTAssertEqual(pieces.period, "م")
    XCTAssertEqual(ClockTimeText.pieces(for: "١:٠٥\u{202F}م").period, "م")
    XCTAssertNil(ClockTimeText.pieces(for: "13:05").period)
  }

  func testSydneySpringForwardAndTokyoNonDSTOffsets() throws {
    let sydney = try XCTUnwrap(TimeZone(identifier: "Australia/Sydney"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
    let before = try date("2026-10-03T15:59:00Z")
    let after = try date("2026-10-03T16:00:00Z")

    XCTAssertEqual(WorldTime.localComponents(at: before, in: sydney).hour, 1)
    XCTAssertEqual(WorldTime.localComponents(at: after, in: sydney).hour, 3)
    XCTAssertEqual(sydney.secondsFromGMT(for: before), 10 * 3_600)
    XCTAssertEqual(sydney.secondsFromGMT(for: after), 11 * 3_600)

    XCTAssertEqual(tokyo.secondsFromGMT(for: try date("2026-01-15T12:00:00Z")), 9 * 3_600)
    XCTAssertEqual(tokyo.secondsFromGMT(for: try date("2026-07-15T12:00:00Z")), 9 * 3_600)
  }

  private func date(_ value: String) throws -> Date {
    try XCTUnwrap(ISO8601DateFormatter().date(from: value))
  }
}
