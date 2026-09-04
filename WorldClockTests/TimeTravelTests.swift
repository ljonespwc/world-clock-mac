import XCTest

@testable import WorldClock

final class TimeTravelTests: XCTestCase {
  func testExpandedHomeContextLabelsDescribeLivePastAndFuture() throws {
    let now = try date("2026-08-31T17:00:00Z")

    XCTAssertEqual(
      HomeClockView.contextLabel(mode: .live, selectedDate: now, referenceDate: now),
      "NOW IN"
    )
    XCTAssertEqual(
      HomeClockView.contextLabel(
        mode: .exploring,
        selectedDate: now.addingTimeInterval(-3_600),
        referenceDate: now
      ),
      "EARLIER IN"
    )
    XCTAssertEqual(
      HomeClockView.contextLabel(
        mode: .exploring,
        selectedDate: now.addingTimeInterval(3_600),
        referenceDate: now
      ),
      "LATER IN"
    )
    XCTAssertEqual(
      HomeClockView.contextLabel(mode: .exploring, selectedDate: now, referenceDate: now),
      "AT THIS TIME IN"
    )
  }

  func testDragPositionMapsToLocalCivilTime() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let anchor = try date("2026-08-31T17:00:00Z")

    let selected = TimeTravel.instant(
      atCivilDayFraction: 0.25,
      onCivilDayContaining: anchor,
      in: vancouver
    )

