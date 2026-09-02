import Foundation

struct WorldCoordinates: Codable, Equatable, Sendable {
  var latitude: Double
  var longitude: Double

  var isValid: Bool {
    latitude.isFinite && longitude.isFinite
      && (-90...90).contains(latitude)
      && (-180...180).contains(longitude)
  }
}

struct WorldEntry: Codable, Equatable, Identifiable, Sendable {
  var id: UUID
  var city: String
  var timeZoneIdentifier: String
  var coordinates: WorldCoordinates
  var order: Int
  var personLabel: String?
  var placeLabel: String?

  var displayName: String {
    nonempty(personLabel) ?? nonempty(placeLabel) ?? city
  }

  var timeZone: TimeZone? {
    TimeZone(identifier: timeZoneIdentifier)
  }

  var isValid: Bool {
    !city.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && timeZone != nil
      && coordinates.isValid
      && order >= 0
  }

  private func nonempty(_ value: String?) -> String? {
    guard let value else { return nil }
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : trimmed
  }
}

enum ClockFormat: String, Codable, CaseIterable, Sendable {
  case system
  case twelveHour
  case twentyFourHour
}

enum MeasurementUnits: String, Codable, CaseIterable, Sendable {
  case system
  case metric
  case imperial
}

enum OffsetMode: String, Codable, CaseIterable, Hashable, Sendable {
  case relativeToHome
  case utc
}

enum WorldView: String, Codable, CaseIterable, Sendable {
  case list
  case globe
  case ambient
}

struct WorldViewPreferences: Codable, Equatable, Sendable {
  var clockFormat: ClockFormat
  var units: MeasurementUnits
  var offsetMode: OffsetMode
  var lastUsedView: WorldView

  static let defaults = WorldViewPreferences(
    clockFormat: .system,
    units: .system,
    offsetMode: .relativeToHome,
    lastUsedView: .list
  )
}

struct World: Codable, Equatable, Identifiable, Sendable {
  var id: UUID
  var name: String
  var entries: [WorldEntry]
  var homeEntryID: UUID
  var viewPreferences: WorldViewPreferences

  var orderedEntries: [WorldEntry] {
    entries.sorted {
      if $0.order == $1.order {
        return $0.id.uuidString < $1.id.uuidString
      }
      return $0.order < $1.order
    }
  }

  var homeEntry: WorldEntry? {
    entries.first { $0.id == homeEntryID }
  }

  var isValid: Bool {
    let entryIDs = Set(entries.map(\.id))
    let orders = Set(entries.map(\.order))
    return !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      && !entries.isEmpty
      && entryIDs.count == entries.count
      && orders.count == entries.count
      && entryIDs.contains(homeEntryID)
      && entries.allSatisfy(\.isValid)
  }
}

struct PersistedApplicationData: Codable, Equatable, Sendable {
  static let currentVersion = 1

  var version: Int
  var worlds: [World]
  var activeWorldID: UUID

  var activeWorld: World? {
    worlds.first { $0.id == activeWorldID }
  }

  var isValid: Bool {
    let worldIDs = Set(worlds.map(\.id))
    return version == Self.currentVersion
      && !worlds.isEmpty
      && worldIDs.count == worlds.count
      && worldIDs.contains(Self.personalWorldID)
      && activeWorld != nil
      && worlds.allSatisfy(\.isValid)
  }
}

extension PersistedApplicationData {
  static let personalWorldID = UUID(uuidString: "A1000000-0000-4000-8000-000000000001")!
  static let vancouverID = UUID(uuidString: "A1000000-0000-4000-8000-000000000101")!
  static let newYorkID = UUID(uuidString: "A1000000-0000-4000-8000-000000000102")!
  static let londonID = UUID(uuidString: "A1000000-0000-4000-8000-000000000103")!
  static let tokyoID = UUID(uuidString: "A1000000-0000-4000-8000-000000000104")!
  static let sydneyID = UUID(uuidString: "A1000000-0000-4000-8000-000000000105")!

  static let seed = PersistedApplicationData(
    version: currentVersion,
    worlds: [
      World(
        id: personalWorldID,
        name: "My World",
        entries: [
          WorldEntry(
            id: vancouverID,
            city: "Vancouver",
            timeZoneIdentifier: "America/Vancouver",
            coordinates: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
            order: 0,
            personLabel: nil,
            placeLabel: nil
          ),
          WorldEntry(
            id: newYorkID,
            city: "New York",
            timeZoneIdentifier: "America/New_York",
            coordinates: WorldCoordinates(latitude: 40.7128, longitude: -74.0060),
            order: 1,
            personLabel: nil,
            placeLabel: nil
          ),
          WorldEntry(
            id: londonID,
            city: "London",
            timeZoneIdentifier: "Europe/London",
            coordinates: WorldCoordinates(latitude: 51.5074, longitude: -0.1278),
            order: 2,
            personLabel: nil,
            placeLabel: nil
          ),
          WorldEntry(
            id: tokyoID,
            city: "Tokyo",
            timeZoneIdentifier: "Asia/Tokyo",
            coordinates: WorldCoordinates(latitude: 35.6762, longitude: 139.6503),
            order: 3,
            personLabel: nil,
            placeLabel: nil
          ),
          WorldEntry(
            id: sydneyID,
            city: "Sydney",
            timeZoneIdentifier: "Australia/Sydney",
            coordinates: WorldCoordinates(latitude: -33.8688, longitude: 151.2093),
            order: 4,
            personLabel: nil,
            placeLabel: nil
          ),
        ],
        homeEntryID: vancouverID,
        viewPreferences: .defaults
      )
    ],
    activeWorldID: personalWorldID
  )
}
