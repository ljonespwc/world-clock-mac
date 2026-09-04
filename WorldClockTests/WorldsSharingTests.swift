import AppKit
import XCTest

@testable import WorldClock

final class WorldsSharingTests: XCTestCase {
  @MainActor
  func testCreateRenameSwitchDeleteAndProtectPersonalWorld() throws {
    let state = makeState()
    let familyID = UUID(uuidString: "C1000000-0000-4000-8000-000000000001")!
    let familyHomeID = UUID(uuidString: "C1000000-0000-4000-8000-000000000101")!

    XCTAssertEqual(
      state.createWorld(named: " Family ", id: familyID, homeEntryID: familyHomeID),
      familyID
    )
    XCTAssertEqual(state.activeWorldID, familyID)
    XCTAssertEqual(state.activeWorld.name, "Family")
    XCTAssertEqual(state.activeWorld.entries.count, 1)
    XCTAssertEqual(state.activeWorld.homeEntryID, familyHomeID)
    XCTAssertEqual(state.activeWorld.homeEntry?.city, "Vancouver")
    XCTAssertEqual(
      state.worlds.map(\.id),
      [PersistedApplicationData.personalWorldID, familyID]
    )

    XCTAssertTrue(state.renameWorld(id: familyID, name: "Toyo"))
    XCTAssertTrue(state.switchWorld(to: PersistedApplicationData.personalWorldID))
    XCTAssertEqual(state.activeWorld.name, "My World")

    XCTAssertFalse(state.deleteWorld(id: PersistedApplicationData.personalWorldID))
    state.focusSearchResult(honoluluResult)
    let focusBeforeDeletingInactiveWorld = state.focusedPlace
    XCTAssertTrue(state.deleteWorld(id: familyID))
    XCTAssertEqual(state.worlds.map(\.id), [PersistedApplicationData.personalWorldID])
    XCTAssertEqual(state.focusedPlace, focusBeforeDeletingInactiveWorld)
    XCTAssertFalse(state.deleteWorld(id: PersistedApplicationData.personalWorldID))
  }

  @MainActor
  func testLegacyWorldOrderRestoresPersonalFirstAndPreservesOtherOrder() throws {
    let store = SharingWorldStore()
    var family = PersistedApplicationData.seed.worlds[0]
    family.id = UUID(uuidString: "C1100000-0000-4000-8000-000000000001")!
    family.name = "Family"
    var work = PersistedApplicationData.seed.worlds[0]
    work.id = UUID(uuidString: "C1100000-0000-4000-8000-000000000002")!
    work.name = "Work"
    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: [family, work, PersistedApplicationData.seed.worlds[0]],
      activeWorldID: work.id
    )
    store.data = try JSONEncoder().encode(snapshot)

    let state = ApplicationState(
      persistence: WorldPersistence(store: store),
      startsLiveClock: false
    )
    XCTAssertEqual(
      state.worlds.map(\.id),
      [PersistedApplicationData.personalWorldID, family.id, work.id]
    )
    XCTAssertEqual(state.activeWorldID, work.id)

