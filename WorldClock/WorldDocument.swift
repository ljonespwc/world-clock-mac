import Foundation

enum WorldDocumentLimits {
  static let maximumSnapshotBytes = 256 * 1_024
  static let maximumEntryCount = 64
  static let maximumWorldNameLength = 80
  static let maximumCityLength = 100
  static let maximumLabelLength = 100
  static let maximumTimeZoneIdentifierLength = 128
  static let maximumIdentifierLength = 36
}

struct MeridianWorldDocument: Codable, Equatable, Sendable {
  static let formatIdentifier = "com.lancejones.meridian.world"
  static let currentVersion = 1

  var format: String
  var version: Int
  var world: World

  init(world: World) {
    format = Self.formatIdentifier
    version = Self.currentVersion
    self.world = world
  }
}

enum WorldDocumentError: Error, Equatable, LocalizedError {
  case oversized(maximumBytes: Int)
  case malformed
  case unsupportedFormat
  case unsupportedVersion(Int)
  case invalidWorldName
  case invalidEntryCount
  case invalidIdentifier
  case invalidEntryName
  case invalidTimeZone(String)
  case invalidCoordinates
  case invalidOrder
  case invalidHomeReference
  case invalidPreferences

  var errorDescription: String? {
    switch self {
    case .oversized(let maximumBytes):
      "This shared World is larger than the " + String(maximumBytes / 1_024) + " KB safety limit."
    case .malformed:
      "This link does not contain a valid Meridian World."
    case .unsupportedFormat:
      "This link does not contain a Meridian World."
    case .unsupportedVersion(let version):
      "This World uses unsupported format version " + String(version) + "."
    case .invalidWorldName:
      "The World name is missing or too long."
    case .invalidEntryCount:
      "A World must contain between 1 and "
        + String(WorldDocumentLimits.maximumEntryCount) + " entries."
    case .invalidIdentifier:
      "The World contains a missing or duplicate identifier."
    case .invalidEntryName:
      "A city or display label is missing or too long."
    case .invalidTimeZone(let identifier):
      "The World contains an invalid IANA timezone: " + identifier + "."
    case .invalidCoordinates:
      "The World contains coordinates outside the valid latitude or longitude range."
    case .invalidOrder:
      "The World entry order is incomplete or duplicated."
    case .invalidHomeReference:
      "The World home place does not refer to one of its entries."
    case .invalidPreferences:
      "The World contains an unsupported view preference."
    }
  }
}

enum WorldDocumentCodec {
  private struct Header: Decodable {
    var format: String
    var version: Int
  }

  static func encode(world: World) throws -> Data {
    try validate(world: world)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    let data = try encoder.encode(MeridianWorldDocument(world: world))
    guard data.count <= WorldDocumentLimits.maximumSnapshotBytes else {
      throw WorldDocumentError.oversized(maximumBytes: WorldDocumentLimits.maximumSnapshotBytes)
    }
    return data
  }

  static func decode(_ data: Data) throws -> MeridianWorldDocument {
    guard data.count <= WorldDocumentLimits.maximumSnapshotBytes else {
      throw WorldDocumentError.oversized(maximumBytes: WorldDocumentLimits.maximumSnapshotBytes)
    }
    let decoder = JSONDecoder()
    let header: Header
    do {
      header = try decoder.decode(Header.self, from: data)
    } catch {
      throw WorldDocumentError.malformed
    }
    guard header.format == MeridianWorldDocument.formatIdentifier else {
      throw WorldDocumentError.unsupportedFormat
    }
    guard header.version == MeridianWorldDocument.currentVersion else {
      throw WorldDocumentError.unsupportedVersion(header.version)
    }
    let document: MeridianWorldDocument
    do {
      document = try decoder.decode(MeridianWorldDocument.self, from: data)
    } catch {
      throw WorldDocumentError.malformed
    }
    try validate(world: document.world)
    return document
  }