    XCTAssertEqual(WorldTime.instantString(selected), "2026-08-31 13:00:00 UTC")
    let components = WorldTime.localComponents(at: selected, in: vancouver)
    XCTAssertEqual(components.hour, 6)
    XCTAssertEqual(components.minute, 0)
  }

  func testDifferentTimezoneRowsCanResolveTheSameSharedInstant() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
    let anchor = try date("2026-08-31T17:00:00Z")

    let fromVancouver = TimeTravel.instant(
      atCivilDayFraction: 10.0 / 24,
      onCivilDayContaining: anchor,
      in: vancouver
    )
    let fromTokyo = TimeTravel.instant(
      atCivilDayFraction: 2.0 / 24,
      onCivilDayContaining: anchor,
      in: tokyo
    )

    XCTAssertEqual(fromVancouver, fromTokyo)
    XCTAssertEqual(WorldTime.instantString(fromVancouver), "2026-08-31 17:00:00 UTC")
  }

  func testScrubbingToLaneEndCrossesLocalMidnight() throws {
    let london = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
    let anchor = try date("2026-08-31T12:00:00Z")
    let selected = TimeTravel.instant(
      atCivilDayFraction: 1,
      onCivilDayContaining: anchor,
      in: london
    )

    let components = WorldTime.localComponents(at: selected, in: london)
    XCTAssertEqual(components.day, 1)
    XCTAssertEqual(components.hour, 0)
    XCTAssertEqual(components.minute, 0)
  }

  func testScrubbingChangesTodayTomorrowAndYesterdayRelationships() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let tokyo = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
    let anchor = try date("2026-08-31T17:00:00Z")
    let selected = TimeTravel.instant(
      atCivilDayFraction: 23.0 / 24,
      onCivilDayContaining: anchor,
      in: vancouver
    )

    XCTAssertEqual(
      WorldTime.relativeDay(
        at: selected,
        entryTimeZone: tokyo,
        homeTimeZone: vancouver
      ),
      .tomorrow
    )
    XCTAssertEqual(
      WorldTime.relativeDay(
        at: selected,
        entryTimeZone: vancouver,
        homeTimeZone: tokyo
      ),
      .yesterday
    )
  }

  func testSpringForwardGapResolvesForwardDeterministically() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let anchor = try date("2026-03-08T18:00:00Z")
    let selected = TimeTravel.instant(
      atCivilDayFraction: 2.5 / 24,
      onCivilDayContaining: anchor,
      in: vancouver
    )

    let components = WorldTime.localComponents(at: selected, in: vancouver)
    XCTAssertEqual(components.hour, 3)
    XCTAssertEqual(components.minute, 30)
    XCTAssertEqual(WorldTime.instantString(selected), "2026-03-08 10:30:00 UTC")
  }

  func testFallBackRepeatedHourUsesFirstOccurrenceDeterministically() throws {
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let anchor = try date("2026-11-01T20:00:00Z")
    let selected = TimeTravel.instant(
      atCivilDayFraction: 1.5 / 24,
      onCivilDayContaining: anchor,
      in: vancouver
    )

    XCTAssertEqual(WorldTime.instantString(selected), "2026-11-01 08:30:00 UTC")
    XCTAssertEqual(vancouver.secondsFromGMT(for: selected), -7 * 3_600)
  }

  func testDistanceFormattingCoversPastAndFuture() throws {
    let now = try date("2026-08-31T17:00:00Z")

    XCTAssertEqual(
      TimeTravel.distanceDescription(
        from: now,
        to: now.addingTimeInterval(18 * 3_600)
      ),
      "18 hours from now"
    )
    XCTAssertEqual(
      TimeTravel.distanceDescription(
        from: now,
        to: now.addingTimeInterval(-2 * 86_400)
      ),
      "2 days ago"
    )
  }

  func testSharedRulerSupportsFrozenLongRangeMappingAcrossOneGesture() throws {
    let now = try date("2026-08-31T17:00:00Z")
    let initialOffset = 10 * 86_400.0
    let frozenSpan = TimeTravel.rulerSpan(forSelectedOffset: initialOffset)

    let halfwayBackToNow = TimeTravel.rulerInstant(
      at: 0.75,
      referenceNow: now,
      span: frozenSpan
    )

    XCTAssertEqual(frozenSpan, 10 * 86_400)
    XCTAssertEqual(halfwayBackToNow, now.addingTimeInterval(5 * 86_400))
    XCTAssertEqual(
      TimeTravel.rulerSpan(forSelectedOffset: halfwayBackToNow.timeIntervalSince(now)),
      5 * 86_400
    )
  }

  func testKeyboardIncrementsUseSharedAbsoluteTime() throws {
    let selected = try date("2026-08-31T17:00:00Z")

    XCTAssertEqual(
      TimeTravel.increment(selected, direction: -1, amount: .thirtyMinutes),
      selected.addingTimeInterval(-1_800)
    )
    XCTAssertEqual(
      TimeTravel.increment(selected, direction: 1, amount: .oneHour),
      selected.addingTimeInterval(3_600)
    )
    XCTAssertEqual(
      TimeTravel.increment(selected, direction: 1, amount: .oneDay),
      selected.addingTimeInterval(86_400)
    )
  }

  @MainActor
  func testRapidDragLeavesCanonicalStateAtFinalValue() throws {
    let anchor = try date("2026-08-31T17:00:00Z")
    let vancouver = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let state = ApplicationState(
      persistence: WorldPersistence(store: TimeTravelMemoryStore()),
      selectedDate: anchor,
      startsLiveClock: false
    )
    let positions = Array(stride(from: 0.05, through: 0.95, by: 0.05))

    for position in positions {
      state.explore(
        TimeTravel.instant(
          atCivilDayFraction: position,
          onCivilDayContaining: anchor,
          in: vancouver
        ))
    }

    let expected = TimeTravel.instant(
      atCivilDayFraction: try XCTUnwrap(positions.last),
      onCivilDayContaining: anchor,
      in: vancouver
    )
    XCTAssertEqual(state.selectedInstantMode, .exploring)
    XCTAssertEqual(state.selectedDate, expected)
  }

  @MainActor
  func testReturnToNowRestoresLiveModeAndLiveUpdates() async throws {
    let firstNow = try date("2026-08-31T17:00:00Z")
    var suppliedNow = firstNow
    let state = ApplicationState(
      persistence: WorldPersistence(store: TimeTravelMemoryStore()),
      selectedDate: firstNow,
      startsLiveClock: true,
      liveClockInterval: .milliseconds(10),
      nowProvider: { suppliedNow }
    )
    state.explore(firstNow.addingTimeInterval(86_400))
    suppliedNow = firstNow.addingTimeInterval(60)

    state.returnToLive()
    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertEqual(state.selectedDate, suppliedNow)

    suppliedNow = firstNow.addingTimeInterval(120)
    try await Task.sleep(for: .milliseconds(35))
    XCTAssertEqual(state.selectedDate, suppliedNow)
  }

  @MainActor
  func testOneCanonicalDateDrivesEveryPlaceAndSolarState() throws {
    let initial = try date("2026-06-21T07:00:00Z")
    let explored = try date("2026-06-21T19:00:00Z")
    let state = ApplicationState(
      persistence: WorldPersistence(store: TimeTravelMemoryStore()),
      selectedDate: initial,
      startsLiveClock: false
    )
    state.explore(explored)

    for entry in state.activeWorld.orderedEntries {
      let timeZone = try XCTUnwrap(entry.timeZone)
      let components = WorldTime.localComponents(at: state.selectedDate, in: timeZone)
      let direct = WorldTime.localComponents(at: explored, in: timeZone)
      XCTAssertEqual(components, direct)
    }

    let vancouver = PersistedApplicationData.seed.worlds[0].entries[0]
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let before = SolarAlmanac.snapshot(
      at: initial,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    let after = SolarAlmanac.snapshot(
      at: state.selectedDate,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    guard case .moon = before.marker else {
      return XCTFail("Vancouver should show a moon marker at midnight")
    }
    XCTAssertEqual(after.marker, .sun)
    XCTAssertNotEqual(before.markerPosition, after.markerPosition)
  }

  func testDaylightLaneRangesRespondToExploredCivilDate() throws {
    let vancouver = PersistedApplicationData.seed.worlds[0].entries[0]
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let summer = SolarAlmanac.snapshot(
      at: try date("2026-06-21T19:00:00Z"),
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    let winter = SolarAlmanac.snapshot(
      at: try date("2026-12-21T20:00:00Z"),
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )

    let summerRange = try XCTUnwrap(summer.daylightRanges.first)
    let winterRange = try XCTUnwrap(winter.daylightRanges.first)
    XCTAssertGreaterThan(
      summerRange.end - summerRange.start,
      winterRange.end - winterRange.start
    )
  }

  private func date(_ value: String) throws -> Date {
    try XCTUnwrap(ISO8601DateFormatter().date(from: value))
  }
}

private final class TimeTravelMemoryStore: WorldDataStore {
  var data: Data?

  func loadData() throws -> Data? {
    data
  }

  func saveData(_ data: Data) throws {
    self.data = data
  }
}
