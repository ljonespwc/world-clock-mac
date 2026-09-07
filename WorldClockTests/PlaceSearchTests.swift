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

  func testNormalizerCapsSearchResultsAtTen() {
    let rawResults = (0..<12).map { index in
      RawPlaceSearchResult(
        name: "Place \(index)",
        city: "Place \(index)",
        region: nil,
        country: "Canada",
        timeZoneIdentifier: "America/Vancouver",
        latitude: 40 + Double(index),
        longitude: -120
      )
    }

    XCTAssertEqual(PlaceSearchNormalizer.normalize(rawResults).count, 10)
  }

  func testSuggestionFilterKeepsPlacesAndAirportsButRejectsBusinessesAndStreets() {
    XCTAssertTrue(
      PlaceSearchSuggestionFilter.includes(title: "Palo Alto", subtitle: "CA, United States", query: "Palo")
    )
    XCTAssertTrue(
      PlaceSearchSuggestionFilter.includes(
        title: "Vancouver International Airport",
        subtitle: "3211 Grant McConachie Way, Richmond, BC",
        query: "YVR"
      )
    )
    XCTAssertFalse(
      PlaceSearchSuggestionFilter.includes(
        title: "Geometry Integrated Health",
        subtitle: "827 Broughton St, Victoria, BC",
        query: "GE"
      )
    )
    XCTAssertFalse(
      PlaceSearchSuggestionFilter.includes(title: "George St", subtitle: "Victoria, BC", query: "GE")
    )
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
    let suggestion = PlaceSearchSuggestion(
      id: "controlled",
      title: "Honolulu",
      subtitle: "Hawaii, United States"
    )
    let provider = ControlledPlaceSearchProvider(suggestions: [suggestion], result: expected)

    let suggestions = try await provider.search(query: "HNL")
    let resolved = try await provider.resolve(suggestion)

    XCTAssertEqual(provider.queries, ["HNL"])
    XCTAssertEqual(suggestions, [suggestion])
    XCTAssertEqual(resolved, expected)
  }

}

@MainActor
private final class ControlledPlaceSearchProvider: PlaceSearchProviding {
  let suggestions: [PlaceSearchSuggestion]
  let result: PlaceSearchResult?
  private(set) var queries: [String] = []

  init(suggestions: [PlaceSearchSuggestion], result: PlaceSearchResult?) {
    self.suggestions = suggestions
    self.result = result
  }

  func search(query: String) async throws -> [PlaceSearchSuggestion] {
    queries.append(query)
    return suggestions
  }

  func resolve(_ suggestion: PlaceSearchSuggestion) async throws -> PlaceSearchResult? {
    result
  }
}