  static func validate(world: World) throws {
    guard boundedNonempty(world.name, maximum: WorldDocumentLimits.maximumWorldNameLength) else {
      throw WorldDocumentError.invalidWorldName
    }
    guard (1...WorldDocumentLimits.maximumEntryCount).contains(world.entries.count) else {
      throw WorldDocumentError.invalidEntryCount
    }
    guard world.id.uuidString.count <= WorldDocumentLimits.maximumIdentifierLength else {
      throw WorldDocumentError.invalidIdentifier
    }
    let ids = world.entries.map(\.id)
    guard Set(ids).count == ids.count,
      ids.allSatisfy({ $0.uuidString.count <= WorldDocumentLimits.maximumIdentifierLength })
    else {
      throw WorldDocumentError.invalidIdentifier
    }
    guard Set(ids).contains(world.homeEntryID) else {
      throw WorldDocumentError.invalidHomeReference
    }
    let orders = world.entries.map(\.order)
    guard Set(orders) == Set(0..<world.entries.count) else {
      throw WorldDocumentError.invalidOrder
    }
    for entry in world.entries {
      guard boundedNonempty(entry.city, maximum: WorldDocumentLimits.maximumCityLength),
        boundedOptional(entry.personLabel, maximum: WorldDocumentLimits.maximumLabelLength),
        boundedOptional(entry.placeLabel, maximum: WorldDocumentLimits.maximumLabelLength)
      else {
        throw WorldDocumentError.invalidEntryName
      }
      guard entry.timeZoneIdentifier.count <= WorldDocumentLimits.maximumTimeZoneIdentifierLength,
        TimeZone.knownTimeZoneIdentifiers.contains(entry.timeZoneIdentifier)
      else {
        throw WorldDocumentError.invalidTimeZone(entry.timeZoneIdentifier)
      }
      guard entry.coordinates.isValid else {
        throw WorldDocumentError.invalidCoordinates
      }
    }
    guard WorldView.allCases.contains(world.viewPreferences.lastUsedView),
      ClockFormat.allCases.contains(world.viewPreferences.clockFormat),
      MeasurementUnits.allCases.contains(world.viewPreferences.units),
      OffsetMode.allCases.contains(world.viewPreferences.offsetMode)
    else {
      throw WorldDocumentError.invalidPreferences
    }
  }

  private static func boundedNonempty(_ value: String, maximum: Int) -> Bool {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return !trimmed.isEmpty && trimmed.count <= maximum
  }

  private static func boundedOptional(_ value: String?, maximum: Int) -> Bool {
    guard let value else { return true }
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    return !trimmed.isEmpty && trimmed.count <= maximum
  }
}

enum WorldNaming {
  static func uniqueName(
    requested: String,
    existingNames: [String],
    maximumLength: Int = WorldDocumentLimits.maximumWorldNameLength
  ) -> String {
    let requested = requested.trimmingCharacters(in: .whitespacesAndNewlines)
    let base = String(requested.prefix(maximumLength))
    let locale = Locale(identifier: "en_US_POSIX")
    let existing = Set(existingNames.map { $0.folding(options: [.caseInsensitive], locale: locale) })
    guard !existing.contains(base.folding(options: [.caseInsensitive], locale: locale)) else {
      var copyNumber = 2
      while true {
        let suffix = " (\(copyNumber))"
        let candidate = String(base.prefix(max(1, maximumLength - suffix.count))) + suffix
        if !existing.contains(candidate.folding(options: [.caseInsensitive], locale: locale)) {
          return candidate
        }
        copyNumber += 1
      }
    }
    return base
  }
}

