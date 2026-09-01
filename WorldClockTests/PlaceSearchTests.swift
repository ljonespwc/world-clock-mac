import XCTest
@testable import WorldClock

final class PlaceSearchTests: XCTestCase {
  func testTimeZoneAbbreviationQueryExpansionIsDeterministic() {
    XCTAssertEqual(PlaceSearchQueryExpansion.expandedQuery(for: "JST"), "Tokyo Japan")
    XCTAssertEqual(PlaceSearchQueryExpansion.expandedQuery(for: "j.s.t."), "Tokyo Japan")
    XCTAssertEqual(PlaceSearchQueryExpansion.expandedQuery(for: "UTC"), "Reykjavik Iceland")
  }

  func testNormalizerAssignsTimeZoneCoordinatesAndUsefulContext() {
    let normalized = PlaceSearchNormalizer.normalize([
      RawPlaceSearchResult(
        name: "Vancouver International Airport",
        city: "Richmond",
        region: "British Columbia",
        country: "Canada",
        timeZoneIdentifier: "America/Vancouver",
        latitude: 49.1947,
        longitude: -123.1792
      )
    ])

    XCTAssertEqual(normalized.count, 1)
    XCTAssertEqual(normalized[0].name, "Vancouver International Airport")
    XCTAssertEqual(normalized[0].city, "Richmond")
    XCTAssertEqual(normalized[0].context, "British Columbia, Canada")
    XCTAssertEqual(normalized[0].timeZoneIdentifier, "America/Vancouver")
    XCTAssertEqual(normalized[0].coordinates.latitude, 49.1947, accuracy: 0.0001)
  }

  func testNormalizerRejectsInvalidAndDeduplicatesControlledResults() {
    let valid = RawPlaceSearchResult(
      name: "Tokyo",
      city: "Tokyo",
      region: "Tokyo",
      country: "Japan",
      timeZoneIdentifier: "Asia/Tokyo",
      latitude: 35.6762,
      longitude: 139.6503
    )
    let invalidTimeZone = RawPlaceSearchResult(
      name: "Nowhere",
      city: "Nowhere",
      region: nil,
      country: nil,
      timeZoneIdentifier: "Mars/Olympus",
      latitude: 0,
      longitude: 0
    )

    let normalized = PlaceSearchNormalizer.normalize([valid, valid, invalidTimeZone])

    XCTAssertEqual(normalized.count, 1)
    XCTAssertEqual(normalized[0].timeZoneIdentifier, "Asia/Tokyo")
  }

  @MainActor
  func testControlledProviderKeepsTestsIndependentOfNetwork() async throws {
    let expected = PlaceSearchResult(
      id: "controlled",
      name: "Honolulu",
      city: "Honolulu",
      context: "Hawaii, United States",
      timeZoneIdentifier: "Pacific/Honolulu",
      coordinates: WorldCoordinates(latitude: 21.3069, longitude: -157.8583)
    )
    let provider = ControlledPlaceSearchProvider(results: [expected])

    let results = try await provider.search(query: "HNL")

    XCTAssertEqual(provider.queries, ["HNL"])
    XCTAssertEqual(results, [expected])
  }
}

@MainActor
private final class ControlledPlaceSearchProvider: PlaceSearchProviding {
  let results: [PlaceSearchResult]
  private(set) var queries: [String] = []

  init(results: [PlaceSearchResult]) {
    self.results = results
  }

  func search(query: String) async throws -> [PlaceSearchResult] {
    queries.append(query)
    return results
  }
}
