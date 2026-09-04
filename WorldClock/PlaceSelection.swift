import Foundation

struct FocusedPlace: Equatable, Identifiable, Sendable {
  enum Source: Equatable, Sendable {
    case saved(UUID)
    case search(String)
  }

  let source: Source
  let name: String
  let city: String
  let timeZoneIdentifier: String
  let coordinates: WorldCoordinates

  var id: String {
    switch source {
    case .saved(let id): "saved:\(id.uuidString)"
    case .search(let id): "search:\(id)"
    }
  }

  var timeZone: TimeZone? {
    TimeZone(identifier: timeZoneIdentifier)
  }

  var displayTitle: String {
    switch source {
    case .saved:
      name == city ? city : "\(city) (\(name))"
    case .search:
      name
    }
  }

  init(entry: WorldEntry) {
    source = .saved(entry.id)
    name = entry.displayName
    city = entry.city
    timeZoneIdentifier = entry.timeZoneIdentifier
    coordinates = entry.coordinates
  }

  init(searchResult: PlaceSearchResult) {
    source = .search(searchResult.id)
    name = searchResult.name
    city = searchResult.city
    timeZoneIdentifier = searchResult.timeZoneIdentifier
    coordinates = searchResult.coordinates
  }
}

struct RemovedWorldEntry: Equatable, Sendable {
  let worldID: UUID
  let entry: WorldEntry
  let previousHomeEntryID: UUID
}

enum PlaceRemovalUndoPolicy {
  static let opportunityDuration: Duration = .seconds(10)
}