enum WorldImportMaterializer {
  static func independentCopy(
    of source: World,
    existingNames: [String],
    recipient: WorldImportRecipient,
    makeID: () -> UUID = UUID.init
  ) -> World? {
    guard (try? WorldDocumentCodec.validate(world: source)) != nil else { return nil }

    let orderedSourceEntries: [WorldEntry]
    let additionalPlace: PlaceSearchResult?
    switch recipient {
    case .existingEntry(let selectedID):
      guard let selected = source.entries.first(where: { $0.id == selectedID }) else { return nil }
      orderedSourceEntries = [selected] + source.orderedEntries.filter { $0.id != selectedID }
      additionalPlace = nil
    case .additionalPlace(let result):
      guard source.entries.count < WorldDocumentLimits.maximumEntryCount else { return nil }
      orderedSourceEntries = source.orderedEntries
      additionalPlace = result
      guard result.timeZone != nil, result.coordinates.isValid else { return nil }
    }

    let newWorldID = makeID()
    var usedIDs: Set<UUID> = [newWorldID]
    var entries: [WorldEntry] = []

    if let additionalPlace {
      let newID = makeID()
      guard usedIDs.insert(newID).inserted else { return nil }
      entries.append(
        WorldEntry(
          id: newID,
          city: additionalPlace.city,
          timeZoneIdentifier: additionalPlace.timeZoneIdentifier,
          coordinates: additionalPlace.coordinates,
          order: 0,
          personLabel: nil,
          placeLabel: additionalPlace.name == additionalPlace.city ? nil : additionalPlace.name
        )
      )
    }

    for sourceEntry in orderedSourceEntries {
      let newID = makeID()
      guard usedIDs.insert(newID).inserted else { return nil }
      var entry = sourceEntry
      entry.id = newID
      entry.order = entries.count
      entries.append(entry)
    }
    guard let newHomeID = entries.first?.id else { return nil }
    var preferences = source.viewPreferences
    preferences.offsetMode = .relativeToHome
    let world = World(
      id: newWorldID,
      name: WorldNaming.uniqueName(requested: source.name, existingNames: existingNames),
      entries: entries,
      homeEntryID: newHomeID,
      viewPreferences: preferences
    )
    return (try? WorldDocumentCodec.validate(world: world)) != nil ? world : nil
  }

  static func independentCopy(
    of source: World,
    existingNames: [String],
    makeID: () -> UUID = UUID.init
  ) -> World? {
    guard (try? WorldDocumentCodec.validate(world: source)) != nil else { return nil }
    let newWorldID = makeID()
    var usedIDs: Set<UUID> = [newWorldID]
    var idMap: [UUID: UUID] = [:]
    for entry in source.orderedEntries {
      let newID = makeID()
      guard usedIDs.insert(newID).inserted else { return nil }
      idMap[entry.id] = newID
    }
    guard let newHomeID = idMap[source.homeEntryID] else { return nil }
    let entries = source.orderedEntries.enumerated().compactMap { order, sourceEntry -> WorldEntry? in
      guard let newID = idMap[sourceEntry.id] else { return nil }
      var entry = sourceEntry
      entry.id = newID
      entry.order = order
      return entry
    }
    guard entries.count == source.entries.count else { return nil }
    let world = World(
      id: newWorldID,
      name: WorldNaming.uniqueName(requested: source.name, existingNames: existingNames),
      entries: entries,
      homeEntryID: newHomeID,
      viewPreferences: source.viewPreferences
    )
    return world.isValid ? world : nil
  }
}

enum WorldImportRecipient: Equatable, Sendable {
  case existingEntry(UUID)
  case additionalPlace(PlaceSearchResult)
}

struct WorldImportPreview: Equatable, Sendable {
  struct Entry: Equatable, Sendable {
    var id: UUID
    var displayName: String
    var personLabel: String?
    var placeLabel: String?
    var city: String
    var timeZoneIdentifier: String
    var coordinates: WorldCoordinates
    var isHome: Bool
  }

  var worldName: String
  var entries: [Entry]
  var clockFormat: ClockFormat
  var units: MeasurementUnits
  var offsetMode: OffsetMode
  var preferredView: WorldView

  init(world: World) {
    worldName = world.name
    entries = world.orderedEntries.map {
      Entry(
        id: $0.id,
        displayName: $0.displayName,
        personLabel: $0.personLabel,
        placeLabel: $0.placeLabel,
        city: $0.city,
        timeZoneIdentifier: $0.timeZoneIdentifier,
        coordinates: $0.coordinates,
        isHome: $0.id == world.homeEntryID
      )
    }
    clockFormat = world.viewPreferences.clockFormat
    units = world.viewPreferences.units
    offsetMode = world.viewPreferences.offsetMode
    preferredView = world.viewPreferences.lastUsedView
  }
}
