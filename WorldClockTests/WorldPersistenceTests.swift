import XCTest

@testable import WorldClock

final class WorldPersistenceTests: XCTestCase {
  func testFreshLaunchRequiresHomeConfirmationWithoutPersistingTheDevelopmentSeed() {
    let store = MemoryWorldDataStore()

    let restoration = WorldPersistence(store: store).restoreForLaunch()

    XCTAssertTrue(restoration.requiresHomeConfirmation)
    XCTAssertEqual(restoration.snapshot, .seed)
    XCTAssertNil(store.data)
  }

  @MainActor
  func testConfirmingFirstRunHomeCreatesOnePlacePrivateWorldAndPersistsIt() throws {
    let store = MemoryWorldDataStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let homeID = UUID(uuidString: "E1000000-0000-4000-8000-000000000001")!
    let victoria = PlaceSearchResult(
      id: "victoria",
      name: "Victoria",
      city: "Victoria",
      context: "British Columbia, Canada",
      timeZoneIdentifier: "America/Vancouver",
      coordinates: WorldCoordinates(latitude: 48.4284, longitude: -123.3656)
    )

    XCTAssertTrue(state.requiresHomeConfirmation)
    XCTAssertTrue(state.confirmFirstRunHome(victoria, id: homeID))
    XCTAssertFalse(state.requiresHomeConfirmation)
    XCTAssertEqual(state.worlds.count, 1)
    XCTAssertEqual(state.activeWorldID, PersistedApplicationData.personalWorldID)
    XCTAssertEqual(state.activeWorld.orderedEntries.map(\.city), ["Victoria"])
    XCTAssertEqual(state.activeWorld.homeEntryID, homeID)
    XCTAssertEqual(state.focusedPlace?.source, .saved(homeID))

    let restored = ApplicationState(persistence: persistence, startsLiveClock: false)
    XCTAssertFalse(restored.requiresHomeConfirmation)
    XCTAssertEqual(restored.activeWorld.orderedEntries.map(\.city), ["Victoria"])
  }

