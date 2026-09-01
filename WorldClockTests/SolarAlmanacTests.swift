import XCTest

@testable import WorldClock

final class SolarAlmanacTests: XCTestCase {
  func testVancouverSummerSolsticeSunriseAndSunsetAreRepresentative() throws {
    let timeZone = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let selected = try date("2026-06-21T19:00:00Z")
    let day = SolarAlmanac.day(
      containing: selected,
      coordinates: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
      timeZone: timeZone
    )

    XCTAssertEqual(day.condition, .regular)
    let sunrise = try XCTUnwrap(day.sunrise)
    let sunset = try XCTUnwrap(day.sunset)
    XCTAssertTrue((4 * 60 + 55)...(5 * 60 + 25) ~= localMinutes(sunrise, in: timeZone))
    XCTAssertTrue((21 * 60 + 5)...(21 * 60 + 35) ~= localMinutes(sunset, in: timeZone))
  }

  func testEquatorialEquinoxHasRoughlyTwelveHoursOfDaylight() throws {
    let timeZone = try XCTUnwrap(TimeZone(identifier: "America/Guayaquil"))
    let selected = try date("2026-03-20T17:00:00Z")
    let day = SolarAlmanac.day(
      containing: selected,
      coordinates: WorldCoordinates(latitude: -0.1807, longitude: -78.4678),
      timeZone: timeZone
    )

    let sunrise = try XCTUnwrap(day.sunrise)
    let sunset = try XCTUnwrap(day.sunset)
    XCTAssertEqual(day.condition, .regular)
    XCTAssertEqual(sunset.timeIntervalSince(sunrise) / 3_600, 12, accuracy: 0.25)
  }

  func testTromsoPolarDayAndPolarNight() throws {
    let timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/Oslo"))
    let coordinates = WorldCoordinates(latitude: 69.6492, longitude: 18.9553)

    XCTAssertEqual(
      SolarAlmanac.day(
        containing: try date("2026-06-21T12:00:00Z"),
        coordinates: coordinates,
        timeZone: timeZone
      ).condition,
      .polarDay
    )
    XCTAssertEqual(
      SolarAlmanac.day(
        containing: try date("2026-12-21T12:00:00Z"),
        coordinates: coordinates,
        timeZone: timeZone
      ).condition,
      .polarNight
    )
  }

  func testMarkerPositionAndSnapshotAreDeterministicForFixedInstant() throws {
    let timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
    let selected = try date("2026-01-01T17:30:00Z")
    let coordinates = WorldCoordinates(latitude: 35.6762, longitude: 139.6503)

    let first = SolarAlmanac.snapshot(
      at: selected,
      coordinates: coordinates,
      timeZone: timeZone
    )
    let second = SolarAlmanac.snapshot(
      at: selected,
      coordinates: coordinates,
      timeZone: timeZone
    )

    XCTAssertEqual(first, second)
    XCTAssertEqual(first.markerPosition, 2.5 / 24, accuracy: 0.000_001)
    guard case .moon = first.marker else {
      return XCTFail("Tokyo should have a moon marker at 2:30 AM")
    }
  }

  func testInvalidCoordinatesReturnUnavailableWithoutMarker() throws {
    let timeZone = try XCTUnwrap(TimeZone(identifier: "UTC"))
    let snapshot = SolarAlmanac.snapshot(
      at: try date("2026-01-01T12:00:00Z"),
      coordinates: WorldCoordinates(latitude: 200, longitude: 0),
      timeZone: timeZone
    )

    XCTAssertEqual(snapshot.day.condition, .unavailable)
    XCTAssertNil(snapshot.marker)
    XCTAssertTrue(snapshot.daylightRanges.isEmpty)
  }

  private func date(_ value: String) throws -> Date {
    try XCTUnwrap(ISO8601DateFormatter().date(from: value))
  }

  private func localMinutes(_ date: Date, in timeZone: TimeZone) -> Int {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let components = calendar.dateComponents([.hour, .minute], from: date)
    return (components.hour ?? 0) * 60 + (components.minute ?? 0)
  }
}
