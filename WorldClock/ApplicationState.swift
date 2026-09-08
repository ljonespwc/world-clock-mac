import Combine
import Foundation

enum SelectedInstantMode: Equatable, Sendable {
  case live
  case exploring
}

enum LiveClockSchedule {
  static func delayUntilNextMinute(after date: Date) -> Duration {
    let seconds = date.timeIntervalSinceReferenceDate
    let nextBoundary = (floor(seconds / 60) + 1) * 60
    let remaining = nextBoundary - seconds
    return .milliseconds(Int64((remaining * 1_000).rounded(.up)))
  }
}

@MainActor
final class ApplicationState: ObservableObject {
  @Published private(set) var worlds: [World]
  @Published private(set) var activeWorldID: UUID
  @Published private(set) var selectedDate: Date
  @Published private(set) var selectedInstantMode: SelectedInstantMode
  @Published private(set) var focusedPlace: FocusedPlace?
  @Published private(set) var removableUndo: RemovedWorldEntry?
  @Published private(set) var requiresHomeConfirmation: Bool

  private let persistence: WorldPersistence
  private let nowProvider: () -> Date
  private let liveClockEnabled: Bool
  private let liveClockInterval: Duration?
  private var liveClockTask: Task<Void, Never>?

  var activeWorld: World {
    worlds.first { $0.id == activeWorldID } ?? PersistedApplicationData.seed.worlds[0]
  }

  init(
    persistence: WorldPersistence = WorldPersistence(),
    selectedDate: Date = Date(),
    selectedInstantMode: SelectedInstantMode = .live,
    startsLiveClock: Bool = true,
    liveClockInterval: Duration? = nil,
    nowProvider: @escaping () -> Date = Date.init
  ) {
    self.persistence = persistence
    self.nowProvider = nowProvider
    liveClockEnabled = startsLiveClock
    self.liveClockInterval = liveClockInterval
    let restoration = persistence.restoreForLaunch()
    let restored = restoration.snapshot
    let orderedWorlds = Self.personalFirst(restored.worlds)
    worlds = orderedWorlds
    activeWorldID = restored.activeWorldID
    self.selectedDate = selectedDate
    self.selectedInstantMode = selectedInstantMode
    focusedPlace = orderedWorlds
      .first(where: { $0.id == restored.activeWorldID })?
      .homeEntry
      .map(FocusedPlace.init(entry:))
    removableUndo = nil
    requiresHomeConfirmation = restoration.requiresHomeConfirmation
    if orderedWorlds != restored.worlds {
      _ = persistence.save(
        PersistedApplicationData(
          version: PersistedApplicationData.currentVersion,
          worlds: orderedWorlds,
          activeWorldID: restored.activeWorldID
        )
      )
    }
    if startsLiveClock {
      startLiveClock()
    }
  }

  @discardableResult
  func confirmFirstRunHome(
    _ result: PlaceSearchResult,
    id: UUID = UUID()
  ) -> Bool {
    confirmFirstRunHome(entry: Self.entry(from: result, id: id), id: id)
  }

  @discardableResult
  func confirmFirstRunHome(
    entry source: WorldEntry,
    id: UUID = UUID()
  ) -> Bool {
    guard requiresHomeConfirmation else { return false }
    var home = source
    home.id = id
    home.order = 0
    let personal = World(
      id: PersistedApplicationData.personalWorldID,
      name: "My World",
      entries: [home],
      homeEntryID: id,
      viewPreferences: .defaults
    )
    guard Self.isShareableWorld(personal) else { return false }
    guard replaceWorlds([personal], activeWorldID: personal.id) else { return false }
    requiresHomeConfirmation = false
    removableUndo = nil
    focusedPlace = FocusedPlace(entry: home)
    return true
  }

  deinit {
    liveClockTask?.cancel()
  }

  var currentDate: Date {
    nowProvider()
  }

  func updateLiveInstant(_ date: Date? = nil) {
    guard selectedInstantMode == .live else { return }
    selectedDate = date ?? nowProvider()
  }

  func explore(_ date: Date) {
    liveClockTask?.cancel()
    liveClockTask = nil
    selectedInstantMode = .exploring
    selectedDate = date
  }

  func incrementExploredInstant(direction: Int, amount: TimeTravelIncrement) {
    explore(TimeTravel.increment(selectedDate, direction: direction, amount: amount))
  }

  func returnToLive(at date: Date? = nil) {
    selectedInstantMode = .live
    selectedDate = date ?? nowProvider()
    if liveClockEnabled {
      startLiveClock()
    }
  }