  @MainActor
  func testFirstRunRejectsAHomeThatCouldNotBeShared() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: MemoryWorldDataStore()),
      startsLiveClock: false
    )
    let oversizedCity = String(
      repeating: "V",
      count: WorldDocumentLimits.maximumCityLength + 1
    )
    let invalid = PlaceSearchResult(
      id: "oversized-home",
      name: oversizedCity,
      city: oversizedCity,
      context: "British Columbia, Canada",
      timeZoneIdentifier: "America/Vancouver",
      coordinates: WorldCoordinates(latitude: 48.4284, longitude: -123.3656)
    )

    XCTAssertFalse(state.confirmFirstRunHome(invalid))
    XCTAssertTrue(state.requiresHomeConfirmation)
  }

  func testRoundTripPreservesMultipleWorldsActiveWorldEntriesAndPreferences() {
    let store = MemoryWorldDataStore()
    let persistence = WorldPersistence(store: store)

    var personal = PersistedApplicationData.seed.worlds[0]
    personal.viewPreferences = WorldViewPreferences(
      clockFormat: .twentyFourHour,
      units: .metric,
      offsetMode: .utc,
      lastUsedView: .globe
    )
    var work = personal
    work.id = UUID(uuidString: "B2000000-0000-4000-8000-000000000001")!
    work.name = "Work"

    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: [personal, work],
      activeWorldID: work.id
    )

    XCTAssertTrue(persistence.save(snapshot))
    XCTAssertEqual(persistence.restore(), snapshot)
  }

  func testMissingLocalDataSeedsOnePrivatePersonalWorldAndPersistsRepair() {
    let store = MemoryWorldDataStore()
    let restored = WorldPersistence(store: store).restore()

    XCTAssertEqual(restored, .seed)
    XCTAssertEqual(restored.worlds.count, 1)
    XCTAssertEqual(restored.activeWorld?.orderedEntries.count, 5)
    XCTAssertNotNil(store.data)
  }

  func testCorruptLocalDataFallsBackSafely() {
    let store = MemoryWorldDataStore(data: Data("not-json".utf8))

    XCTAssertEqual(WorldPersistence(store: store).restore(), .seed)
  }

  func testInvalidTimezoneFallsBackSafely() throws {
    let store = MemoryWorldDataStore()
    var invalid = PersistedApplicationData.seed
    invalid.worlds[0].entries[0].timeZoneIdentifier = "Mars/Olympus_Mons"
    store.data = try JSONEncoder().encode(invalid)

    XCTAssertEqual(WorldPersistence(store: store).restore(), .seed)
  }

  func testMissingActiveWorldFallsBackSafely() throws {
    let store = MemoryWorldDataStore()
    var invalid = PersistedApplicationData.seed
    invalid.activeWorldID = UUID()
    store.data = try JSONEncoder().encode(invalid)

    XCTAssertEqual(WorldPersistence(store: store).restore(), .seed)
  }

  func testPartiallyDamagedStorePreservesValidWorldsAndRepairsActiveWorld() throws {
    let store = MemoryWorldDataStore()
    var work = PersistedApplicationData.seed.worlds[0]
    work.id = UUID(uuidString: "B2000000-0000-4000-8000-000000000001")!
    work.name = "Work"
    var damaged = work
    damaged.id = UUID(uuidString: "B2000000-0000-4000-8000-000000000002")!
    damaged.name = "Damaged"
    damaged.entries[0].timeZoneIdentifier = "Mars/Olympus_Mons"
    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: [PersistedApplicationData.seed.worlds[0], work, damaged],
      activeWorldID: damaged.id
    )
    store.data = try JSONEncoder().encode(snapshot)

    let restored = WorldPersistence(store: store).restore()

    XCTAssertEqual(restored.worlds.map(\.name), ["My World", "Work"])
    XCTAssertEqual(restored.activeWorldID, PersistedApplicationData.personalWorldID)
    XCTAssertEqual(try JSONDecoder().decode(PersistedApplicationData.self, from: XCTUnwrap(store.data)), restored)
  }

  func testMissingPersonalWorldIsRecreatedWithoutDiscardingAValidWorld() throws {
    let store = MemoryWorldDataStore()
    var work = PersistedApplicationData.seed.worlds[0]
    work.id = UUID(uuidString: "B2000000-0000-4000-8000-000000000003")!
    work.name = "Work"
    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: [work],
      activeWorldID: work.id
    )
    store.data = try JSONEncoder().encode(snapshot)

    let restored = WorldPersistence(store: store).restore()

    XCTAssertEqual(restored.worlds.map(\.name), ["My World", "Work"])
    XCTAssertEqual(restored.activeWorldID, work.id)
    XCTAssertTrue(restored.isValid)
  }

  @MainActor
  func testApplicationStateOwnsLiveClockUpdates() async throws {
    let selected = Date(timeIntervalSince1970: 0)
    let state = ApplicationState(
      persistence: WorldPersistence(store: MemoryWorldDataStore()),
      selectedDate: selected,
      liveClockInterval: .milliseconds(10)
    )

    try await Task.sleep(for: .milliseconds(40))

    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertGreaterThan(state.selectedDate, selected)
  }

  @MainActor
  func testLiveClockTaskDoesNotRetainApplicationStateDuringSleep() async throws {
    var state: ApplicationState? = ApplicationState(
      persistence: WorldPersistence(store: MemoryWorldDataStore()),
      liveClockInterval: .seconds(60)
    )
    weak let releasedState = state

    await Task.yield()
    state = nil
    for _ in 0..<5 where releasedState != nil {
      await Task.yield()
    }

    XCTAssertNil(releasedState)
  }

  @MainActor
  func testApplicationStateKeepsOneCanonicalInstantAndExplicitMode() throws {
    let selected = try XCTUnwrap(
      ISO8601DateFormatter().date(from: "2026-08-31T17:18:00Z"))
    let explored = selected.addingTimeInterval(3_600)
    let state = ApplicationState(
      persistence: WorldPersistence(store: MemoryWorldDataStore()),
      selectedDate: selected,
      startsLiveClock: false
    )

    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertEqual(state.selectedDate, selected)

    state.explore(explored)
    state.updateLiveInstant(selected.addingTimeInterval(7_200))

    XCTAssertEqual(state.selectedInstantMode, .exploring)
    XCTAssertEqual(state.selectedDate, explored)

    state.returnToLive(at: selected)
    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertEqual(state.selectedDate, selected)
  }

  func testProductionLiveClockScheduleAlignsToTheNextMinute() {
    let instant = Date(timeIntervalSinceReferenceDate: 20.250)

    XCTAssertEqual(
      LiveClockSchedule.delayUntilNextMinute(after: instant),
      .milliseconds(39_750)
    )
    XCTAssertEqual(
      LiveClockSchedule.delayUntilNextMinute(
        after: Date(timeIntervalSinceReferenceDate: 60)
      ),
      .seconds(60)
    )
    XCTAssertEqual(
      LiveClockSchedule.delayUntilNextMinute(
        after: Date(timeIntervalSinceReferenceDate: -20.250)
      ),
      .milliseconds(20_250)
    )
  }

  @MainActor
  func testOffsetModePreferencePersistsThroughApplicationState() {
    let store = MemoryWorldDataStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(
      persistence: persistence,
      startsLiveClock: false
    )

    XCTAssertEqual(state.activeWorld.viewPreferences.offsetMode, .relativeToHome)
    XCTAssertTrue(state.setOffsetMode(.utc))
    XCTAssertEqual(state.activeWorld.viewPreferences.offsetMode, .utc)

    let restored = ApplicationState(
      persistence: persistence,
      startsLiveClock: false
    )
    XCTAssertEqual(restored.activeWorld.viewPreferences.offsetMode, .utc)
  }

  @MainActor
  func testClockAndMeasurementPreferencesPersistThroughApplicationState() {
    let store = MemoryWorldDataStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(
      persistence: persistence,
      startsLiveClock: false
    )

    XCTAssertTrue(state.setClockFormat(.twentyFourHour))
    XCTAssertTrue(state.setMeasurementUnits(.imperial))
    XCTAssertEqual(state.activeWorld.viewPreferences.clockFormat, .twentyFourHour)
    XCTAssertEqual(state.activeWorld.viewPreferences.units, .imperial)

    let restored = ApplicationState(
      persistence: persistence,
      startsLiveClock: false
    )
    XCTAssertEqual(restored.activeWorld.viewPreferences.clockFormat, .twentyFourHour)
    XCTAssertEqual(restored.activeWorld.viewPreferences.units, .imperial)
  }

  func testPersonalLabelRemainsPrimaryWhileCityStaysAvailable() {
    var london = PersistedApplicationData.seed.worlds[0].entries[2]
    london.personLabel = "Mum"

    XCTAssertEqual(london.displayName, "Mum")
    XCTAssertEqual(london.city, "London")
  }
}

private final class MemoryWorldDataStore: WorldDataStore {
  var data: Data?

  init(data: Data? = nil) {
    self.data = data
  }

  func loadData() throws -> Data? {
    data
  }

  func saveData(_ data: Data) throws {
    self.data = data
  }
}
