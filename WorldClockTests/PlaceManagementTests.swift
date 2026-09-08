import XCTest
@testable import WorldClock

final class PlaceManagementTests: XCTestCase {
  @MainActor
  func testAddRenameReorderRemoveUndoAndPersistence() {
    let store = PlaceMemoryStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let honoluluID = UUID(uuidString: "B1000000-0000-4000-8000-000000000001")!
    let honolulu = searchResult(
      id: "honolulu",
      name: "Honolulu",
      city: "Honolulu",
      timeZone: "Pacific/Honolulu",
      latitude: 21.3069,
      longitude: -157.8583
    )

    XCTAssertEqual(state.addPlace(honolulu, id: honoluluID), honoluluID)
    XCTAssertTrue(state.renamePlace(id: honoluluID, label: "Hawaii trip"))
    var ids = state.activeWorld.orderedEntries.map(\.id)
    ids.removeAll { $0 == honoluluID }
    ids.insert(honoluluID, at: 1)
    XCTAssertTrue(state.reorderPlaces(ids: ids))
    XCTAssertEqual(state.activeWorld.orderedEntries[1].displayName, "Hawaii trip")
    let expectedEntries = state.activeWorld.orderedEntries
    let expectedHomeID = state.activeWorld.homeEntryID

    XCTAssertTrue(state.removePlace(id: honoluluID))
    XCTAssertFalse(state.activeWorld.entries.contains { $0.id == honoluluID })
    XCTAssertEqual(state.removableUndo?.entry, expectedEntries[1])
    XCTAssertTrue(state.undoRemove())
    XCTAssertEqual(state.activeWorld.orderedEntries, expectedEntries)
    XCTAssertEqual(state.activeWorld.homeEntryID, expectedHomeID)
    XCTAssertNil(state.removableUndo)

    let restored = ApplicationState(persistence: persistence, startsLiveClock: false)
    XCTAssertEqual(restored.activeWorld.orderedEntries, expectedEntries)
    XCTAssertEqual(restored.activeWorld.homeEntryID, expectedHomeID)
  }

  @MainActor
  func testAddPlaceCanPersistAnOptionalWorldNameImmediately() throws {
    let store = PlaceMemoryStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let montrealID = UUID(uuidString: "B1000000-0000-4000-8000-000000000002")!
    let montreal = searchResult(
      id: "montreal",
      name: "Montreal",
      city: "Montreal",
      timeZone: "America/Toronto",
      latitude: 45.5017,
      longitude: -73.5673
    )

    XCTAssertEqual(
      state.addPlace(montreal, personalLabel: "  Noah  ", id: montrealID),
      montrealID
    )
    let saved = try XCTUnwrap(state.activeWorld.entries.first { $0.id == montrealID })
    XCTAssertEqual(saved.displayName, "Noah")
    XCTAssertEqual(saved.city, "Montreal")

    let restored = ApplicationState(persistence: persistence, startsLiveClock: false)
    let restoredEntry = try XCTUnwrap(restored.activeWorld.entries.first { $0.id == montrealID })
    XCTAssertEqual(restoredEntry.displayName, "Noah")
    XCTAssertEqual(restoredEntry.city, "Montreal")
  }

  @MainActor
  func testAddPlaceWithBlankWorldNameFallsBackToTheCity() throws {
    let state = ApplicationState(
      persistence: WorldPersistence(store: PlaceMemoryStore()),
      startsLiveClock: false
    )
    let montrealID = UUID(uuidString: "B1000000-0000-4000-8000-000000000003")!
    let montreal = searchResult(
      id: "montreal-blank-label",
      name: "Montreal",
      city: "Montreal",
      timeZone: "America/Toronto",
      latitude: 45.5017,
      longitude: -73.5673
    )

    XCTAssertEqual(state.addPlace(montreal, personalLabel: "   ", id: montrealID), montrealID)
    let saved = try XCTUnwrap(state.activeWorld.entries.first { $0.id == montrealID })
    XCTAssertEqual(saved.displayName, "Montreal")
    XCTAssertNil(saved.personLabel)
    XCTAssertNil(saved.placeLabel)
  }

  @MainActor
  func testPlaceMutationsCannotCreateAWorldThatSharingWouldReject() throws {
    let state = ApplicationState(
      persistence: WorldPersistence(store: PlaceMemoryStore()),
      startsLiveClock: false
    )
    let result = searchResult(
      id: "bounded-place",
      name: "Montreal",
      city: "Montreal",
      timeZone: "America/Toronto",
      latitude: 45.5017,
      longitude: -73.5673
    )
    let oversizedLabel = String(
      repeating: "L",
      count: WorldDocumentLimits.maximumLabelLength + 1
    )

    XCTAssertNil(state.addPlace(result, personalLabel: oversizedLabel))
    XCTAssertFalse(
      state.renamePlace(id: PersistedApplicationData.vancouverID, label: oversizedLabel)
    )

    var fullWorld = state.activeWorld
    let template = try XCTUnwrap(fullWorld.homeEntry)
    fullWorld.entries = (0..<WorldDocumentLimits.maximumEntryCount).map { order in
      var entry = template
      entry.id = UUID()
      entry.order = order
      return entry
    }
    fullWorld.homeEntryID = fullWorld.entries[0].id
    XCTAssertTrue(state.replaceWorlds([fullWorld], activeWorldID: fullWorld.id))
    XCTAssertNoThrow(try WorldDocumentCodec.validate(world: state.activeWorld))

    XCTAssertNil(state.addPlace(result))
    XCTAssertEqual(state.activeWorld.entries.count, WorldDocumentLimits.maximumEntryCount)
  }

