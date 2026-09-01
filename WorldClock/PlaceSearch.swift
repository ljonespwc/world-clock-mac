import Foundation
import MapKit

struct PlaceSearchResult: Equatable, Identifiable, Sendable {
  let id: String
  let name: String
  let city: String
  let context: String
  let timeZoneIdentifier: String
  let coordinates: WorldCoordinates

  var timeZone: TimeZone? {
    TimeZone(identifier: timeZoneIdentifier)
  }
}

struct RawPlaceSearchResult: Equatable, Sendable {
  let name: String?
  let city: String?
  let region: String?
  let country: String?
  let timeZoneIdentifier: String?
  let latitude: Double
  let longitude: Double
}

enum PlaceSearchNormalizer {
  static func normalize(_ rawResults: [RawPlaceSearchResult], limit: Int = 10)
    -> [PlaceSearchResult]
  {
    var seen = Set<String>()
    var results: [PlaceSearchResult] = []

    for raw in rawResults {
      let name = clean(raw.name) ?? clean(raw.city)
      let city = clean(raw.city) ?? name
      let timeZoneIdentifier = clean(raw.timeZoneIdentifier)
      let coordinates = WorldCoordinates(latitude: raw.latitude, longitude: raw.longitude)

      guard
        let name,
        let city,
        let timeZoneIdentifier,
        TimeZone(identifier: timeZoneIdentifier) != nil,
        coordinates.isValid
      else { continue }

      let contextParts = [clean(raw.region), clean(raw.country)].compactMap { $0 }
      let context = contextParts.uniqued().joined(separator: ", ")
      let stableKey = [
        name.lowercased(),
        city.lowercased(),
        timeZoneIdentifier.lowercased(),
        String(format: "%.4f", coordinates.latitude),
        String(format: "%.4f", coordinates.longitude),
      ].joined(separator: "|")

      guard seen.insert(stableKey).inserted else { continue }
      results.append(
        PlaceSearchResult(
          id: stableKey,
          name: name,
          city: city,
          context: context,
          timeZoneIdentifier: timeZoneIdentifier,
          coordinates: coordinates
        ))
      if results.count == limit { break }
    }

    return results
  }

  private static func clean(_ value: String?) -> String? {
    guard let value else { return nil }
    let cleaned = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return cleaned.isEmpty ? nil : cleaned
  }
}

enum PlaceSearchQueryExpansion {
  static func expandedQuery(for query: String) -> String {
    let key = query.uppercased().replacingOccurrences(of: ".", with: "")
    return timeZoneQueries[key] ?? query
  }

  private static let timeZoneQueries: [String: String] = [
    "UTC": "Reykjavik Iceland",
    "GMT": "London United Kingdom",
    "PST": "Los Angeles California",
    "PDT": "Los Angeles California",
    "MST": "Denver Colorado",
    "MDT": "Denver Colorado",
    "CST": "Chicago Illinois",
    "CDT": "Chicago Illinois",
    "EST": "New York New York",
    "EDT": "New York New York",
    "BST": "London United Kingdom",
    "CET": "Paris France",
    "CEST": "Paris France",
    "EET": "Athens Greece",
    "JST": "Tokyo Japan",
    "KST": "Seoul South Korea",
    "IST": "New Delhi India",
    "HST": "Honolulu Hawaii",
    "AKST": "Anchorage Alaska",
    "AKDT": "Anchorage Alaska",
    "AEST": "Sydney Australia",
    "AEDT": "Sydney Australia",
    "NZST": "Auckland New Zealand",
    "NZDT": "Auckland New Zealand",
  ]
}

@MainActor
protocol PlaceSearchProviding {
  func search(query: String) async throws -> [PlaceSearchResult]
}

@MainActor
final class ApplePlaceSearchProvider: PlaceSearchProviding {
  private var currentSearch: MKLocalSearch?

  func search(query: String) async throws -> [PlaceSearchResult] {
    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.count >= 2 else { return [] }

    currentSearch?.cancel()
    let request = MKLocalSearch.Request()
    request.naturalLanguageQuery = PlaceSearchQueryExpansion.expandedQuery(for: trimmed)
    request.resultTypes = [.address, .pointOfInterest]

    let search = MKLocalSearch(request: request)
    currentSearch = search
    defer {
      if currentSearch === search {
        currentSearch = nil
      }
    }

    let response = try await search.start()
    let rawResults = response.mapItems.map { item in
      let placemark = item.placemark
      return RawPlaceSearchResult(
        name: item.name,
        city: placemark.locality ?? placemark.subAdministrativeArea,
        region: placemark.administrativeArea,
        country: placemark.country,
        // MKMapItem owns the resolved time zone. The legacy placemark often
        // leaves it nil for city-level results even when MapKit found the city.
        timeZoneIdentifier: item.timeZone?.identifier,
        latitude: placemark.coordinate.latitude,
        longitude: placemark.coordinate.longitude
      )
    }
    return PlaceSearchNormalizer.normalize(rawResults)
  }

}

private extension Array where Element == String {
  func uniqued() -> [String] {
    var seen = Set<String>()
    return filter { seen.insert($0).inserted }
  }
}
