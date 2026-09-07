import AppKit
import XCTest

@testable import WorldClock

final class WorldsSharingTests: XCTestCase {
  func testMondoProductIdentityKeepsStableTechnicalBoundaries() {
    XCTAssertEqual(ProductIdentity.appName, "Mondo")
    XCTAssertEqual(ProductIdentity.fullName, "Mondo Clock")
    XCTAssertEqual(ProductIdentity.appStoreSubtitle, "Time zones, daylight & weather")
    XCTAssertEqual(ProductIdentity.publicShareOrigin.absoluteString, "https://mondoclock.com")
    XCTAssertEqual(ProductIdentity.shareScheme, "mondoclock")
    XCTAssertEqual(MeridianWorldDocument.formatIdentifier, "com.lancejones.meridian.world")
    XCTAssertEqual(
      WorldShareLinkError.connection.errorDescription,
      "Mondo couldn’t reach the sharing service. Check your connection and try again."
    )
    XCTAssertEqual(
      SharedWorldImportError.invalidLink.errorDescription,
      "Paste the complete Mondo link you were sent."
    )
    XCTAssertEqual(
      SharedWorldImportError.invalidWorld.errorDescription,
      "This link doesn’t contain a valid Mondo World."
    )
  }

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
    XCTAssertEqual(
      state.addPlace(honoluluResult, personalLabel: "Lance", id: honoluluID), honoluluID)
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
    XCTAssertLessThan(data.count, WorldDocumentLimits.maximumSnapshotBytes)
  }

  func testShareLinkValidationRequiresOpaqueCodeAndExactHTTPSOrigin() {
    let origin = URL(string: "https://share.example")!
    let code = "Abcdefghijklmnopqrstuvwxyz_12345"
    XCTAssertEqual(code.count, WorldShareLink.codeLength)
    XCTAssertTrue(WorldShareLinkService.validCode(code))
    XCTAssertTrue(
      WorldShareLinkService.validShareURL(
        URL(string: "https://share.example/s/\(code)")!,
        code: code,
        origin: origin
      )
    )
    XCTAssertFalse(WorldShareLinkService.validCode(String(repeating: "A", count: 31)))
    XCTAssertFalse(WorldShareLinkService.validCode(String(repeating: ".", count: 32)))
    XCTAssertFalse(
      WorldShareLinkService.validShareURL(
        URL(string: "https://other.example/s/\(code)")!,
        code: code,
        origin: origin
      )
    )
    XCTAssertFalse(
      WorldShareLinkService.validShareURL(
        URL(string: "https://share.example/s/\(code)?extra=true")!,
        code: code,
        origin: origin
      )
    )
  }

  func testShareLinkServicePostsExactWorldDocumentAndAcceptsBoundedResponse() async throws {
    let origin = URL(string: "https://share.example")!
    let code = "Abcdefghijklmnopqrstuvwxyz_12345"
    let responseBody = Data(
      """
      {"version":1,"code":"\(code)","url":"https://share.example/s/\(code)","expiresAt":"2099-01-01T00:00:00.000Z"}
      """.utf8
    )
    let capture = ShareRequestCapture()
    let service = WorldShareLinkService(origin: origin) { request in
      await capture.record(request)
      return (
        responseBody,
        HTTPURLResponse(
          url: request.url!,
          statusCode: 201,
          httpVersion: "HTTP/1.1",
          headerFields: ["Content-Type": "application/json; charset=utf-8"]
        )!
      )
    }
    let world = PersistedApplicationData.seed.worlds[0]

    let link = try await service.createLink(for: world)
    let recordedRequest = await capture.request
    let request = try XCTUnwrap(recordedRequest)

    XCTAssertEqual(request.url, URL(string: "https://share.example/api/snapshots"))
    XCTAssertEqual(request.httpMethod, "POST")
    XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
    XCTAssertEqual(request.httpBody, try WorldDocumentCodec.encode(world: world))
    XCTAssertEqual(link.code, code)
    XCTAssertEqual(link.url, URL(string: "https://share.example/s/\(code)"))
  }

  func testShareLinkServiceMapsRateLimitAndRejectsMismatchedLink() async throws {
    let origin = URL(string: "https://share.example")!
    let world = PersistedApplicationData.seed.worlds[0]
    let limited = WorldShareLinkService(origin: origin) { request in
      (
        Data(),
        HTTPURLResponse(url: request.url!, statusCode: 429, httpVersion: nil, headerFields: nil)!
      )
    }
    await XCTAssertThrowsWorldShareLinkError(.serviceBusy) {
      _ = try await limited.createLink(for: world)
    }

    let code = String(repeating: "A", count: WorldShareLink.codeLength)
    let invalid = WorldShareLinkService(origin: origin) { request in
      let data = Data(
        """
        {"version":1,"code":"\(code)","url":"https://attacker.example/s/\(code)","expiresAt":"2099-01-01T00:00:00Z"}
        """.utf8
      )
      return (
        data,
        HTTPURLResponse(
          url: request.url!,
          statusCode: 201,
          httpVersion: nil,
          headerFields: ["Content-Type": "application/json"]
        )!
      )
    }
    await XCTAssertThrowsWorldShareLinkError(.invalidResponse) {
      _ = try await invalid.createLink(for: world)
    }
  }

  func testSharedWorldImportLinkAcceptsExactWebAndAppURLs() throws {
    let code = "Abcdefghijklmnopqrstuvwxyz_12345"
    let webURL = try XCTUnwrap(
      URL(string: "https://mondoclock.com/s/\(code)")
    )
    let appURL = try XCTUnwrap(URL(string: "mondoclock://share/\(code)"))

    XCTAssertEqual(SharedWorldImportLink(url: webURL)?.code, code)
    XCTAssertEqual(SharedWorldImportLink(url: appURL)?.code, code)
    XCTAssertEqual(SharedWorldImportLink(text: "  \(webURL.absoluteString)\n")?.appURL, appURL)
    XCTAssertEqual(SharedWorldImportLink(url: appURL)?.pageURL, webURL)

    XCTAssertNil(SharedWorldImportLink(text: "https://example.com/s/\(code)"))
    XCTAssertNil(SharedWorldImportLink(text: "mondoclock://share/short"))
    XCTAssertNil(SharedWorldImportLink(text: "\(webURL.absoluteString)?unexpected=true"))
    XCTAssertNil(SharedWorldImportLink(text: "mondoclock://other/\(code)"))
  }

  func testSharedWorldImportServiceFetchesAndValidatesExactSnapshot() async throws {
    let origin = URL(string: "https://share.example")!
    let code = "Abcdefghijklmnopqrstuvwxyz_12345"
    let world = PersistedApplicationData.seed.worlds[0]
    let bytes = try WorldDocumentCodec.encode(world: world)
    let capture = ShareRequestCapture()
    let service = SharedWorldImportService(origin: origin) { request in
      await capture.record(request)
      return (
        bytes,
        HTTPURLResponse(
          url: request.url!,
          statusCode: 200,
          httpVersion: "HTTP/1.1",
          headerFields: ["Content-Type": "application/json; charset=utf-8"]
        )!
      )
    }

    let document = try await service.load(text: "mondoclock://share/\(code)")
    let capturedRequest = await capture.request
    let request = try XCTUnwrap(capturedRequest)

    XCTAssertEqual(document.world, world)
    XCTAssertEqual(request.url, URL(string: "https://share.example/api/snapshots/\(code)"))
    XCTAssertEqual(request.httpMethod, "GET")
    XCTAssertEqual(request.value(forHTTPHeaderField: "Accept"), "application/json")
    XCTAssertNil(request.httpBody)
  }

  func testSharedWorldImportServiceRejectsBadLinksAndMapsServiceFailures() async throws {
    let origin = URL(string: "https://share.example")!
    let code = "Abcdefghijklmnopqrstuvwxyz_12345"
    let neverCalled = SharedWorldImportService(origin: origin) { _ in
      XCTFail("An invalid link must not make a request")
      throw URLError(.badURL)
    }
    await XCTAssertThrowsSharedWorldImportError(.invalidLink) {
      _ = try await neverCalled.load(text: "not a Mondo link")
    }

    let expired = SharedWorldImportService(origin: origin) { request in
      (
        Data(#"{"error":"expired"}"#.utf8),
        HTTPURLResponse(
          url: request.url!,
          statusCode: 410,
          httpVersion: nil,
          headerFields: ["Content-Type": "application/json"]
        )!
      )
    }
    await XCTAssertThrowsSharedWorldImportError(.expired) {
      _ = try await expired.load(text: "mondoclock://share/\(code)")
    }

    let invalid = SharedWorldImportService(origin: origin) { request in
      (
        Data("not a World".utf8),
        HTTPURLResponse(
          url: request.url!,
          statusCode: 200,
          httpVersion: nil,
          headerFields: ["Content-Type": "application/json"]
        )!
      )
    }
    await XCTAssertThrowsSharedWorldImportError(.invalidWorld) {
      _ = try await invalid.load(text: "mondoclock://share/\(code)")
    }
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

  @MainActor
  func testCleanInstallImportUsesSelectedRecipientForPrivateAndImportedHomes() throws {
    let state = ApplicationState(
      persistence: WorldPersistence(store: SharingWorldStore()),
      startsLiveClock: false
    )
    var source = PersistedApplicationData.seed.worlds[0]
    source.id = UUID(uuidString: "D2000000-0000-4000-8000-000000000001")!
    source.name = "Family"
    source.entries[2].personLabel = "Mum"
    source.viewPreferences.offsetMode = .utc

    let importedID = try XCTUnwrap(
      state.importWorld(source, recipient: .existingEntry(PersistedApplicationData.londonID))
    )
    let personal = try XCTUnwrap(
      state.worlds.first { $0.id == PersistedApplicationData.personalWorldID }
    )
    let imported = try XCTUnwrap(state.worlds.first { $0.id == importedID })

    XCTAssertFalse(state.requiresHomeConfirmation)
    XCTAssertEqual(state.worlds.count, 2)
    XCTAssertEqual(personal.orderedEntries.count, 1)
    XCTAssertEqual(personal.homeEntry?.city, "London")
    XCTAssertEqual(personal.homeEntry?.personLabel, "Mum")
    XCTAssertEqual(imported.orderedEntries.first?.city, "London")
    XCTAssertEqual(imported.homeEntry?.city, "London")
    XCTAssertEqual(imported.viewPreferences.offsetMode, .relativeToHome)
    XCTAssertEqual(state.activeWorldID, importedID)
    XCTAssertEqual(state.focusedPlace?.source, imported.homeEntry.map { .saved($0.id) })
  }

  @MainActor
  func testExistingUserImportPersonalizesCopyWithoutChangingPrivateWorld() throws {
    let store = SharingWorldStore()
    let persistence = WorldPersistence(store: store)
    XCTAssertTrue(persistence.save(.seed))
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    let originalPersonal = state.worlds[0]
    var source = PersistedApplicationData.seed.worlds[0]
    source.id = UUID(uuidString: "D2000000-0000-4000-8000-000000000002")!
    source.name = "Toyo"

    let importedID = try XCTUnwrap(
      state.importWorld(source, recipient: .existingEntry(PersistedApplicationData.tokyoID))
    )
    let imported = try XCTUnwrap(state.worlds.first { $0.id == importedID })

    XCTAssertFalse(state.requiresHomeConfirmation)
    XCTAssertEqual(state.worlds.count, 2)
    XCTAssertEqual(state.worlds[0], originalPersonal)
    XCTAssertEqual(imported.homeEntry?.city, "Tokyo")
    XCTAssertEqual(imported.orderedEntries.first?.city, "Tokyo")
    XCTAssertEqual(imported.viewPreferences.offsetMode, .relativeToHome)
  }

  @MainActor
  func testUnlistedRecipientIsAddedAsHomeAndPromotedAheadOfSharedEntries() throws {
    let store = SharingWorldStore()
    let persistence = WorldPersistence(store: store)
    XCTAssertTrue(persistence.save(.seed))
    let state = ApplicationState(persistence: persistence, startsLiveClock: false)
    var source = PersistedApplicationData.seed.worlds[0]
    source.id = UUID(uuidString: "D2000000-0000-4000-8000-000000000003")!
    source.name = "Friends"
    let paloAlto = PlaceSearchResult(
      id: "palo-alto",
      name: "Palo Alto",
      city: "Palo Alto",
      context: "California, United States",
      timeZoneIdentifier: "America/Los_Angeles",
      coordinates: WorldCoordinates(latitude: 37.4419, longitude: -122.1430)
    )

    let importedID = try XCTUnwrap(
      state.importWorld(source, recipient: .additionalPlace(paloAlto))
    )
    let imported = try XCTUnwrap(state.worlds.first { $0.id == importedID })

    XCTAssertEqual(imported.entries.count, source.entries.count + 1)
    XCTAssertEqual(imported.orderedEntries.first?.city, "Palo Alto")
    XCTAssertEqual(imported.homeEntry?.city, "Palo Alto")
    XCTAssertEqual(imported.orderedEntries.dropFirst().map(\.city), source.orderedEntries.map(\.city))
    XCTAssertEqual(imported.viewPreferences.offsetMode, .relativeToHome)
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
    let oversized = Data(repeating: 0, count: WorldDocumentLimits.maximumSnapshotBytes + 1)
    XCTAssertThrowsError(try WorldDocumentCodec.decode(oversized)) {
      XCTAssertEqual(
        $0 as? WorldDocumentError,
        .oversized(maximumBytes: WorldDocumentLimits.maximumSnapshotBytes)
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
    world.entries[0].placeLabel = String(
      repeating: "L", count: WorldDocumentLimits.maximumLabelLength + 1)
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

  private func XCTAssertThrowsWorldShareLinkError(
    _ expected: WorldShareLinkError,
    operation: () async throws -> Void,
    file: StaticString = #filePath,
    line: UInt = #line
  ) async {
    do {
      try await operation()
      XCTFail("Expected WorldShareLinkError", file: file, line: line)
    } catch {
      XCTAssertEqual(error as? WorldShareLinkError, expected, file: file, line: line)
    }
  }

  private func XCTAssertThrowsSharedWorldImportError(
    _ expected: SharedWorldImportError,
    operation: () async throws -> Void,
    file: StaticString = #filePath,
    line: UInt = #line
  ) async {
    do {
      try await operation()
      XCTFail("Expected SharedWorldImportError", file: file, line: line)
    } catch {
      XCTAssertEqual(error as? SharedWorldImportError, expected, file: file, line: line)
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

private actor ShareRequestCapture {
  var request: URLRequest?

  func record(_ request: URLRequest) {
    self.request = request
  }
}

private final class SharingWorldStore: WorldDataStore {
  var data: Data?

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}