  @MainActor
  func testRemovingHomeSelectsValidReplacementAndUndoRestoresHome() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: PlaceMemoryStore()),
      startsLiveClock: false
    )
    let originalHomeID = state.activeWorld.homeEntryID
    let expectedEntries = state.activeWorld.orderedEntries

    XCTAssertTrue(state.removePlace(id: originalHomeID))
    XCTAssertTrue(state.activeWorld.isValid)
    XCTAssertNotEqual(state.activeWorld.homeEntryID, originalHomeID)
    XCTAssertNotNil(state.activeWorld.homeEntry)

    XCTAssertTrue(state.undoRemove())
    XCTAssertTrue(state.activeWorld.isValid)
    XCTAssertEqual(state.activeWorld.homeEntryID, originalHomeID)
    XCTAssertEqual(state.activeWorld.orderedEntries, expectedEntries)
  }

  @MainActor
  func testChangingHomePersistsAndRemainsScopedToItsWorld() {
    let store = PlaceMemoryStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let personalWorldID = state.activeWorldID

    XCTAssertFalse(state.setHomePlace(id: UUID()))
    XCTAssertTrue(state.setHomePlace(id: PersistedApplicationData.tokyoID))
    XCTAssertTrue(state.setHomePlace(id: PersistedApplicationData.tokyoID))
    XCTAssertEqual(state.activeWorld.homeEntryID, PersistedApplicationData.tokyoID)
    XCTAssertEqual(state.focusedPlace?.source, .saved(PersistedApplicationData.tokyoID))

    let familyWorldID = UUID(uuidString: "B2000000-0000-4000-8000-000000000001")!
    let familyHomeID = UUID(uuidString: "B2000000-0000-4000-8000-000000000002")!
    XCTAssertEqual(
      state.createWorld(named: "Family", id: familyWorldID, homeEntryID: familyHomeID),
      familyWorldID
    )
    XCTAssertEqual(state.activeWorld.homeEntry?.city, "Tokyo")

    XCTAssertTrue(state.switchWorld(to: personalWorldID))
    XCTAssertTrue(state.setHomePlace(id: PersistedApplicationData.londonID))
    XCTAssertEqual(state.activeWorld.homeEntryID, PersistedApplicationData.londonID)

    XCTAssertTrue(state.switchWorld(to: familyWorldID))
    XCTAssertEqual(state.activeWorld.homeEntryID, familyHomeID)
    XCTAssertEqual(state.activeWorld.homeEntry?.city, "Tokyo")

    let restored = ApplicationState(persistence: persistence, startsLiveClock: false)
    XCTAssertEqual(restored.activeWorldID, familyWorldID)
    XCTAssertEqual(restored.activeWorld.homeEntryID, familyHomeID)
    XCTAssertEqual(restored.activeWorld.homeEntry?.city, "Tokyo")
  }

  @MainActor
  func testSavedAndUnsavedSelectionStayCanonicalInApplicationState() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: PlaceMemoryStore()),
      startsLiveClock: false
    )
    let search = searchResult(
      id: "unsaved-honolulu",
      name: "Honolulu",
      city: "Honolulu",
      timeZone: "Pacific/Honolulu",
      latitude: 21.3069,
      longitude: -157.8583
    )

    state.focusSearchResult(search)
    XCTAssertEqual(state.focusedPlace?.source, .search("unsaved-honolulu"))
    XCTAssertTrue(state.setWorldView(.globe))
    XCTAssertEqual(state.activeWorld.viewPreferences.lastUsedView, .globe)

    state.focusSavedPlace(id: PersistedApplicationData.tokyoID)
    XCTAssertEqual(state.focusedPlace?.source, .saved(PersistedApplicationData.tokyoID))
  }

  private func searchResult(
    id: String,
    name: String,
    city: String,
    timeZone: String,
    latitude: Double,
    longitude: Double
  ) -> PlaceSearchResult {
    PlaceSearchResult(
      id: id,
      name: name,
      city: city,
      context: "",
      timeZoneIdentifier: timeZone,
      coordinates: WorldCoordinates(latitude: latitude, longitude: longitude)
    )
  }
}

private final class PlaceMemoryStore: WorldDataStore {
  var data: Data?

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}
