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

struct PlaceSearchSuggestion: Equatable, Identifiable, Sendable {
  let id: String
  let title: String
  let subtitle: String
}

enum PlaceSearchSuggestionFilter {
  static func includes(title: String, subtitle: String, query: String) -> Bool {
    let foldedTitle = title.folding(
      options: [.caseInsensitive, .diacriticInsensitive], locale: .current
    )
    let foldedQuery = query.folding(
      options: [.caseInsensitive, .diacriticInsensitive], locale: .current
    )
    let airportWords = ["airport", "airfield", "aerodrome", "terminal"]
    let looksLikeAirport = airportWords.contains { foldedTitle.localizedCaseInsensitiveContains($0) }
      || (query == query.uppercased()
        && (3...4).contains(query.count)
        && foldedTitle.localizedCaseInsensitiveContains(foldedQuery))
    if looksLikeAirport { return true }

    if subtitle.trimmingCharacters(in: .whitespacesAndNewlines).first?.isNumber == true {
      return false
    }

    let streetSuffixes: Set<String> = [
      "alley", "ave", "avenue", "blvd", "boulevard", "circle", "court", "crescent",
      "ct", "dr", "drive", "highway", "hwy", "lane", "ln", "parkway", "pkwy", "pl",
      "place", "rd", "road", "st", "street", "terr", "terrace", "trail", "way",
    ]
    let lastWord = foldedTitle
      .split(whereSeparator: { !$0.isLetter })
      .last
      .map(String.init)
    return lastWord.map { !streetSuffixes.contains($0) } ?? false
  }
}

@MainActor
protocol PlaceSearchProviding {
  func search(query: String) async throws -> [PlaceSearchSuggestion]
  func resolve(_ suggestion: PlaceSearchSuggestion) async throws -> PlaceSearchResult?
}

@MainActor
final class ApplePlaceSearchProvider: PlaceSearchProviding {
  private let completionProvider = ApplePlaceSearchCompletionProvider()
  private var currentSearch: MKLocalSearch?
  private var completionsByID: [String: MKLocalSearchCompletion] = [:]

  func search(query: String) async throws -> [PlaceSearchSuggestion] {
    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.count >= 2 else { return [] }

    currentSearch?.cancel()
    completionProvider.cancel()

    let completions = try await completionProvider.completions(
      for: PlaceSearchQueryExpansion.expandedQuery(for: trimmed)
    )
    var seen = Set<String>()
    var suggestions: [PlaceSearchSuggestion] = []
    var retainedCompletions: [String: MKLocalSearchCompletion] = [:]

    for completion in completions where PlaceSearchSuggestionFilter.includes(
      title: completion.title,
      subtitle: completion.subtitle,
      query: trimmed
    ) {
      let id = [completion.title, completion.subtitle]
        .joined(separator: "|")
        .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
      guard seen.insert(id).inserted else { continue }
      suggestions.append(
        PlaceSearchSuggestion(id: id, title: completion.title, subtitle: completion.subtitle)
      )
      retainedCompletions[id] = completion
      if suggestions.count == 10 { break }
    }

    completionsByID = retainedCompletions
    return suggestions
  }

  func resolve(_ suggestion: PlaceSearchSuggestion) async throws -> PlaceSearchResult? {
    guard let completion = completionsByID[suggestion.id] else { return nil }

    currentSearch?.cancel()
    let request = MKLocalSearch.Request(completion: completion)
    request.resultTypes = [.address, .pointOfInterest]
    let search = MKLocalSearch(request: request)
    currentSearch = search
    defer {
      if currentSearch === search { currentSearch = nil }
    }

    let response = try await search.start()
    return PlaceSearchNormalizer.normalize(response.mapItems.map(Self.rawResult), limit: 1).first
  }

  private static func rawResult(_ item: MKMapItem) -> RawPlaceSearchResult {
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
}

@MainActor
private final class ApplePlaceSearchCompletionProvider: NSObject,
  @preconcurrency MKLocalSearchCompleterDelegate
{
  private let completer: MKLocalSearchCompleter
  private var continuation: CheckedContinuation<PlaceSearchCompletions, Error>?
  private var timeoutTask: Task<Void, Never>?

  override init() {
    completer = MKLocalSearchCompleter()
    super.init()
    completer.delegate = self
    completer.resultTypes = [.address, .pointOfInterest]
  }

  func completions(for query: String) async throws -> [MKLocalSearchCompletion] {
    cancel()
    let result = try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { continuation in
        self.continuation = continuation
        completer.queryFragment = query
        timeoutTask = Task { @MainActor [weak self] in
          try? await Task.sleep(for: .seconds(5))
          guard !Task.isCancelled else { return }
          self?.finish(with: [])
        }
      }
    } onCancel: {
      Task { @MainActor [weak self] in
        self?.cancel()
      }
    }
    return result.values
  }

  func cancel() {
    completer.cancel()
    timeoutTask?.cancel()
    timeoutTask = nil
    continuation?.resume(throwing: CancellationError())
    continuation = nil
  }

  func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
    finish(with: completer.results)
  }

  func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: Error) {
    timeoutTask?.cancel()
    timeoutTask = nil
    continuation?.resume(throwing: error)
    continuation = nil
  }

  private func finish(with results: [MKLocalSearchCompletion]) {
    timeoutTask?.cancel()
    timeoutTask = nil
    continuation?.resume(returning: PlaceSearchCompletions(values: results))
    continuation = nil
  }
}

// MapKit's completion objects are delivered and consumed on MainActor. The SDK
// does not declare them Sendable, so this actor-confined carrier bridges the
// checked continuation without allowing the values to escape that boundary.
private struct PlaceSearchCompletions: @unchecked Sendable {
  let values: [MKLocalSearchCompletion]
}

private extension Array where Element == String {
  func uniqued() -> [String] {
    var seen = Set<String>()
    return filter { seen.insert($0).inserted }
  }
}
