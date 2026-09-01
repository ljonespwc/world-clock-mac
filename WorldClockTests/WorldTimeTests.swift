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
      "Home"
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

  private func date(_ value: String) throws -> Date {
    try XCTUnwrap(ISO8601DateFormatter().date(from: value))
  }
}
