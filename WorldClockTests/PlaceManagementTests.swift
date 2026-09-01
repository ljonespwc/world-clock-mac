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