  private func startLiveClock() {
    guard liveClockTask == nil else { return }
    liveClockTask = Task { [weak self] in
      while !Task.isCancelled {
        let delay: Duration
        if let interval = self?.liveClockInterval {
          delay = interval
        } else if let now = self?.nowProvider() {
          delay = LiveClockSchedule.delayUntilNextMinute(after: now)
        } else {
          return
        }
        do {
          try await Task.sleep(for: delay)
        } catch {
          return
        }
        self?.updateLiveInstant()
      }
    }
  }

  func replaceWorlds(_ worlds: [World], activeWorldID: UUID) -> Bool {
    let orderedWorlds = Self.personalFirst(worlds)
    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: orderedWorlds,
      activeWorldID: activeWorldID
    )
    guard persistence.save(snapshot) else { return false }
    self.worlds = orderedWorlds
    self.activeWorldID = activeWorldID
    return true
  }

  private static func personalFirst(_ worlds: [World]) -> [World] {
    guard
      let personalIndex = worlds.firstIndex(where: {
        $0.id == PersistedApplicationData.personalWorldID
      }),
      personalIndex != worlds.startIndex
    else { return worlds }

    var orderedWorlds = worlds
    let personalWorld = orderedWorlds.remove(at: personalIndex)
    orderedWorlds.insert(personalWorld, at: 0)
    return orderedWorlds
  }

  @discardableResult
  func createWorld(
    named name: String,
    id: UUID = UUID(),
    homeEntryID: UUID = UUID()
  ) -> UUID? {
    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard
      !trimmedName.isEmpty,
      trimmedName.count <= WorldDocumentLimits.maximumWorldNameLength,
      !worlds.contains(where: { $0.id == id }),
      let currentHome = activeWorld.homeEntry
    else { return nil }

    var home = currentHome
    home.id = homeEntryID
    home.order = 0
    let world = World(
      id: id,
      name: WorldNaming.uniqueName(
        requested: trimmedName,
        existingNames: worlds.map(\.name)
      ),
      entries: [home],
      homeEntryID: homeEntryID,
      viewPreferences: activeWorld.viewPreferences
    )
    guard Self.isShareableWorld(world) else { return nil }
    var updatedWorlds = worlds
    updatedWorlds.append(world)
    guard replaceWorlds(updatedWorlds, activeWorldID: id) else { return nil }
    removableUndo = nil
    focusedPlace = FocusedPlace(entry: home)
    return id
  }

  @discardableResult
  func renameWorld(id: UUID, name: String) -> Bool {
    guard let index = worlds.firstIndex(where: { $0.id == id }) else { return false }
    let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
    guard
      !trimmedName.isEmpty,
      trimmedName.count <= WorldDocumentLimits.maximumWorldNameLength
    else { return false }
    var updatedWorlds = worlds
    updatedWorlds[index].name = trimmedName
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  @discardableResult
  func switchWorld(to id: UUID) -> Bool {
    guard let world = worlds.first(where: { $0.id == id }) else { return false }
    guard replaceWorlds(worlds, activeWorldID: id) else { return false }
    removableUndo = nil
    focusedPlace = world.homeEntry.map(FocusedPlace.init(entry:))
    return true
  }

  @discardableResult
  func deleteWorld(id: UUID) -> Bool {
    guard
      id != PersistedApplicationData.personalWorldID,
      worlds.count > 1,
      let removedIndex = worlds.firstIndex(where: { $0.id == id })
    else { return false }

    let wasActive = activeWorldID == id
    var updatedWorlds = worlds
    updatedWorlds.remove(at: removedIndex)
    let nextActiveID: UUID
    if wasActive {
      nextActiveID = updatedWorlds[min(removedIndex, updatedWorlds.count - 1)].id
    } else {
      nextActiveID = activeWorldID
    }
    guard replaceWorlds(updatedWorlds, activeWorldID: nextActiveID) else { return false }
    removableUndo = nil
    if wasActive, let home = activeWorld.homeEntry {
      focusedPlace = FocusedPlace(entry: home)
    }
    return true
  }

  @discardableResult
  func importWorld(
    _ source: World,
    makeID: () -> UUID = UUID.init
  ) -> UUID? {
    guard let imported = WorldImportMaterializer.independentCopy(
      of: source,
      existingNames: worlds.map(\.name),
      makeID: makeID
    ) else { return nil }
    var updatedWorlds = worlds
    updatedWorlds.append(imported)
    guard replaceWorlds(updatedWorlds, activeWorldID: imported.id) else { return nil }
    removableUndo = nil
    focusedPlace = imported.homeEntry.map(FocusedPlace.init(entry:))
    return imported.id
  }

  @discardableResult
  func importWorld(
    _ source: World,
    recipient: WorldImportRecipient,
    makeID: () -> UUID = UUID.init
  ) -> UUID? {
    guard let imported = WorldImportMaterializer.independentCopy(
      of: source,
      existingNames: worlds.map(\.name),
      recipient: recipient,
      makeID: makeID
    ) else { return nil }

    var updatedWorlds: [World]
    if requiresHomeConfirmation {
      guard var personalHome = imported.homeEntry else { return nil }
      let personalHomeID = makeID()
      let occupiedIDs = Set(imported.entries.map(\.id)).union([imported.id])
      guard !occupiedIDs.contains(personalHomeID) else { return nil }
      personalHome.id = personalHomeID
      personalHome.order = 0
      let personal = World(
        id: PersistedApplicationData.personalWorldID,
        name: "My World",
        entries: [personalHome],
        homeEntryID: personalHomeID,
        viewPreferences: .defaults
      )
      guard personal.isValid else { return nil }
      updatedWorlds = [personal, imported]
    } else {
      updatedWorlds = worlds + [imported]
    }

    guard replaceWorlds(updatedWorlds, activeWorldID: imported.id) else { return nil }
    requiresHomeConfirmation = false
    removableUndo = nil
    focusedPlace = imported.homeEntry.map(FocusedPlace.init(entry:))
    return imported.id
  }

  @discardableResult
  func setOffsetMode(_ mode: OffsetMode) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      worlds[worldIndex].viewPreferences.offsetMode != mode
    else {
      return worlds.first(where: { $0.id == activeWorldID })?.viewPreferences.offsetMode == mode
    }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].viewPreferences.offsetMode = mode
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  @discardableResult
  func setClockFormat(_ format: ClockFormat) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      worlds[worldIndex].viewPreferences.clockFormat != format
    else {
      return worlds.first(where: { $0.id == activeWorldID })?.viewPreferences.clockFormat == format
    }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].viewPreferences.clockFormat = format
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  @discardableResult
  func setMeasurementUnits(_ units: MeasurementUnits) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      worlds[worldIndex].viewPreferences.units != units
    else {
      return worlds.first(where: { $0.id == activeWorldID })?.viewPreferences.units == units
    }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].viewPreferences.units = units
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  @discardableResult
  func setWorldView(_ view: WorldView) -> Bool {
    guard let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }) else {
      return false
    }
    guard worlds[worldIndex].viewPreferences.lastUsedView != view else { return true }
    var updatedWorlds = worlds
    updatedWorlds[worldIndex].viewPreferences.lastUsedView = view
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  func focusSavedPlace(id: UUID) {
    guard let entry = activeWorld.entries.first(where: { $0.id == id }) else { return }
    focusedPlace = FocusedPlace(entry: entry)
  }

  func focusSearchResult(_ result: PlaceSearchResult) {
    focusedPlace = FocusedPlace(searchResult: result)
  }

  @discardableResult
  func addPlace(
    _ result: PlaceSearchResult,
    personalLabel: String? = nil,
    id: UUID = UUID()
  ) -> UUID? {
    guard let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }) else { return nil }

    if let existing = worlds[worldIndex].entries.first(where: {
      $0.timeZoneIdentifier == result.timeZoneIdentifier
        && abs($0.coordinates.latitude - result.coordinates.latitude) < 0.001
        && abs($0.coordinates.longitude - result.coordinates.longitude) < 0.001
    }) {
      focusSavedPlace(id: existing.id)
      return existing.id
    }

    let label = personalLabel?.trimmingCharacters(in: .whitespacesAndNewlines)
    let placeLabel = (label?.isEmpty == false ? label : nil)
      ?? (result.name == result.city ? nil : result.name)
    let entry = WorldEntry(
      id: id,
      city: result.city,
      timeZoneIdentifier: result.timeZoneIdentifier,
      coordinates: result.coordinates,
      order: worlds[worldIndex].entries.count,
      personLabel: nil,
      placeLabel: placeLabel
    )
    guard entry.isValid else { return nil }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].entries.append(entry)
    guard Self.isShareableWorld(updatedWorlds[worldIndex]) else { return nil }
    guard replaceWorlds(updatedWorlds, activeWorldID: activeWorldID) else { return nil }
    removableUndo = nil
    focusedPlace = FocusedPlace(entry: entry)
    return id
  }

  private static func entry(from result: PlaceSearchResult, id: UUID) -> WorldEntry {
    let placeLabel = result.name == result.city ? nil : result.name
    return WorldEntry(
      id: id,
      city: result.city,
      timeZoneIdentifier: result.timeZoneIdentifier,
      coordinates: result.coordinates,
      order: 0,
      personLabel: nil,
      placeLabel: placeLabel
    )
  }

  @discardableResult
  func renamePlace(id: UUID, label: String?) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      let entryIndex = worlds[worldIndex].entries.firstIndex(where: { $0.id == id })
    else { return false }

    var updatedWorlds = worlds
    let trimmed = label?.trimmingCharacters(in: .whitespacesAndNewlines)
    updatedWorlds[worldIndex].entries[entryIndex].personLabel = nil
    updatedWorlds[worldIndex].entries[entryIndex].placeLabel =
      trimmed?.isEmpty == false ? trimmed : nil
    let updatedEntry = updatedWorlds[worldIndex].entries[entryIndex]
    guard Self.isShareableWorld(updatedWorlds[worldIndex]) else { return false }
    guard replaceWorlds(updatedWorlds, activeWorldID: activeWorldID) else { return false }
    if focusedPlace?.source == .saved(id) {
      focusedPlace = FocusedPlace(entry: updatedEntry)
    }
    return true
  }

  @discardableResult
  func setHomePlace(id: UUID) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      let home = worlds[worldIndex].entries.first(where: { $0.id == id })
    else { return false }
    guard worlds[worldIndex].homeEntryID != id else { return true }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].homeEntryID = id
    guard replaceWorlds(updatedWorlds, activeWorldID: activeWorldID) else { return false }
    removableUndo = nil
    focusedPlace = FocusedPlace(entry: home)
    return true
  }

  @discardableResult
  func reorderPlaces(ids: [UUID]) -> Bool {
    guard let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }) else { return false }
    let currentEntries = worlds[worldIndex].entries
    guard Set(ids) == Set(currentEntries.map(\.id)), ids.count == currentEntries.count else {
      return false
    }

    let byID = Dictionary(uniqueKeysWithValues: currentEntries.map { ($0.id, $0) })
    var updatedEntries: [WorldEntry] = []
    for (order, id) in ids.enumerated() {
      guard var entry = byID[id] else { return false }
      entry.order = order
      updatedEntries.append(entry)
    }

    var updatedWorlds = worlds
    updatedWorlds[worldIndex].entries = updatedEntries
    return replaceWorlds(updatedWorlds, activeWorldID: activeWorldID)
  }

  @discardableResult
  func removePlace(id: UUID) -> Bool {
    guard
      let worldIndex = worlds.firstIndex(where: { $0.id == activeWorldID }),
      worlds[worldIndex].entries.count > 1,
      let entryIndex = worlds[worldIndex].entries.firstIndex(where: { $0.id == id })
    else { return false }

    let removed = worlds[worldIndex].entries[entryIndex]
    let previousHome = worlds[worldIndex].homeEntryID
    var updatedWorlds = worlds
    updatedWorlds[worldIndex].entries.remove(at: entryIndex)
    for index in updatedWorlds[worldIndex].entries.indices {
      updatedWorlds[worldIndex].entries[index].order = index
    }
    if previousHome == id, let replacement = updatedWorlds[worldIndex].orderedEntries.first {
      updatedWorlds[worldIndex].homeEntryID = replacement.id
    }

    guard replaceWorlds(updatedWorlds, activeWorldID: activeWorldID) else { return false }
    removableUndo = RemovedWorldEntry(
      worldID: activeWorldID,
      entry: removed,
      previousHomeEntryID: previousHome
    )
    if focusedPlace?.source == .saved(id), let home = activeWorld.homeEntry {
      focusedPlace = FocusedPlace(entry: home)
    }
    return true
  }

  @discardableResult
  func undoRemove() -> Bool {
    guard
      let removal = removableUndo,
      let worldIndex = worlds.firstIndex(where: { $0.id == removal.worldID })
    else { return false }

    var updatedWorlds = worlds
    let insertionIndex = min(max(removal.entry.order, 0), updatedWorlds[worldIndex].entries.count)
    updatedWorlds[worldIndex].entries.insert(removal.entry, at: insertionIndex)
    for index in updatedWorlds[worldIndex].entries.indices {
      updatedWorlds[worldIndex].entries[index].order = index
    }
    if removal.previousHomeEntryID == removal.entry.id {
      updatedWorlds[worldIndex].homeEntryID = removal.entry.id
    }
    guard replaceWorlds(updatedWorlds, activeWorldID: activeWorldID) else { return false }
    removableUndo = nil
    focusedPlace = FocusedPlace(entry: removal.entry)
    return true
  }

  func clearRemoveUndo() {
    removableUndo = nil
  }

  private static func isShareableWorld(_ world: World) -> Bool {
    (try? WorldDocumentCodec.validate(world: world)) != nil
  }

  @discardableResult
  func persist() -> Bool {
    persistence.save(
      PersistedApplicationData(
        version: PersistedApplicationData.currentVersion,
        worlds: worlds,
        activeWorldID: activeWorldID
      ))
  }
}