    let restoredAgain = ApplicationState(
      persistence: WorldPersistence(store: store),
      startsLiveClock: false
    )
    XCTAssertEqual(restoredAgain.worlds.map(\.id), state.worlds.map(\.id))
  }

  @MainActor
  func testEachWorldPreservesEntriesOrderHomeAndPreferredViewAcrossSwitchAndRelaunch() throws {
    let store = SharingWorldStore()
    let persistence = WorldPersistence(store: store)
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let workID = UUID(uuidString: "C2000000-0000-4000-8000-000000000001")!
    let homeID = UUID(uuidString: "C2000000-0000-4000-8000-000000000101")!
    XCTAssertEqual(state.createWorld(named: "Toyo", id: workID, homeEntryID: homeID), workID)
    let honoluluID = UUID(uuidString: "C2000000-0000-4000-8000-000000000102")!
    XCTAssertEqual(state.addPlace(honoluluResult, personalLabel: "Lance", id: honoluluID), honoluluID)
    XCTAssertTrue(state.reorderPlaces(ids: [honoluluID, homeID]))
    XCTAssertTrue(state.setWorldView(.globe))

    XCTAssertTrue(state.switchWorld(to: PersistedApplicationData.personalWorldID))
    XCTAssertEqual(state.activeWorld.orderedEntries.first?.city, "Vancouver")
    XCTAssertTrue(state.switchWorld(to: workID))
    XCTAssertEqual(state.activeWorld.orderedEntries.map(\.id), [honoluluID, homeID])
    XCTAssertEqual(state.activeWorld.homeEntryID, homeID)
    XCTAssertEqual(state.activeWorld.viewPreferences.lastUsedView, .globe)

    let restored = ApplicationState(persistence: persistence, startsLiveClock: false)
    XCTAssertEqual(restored.activeWorldID, workID)
    XCTAssertEqual(restored.activeWorld.orderedEntries.map(\.id), [honoluluID, homeID])
    XCTAssertEqual(restored.activeWorld.homeEntryID, homeID)
    XCTAssertEqual(restored.activeWorld.viewPreferences.lastUsedView, .globe)
  }

  @MainActor
  func testSwitchingWorldsKeepsCanonicalSelectedInstant() throws {
    let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-02T17:30:00Z"))
    let state = makeState(selectedDate: instant)
    let familyID = UUID(uuidString: "C3000000-0000-4000-8000-000000000001")!
    XCTAssertNotNil(state.createWorld(named: "Family", id: familyID))
    state.explore(instant.addingTimeInterval(7_200))
    let explored = state.selectedDate

    XCTAssertTrue(state.switchWorld(to: PersistedApplicationData.personalWorldID))
    XCTAssertEqual(state.selectedDate, explored)
    XCTAssertEqual(state.selectedInstantMode, .exploring)
  }

  func testWorldDocumentRoundTripPreservesDefinitionExactly() throws {
    var world = PersistedApplicationData.seed.worlds[0]
    world.name = "Toyo"
    world.entries[2].personLabel = "Mum"
    world.viewPreferences = WorldViewPreferences(
      clockFormat: .twentyFourHour,
      units: .metric,
      offsetMode: .utc,
      lastUsedView: .globe
    )

    let data = try WorldDocumentCodec.encode(world: world)
    let restored = try WorldDocumentCodec.decode(data)

    XCTAssertEqual(restored.format, MeridianWorldDocument.formatIdentifier)
    XCTAssertEqual(restored.version, 1)
    XCTAssertEqual(restored.world, world)
    XCTAssertLessThan(data.count, WorldDocumentLimits.maximumFileBytes)
  }

  @MainActor
  func testEveryImportCreatesIndependentIDsAndCollisionSafeNames() throws {
    let state = makeState()
    var source = PersistedApplicationData.seed.worlds[0]
    source.id = UUID(uuidString: "D1000000-0000-4000-8000-000000000001")!
    source.name = "My World"
    let generated = [
      UUID(uuidString: "D1000000-0000-4000-8000-000000000010")!,
      UUID(uuidString: "D1000000-0000-4000-8000-000000000011")!,
      UUID(uuidString: "D1000000-0000-4000-8000-000000000012")!,
      UUID(uuidString: "D1000000-0000-4000-8000-000000000013")!,
      UUID(uuidString: "D1000000-0000-4000-8000-000000000014")!,
      UUID(uuidString: "D1000000-0000-4000-8000-000000000015")!,
    ]
    var iterator = generated.makeIterator()
    let importedID = state.importWorld(source, makeID: { iterator.next()! })
    let imported = try XCTUnwrap(state.worlds.first { $0.id == importedID })

    XCTAssertEqual(imported.name, "My World (2)")
    XCTAssertNotEqual(imported.id, source.id)
    XCTAssertTrue(Set(imported.entries.map(\.id)).isDisjoint(with: source.entries.map(\.id)))
    XCTAssertEqual(imported.entries.map(\.city), source.orderedEntries.map(\.city))
    XCTAssertEqual(imported.homeEntry?.city, source.homeEntry?.city)
    XCTAssertEqual(imported.viewPreferences, source.viewPreferences)
  }

  func testRejectsUnsupportedMalformedAndOversizedDocuments() throws {
    var document = MeridianWorldDocument(world: PersistedApplicationData.seed.worlds[0])
    document.version = 2
    let unsupported = try JSONEncoder().encode(document)
    XCTAssertThrowsError(try WorldDocumentCodec.decode(unsupported)) {
      XCTAssertEqual($0 as? WorldDocumentError, .unsupportedVersion(2))
    }
    XCTAssertThrowsError(try WorldDocumentCodec.decode(Data("not json".utf8))) {
      XCTAssertEqual($0 as? WorldDocumentError, .malformed)
    }
    let oversized = Data(repeating: 0, count: WorldDocumentLimits.maximumFileBytes + 1)
    XCTAssertThrowsError(try WorldDocumentCodec.decode(oversized)) {
      XCTAssertEqual(
        $0 as? WorldDocumentError,
        .oversized(maximumBytes: WorldDocumentLimits.maximumFileBytes)
      )
    }
  }

  func testRejectsInvalidNamesTimezonesCoordinatesIdentifiersOrdersEntriesAndHome() throws {
    var world = PersistedApplicationData.seed.worlds[0]
    world.name = String(repeating: "W", count: WorldDocumentLimits.maximumWorldNameLength + 1)
    XCTAssertValidationError(world, .invalidWorldName)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries = []
    XCTAssertValidationError(world, .invalidEntryCount)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[1].id = world.entries[0].id
    XCTAssertValidationError(world, .invalidIdentifier)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[0].city = " "
    XCTAssertValidationError(world, .invalidEntryName)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[0].placeLabel = String(repeating: "L", count: WorldDocumentLimits.maximumLabelLength + 1)
    XCTAssertValidationError(world, .invalidEntryName)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[0].personLabel = "   "
    XCTAssertValidationError(world, .invalidEntryName)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[0].timeZoneIdentifier = "Mars/Olympus_Mons"
    XCTAssertValidationError(world, .invalidTimeZone("Mars/Olympus_Mons"))

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[0].coordinates.latitude = 91
    XCTAssertValidationError(world, .invalidCoordinates)

    world = PersistedApplicationData.seed.worlds[0]
    world.entries[1].order = world.entries[0].order
    XCTAssertValidationError(world, .invalidOrder)

    world = PersistedApplicationData.seed.worlds[0]
    world.homeEntryID = UUID()
    XCTAssertValidationError(world, .invalidHomeReference)
  }

  func testImportPreviewContainsEveryExactVisibleFieldInOrder() {
    var world = PersistedApplicationData.seed.worlds[0]
    world.name = "Family"
    world.entries[2].personLabel = "Mum"
    world.entries[2].placeLabel = "London office"
    world.viewPreferences.lastUsedView = .ambient

    let preview = WorldImportPreview(world: world)

    XCTAssertEqual(preview.worldName, "Family")
    XCTAssertEqual(preview.entries.count, 5)
    XCTAssertEqual(preview.entries[0].city, "Vancouver")
    XCTAssertTrue(preview.entries[0].isHome)
    XCTAssertEqual(preview.entries[2].displayName, "Mum")
    XCTAssertEqual(preview.entries[2].personLabel, "Mum")
    XCTAssertEqual(preview.entries[2].placeLabel, "London office")
    XCTAssertEqual(preview.entries[2].city, "London")
    XCTAssertEqual(preview.entries[2].timeZoneIdentifier, "Europe/London")
    XCTAssertEqual(preview.entries[2].coordinates, world.entries[2].coordinates)
    XCTAssertEqual(preview.preferredView, .ambient)
  }

  func testWorldCardContentIsDeterministicAtFrozenInstant() throws {
    let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-02T17:30:00Z"))
    var world = PersistedApplicationData.seed.worlds[0]
    world.name = "Toyo"
    world.entries[2].personLabel = "Mum"
    world.viewPreferences.clockFormat = .twentyFourHour

    let first = WorldCardContent(world: world, selectedDate: instant)
    let second = WorldCardContent(world: world, selectedDate: instant)

    XCTAssertEqual(first, second)
    XCTAssertEqual(first.worldName, "Toyo")
    XCTAssertEqual(first.instant, "Wednesday, September 2")
    XCTAssertEqual(first.entries[0].time, "10:30")
    XCTAssertEqual(first.entries[2].displayName, "Mum")
    XCTAssertEqual(first.entries[3].relativeDay, "Tomorrow")
  }

  func testWorldCardAccessibilitySummaryNamesMeaningfulPreviewContent() throws {
    var world = PersistedApplicationData.seed.worlds[0]
    world.entries[2].personLabel = "Mum"
    let instant = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-02T07:30:00Z"))

    let summary = WorldCardContent(world: world, selectedDate: instant).accessibilitySummary

    XCTAssertTrue(summary.contains("World Card for My World"))
    XCTAssertTrue(summary.contains("Vancouver, home"))
    XCTAssertTrue(summary.contains("Mum, London"))
    XCTAssertTrue(summary.contains("Today") || summary.contains("Tomorrow") || summary.contains("Yesterday"))
    XCTAssertTrue(summary.contains("Daylight") || summary.contains("Night") || summary.contains("Civil twilight"))
  }

  @MainActor
  func testWorldCardRendersAtNativePixelSize() throws {
    let content = WorldCardContent(
      world: PersistedApplicationData.seed.worlds[0],
      selectedDate: Date(timeIntervalSince1970: 1_788_370_200)
    )
    let png = try WorldCardRenderer.pngData(content: content)
    let representation = try XCTUnwrap(NSBitmapImageRep(data: png))

    XCTAssertEqual(representation.pixelsWide, 1_600)
    XCTAssertEqual(representation.pixelsHigh, 1_000)
  }

  @MainActor
  func testWorldCardMaximumDensityPreservesSupportedRowsAndHiddenCount() throws {
    var world = PersistedApplicationData.seed.worlds[0]
    world.name = "Maximum Density"
    for order in world.entries.count..<9 {
      world.entries.append(
        WorldEntry(
          id: UUID(uuidString: String(format: "E1000000-0000-4000-8000-%012d", order))!,
          city: "Place \(order + 1)",
          timeZoneIdentifier: "Etc/UTC",
          coordinates: WorldCoordinates(latitude: Double(order), longitude: Double(order)),
          order: order,
          personLabel: "Person \(order + 1)",
          placeLabel: nil
        )
      )
    }

    let content = WorldCardContent(
      world: world,
      selectedDate: Date(timeIntervalSince1970: 1_788_370_200)
    )
    let png = try WorldCardRenderer.pngData(content: content)
    let representation = try XCTUnwrap(NSBitmapImageRep(data: png))

    XCTAssertEqual(WorldCardContent.maximumVisibleEntries, 8)
    XCTAssertEqual(content.entries.count, 8)
    XCTAssertEqual(content.hiddenEntryCount, 1)
    XCTAssertEqual(
      content.entries.map(\.id),
      Array(world.orderedEntries.prefix(WorldCardContent.maximumVisibleEntries)).map(\.id)
    )
    XCTAssertEqual(representation.pixelsWide, 1_600)
    XCTAssertEqual(representation.pixelsHigh, 1_000)
  }

  func testDocumentOpenRoutingOnlyAcceptsMeridianWorldExtension() {
    XCTAssertEqual(
      WorldDocumentOpenRoute.route(for: URL(fileURLWithPath: "/tmp/Family.meridianworld")),
      .importPreview
    )
    XCTAssertEqual(
      WorldDocumentOpenRoute.route(for: URL(fileURLWithPath: "/tmp/Family.json")),
      .unsupportedFile
    )
  }

  private func XCTAssertValidationError(
    _ world: World,
    _ expected: WorldDocumentError,
    file: StaticString = #filePath,
    line: UInt = #line
  ) {
    XCTAssertThrowsError(try WorldDocumentCodec.validate(world: world), file: file, line: line) {
      XCTAssertEqual($0 as? WorldDocumentError, expected, file: file, line: line)
    }
  }

  @MainActor
  private func makeState(selectedDate: Date = Date(timeIntervalSince1970: 0)) -> ApplicationState {
    ApplicationState(
      persistence: WorldPersistence(store: SharingWorldStore()),
      selectedDate: selectedDate,
      startsLiveClock: false
    )
  }

  private var honoluluResult: PlaceSearchResult {
    PlaceSearchResult(
      id: "honolulu",
      name: "Honolulu",
      city: "Honolulu",
      context: "Hawaii",
      timeZoneIdentifier: "Pacific/Honolulu",
      coordinates: WorldCoordinates(latitude: 21.3069, longitude: -157.8583)
    )
  }
}

private final class SharingWorldStore: WorldDataStore {
  var data: Data?

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}
