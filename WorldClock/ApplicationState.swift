import Combine
import Foundation

enum SelectedInstantMode: Equatable, Sendable {
  case live
  case exploring
}

@MainActor
final class ApplicationState: ObservableObject {
  @Published private(set) var worlds: [World]
  @Published private(set) var activeWorldID: UUID
  @Published private(set) var selectedDate: Date
  @Published private(set) var selectedInstantMode: SelectedInstantMode

  private let persistence: WorldPersistence
  private let nowProvider: () -> Date
  private let liveClockEnabled: Bool
  private let liveClockInterval: Duration
  private var liveClockTask: Task<Void, Never>?

  var activeWorld: World {
    worlds.first { $0.id == activeWorldID } ?? PersistedApplicationData.seed.worlds[0]
  }

  init(
    persistence: WorldPersistence = WorldPersistence(),
    selectedDate: Date = Date(),
    selectedInstantMode: SelectedInstantMode = .live,
    startsLiveClock: Bool = true,
    liveClockInterval: Duration = .seconds(1),
    nowProvider: @escaping () -> Date = Date.init
  ) {
    self.persistence = persistence
    self.nowProvider = nowProvider
    liveClockEnabled = startsLiveClock
    self.liveClockInterval = liveClockInterval
    let restored = persistence.restore()
    worlds = restored.worlds
    activeWorldID = restored.activeWorldID
    self.selectedDate = selectedDate
    self.selectedInstantMode = selectedInstantMode
    if startsLiveClock {
      startLiveClock(every: liveClockInterval)
    }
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
      startLiveClock(every: liveClockInterval)
    }
  }

  private func startLiveClock(every interval: Duration) {
    guard liveClockTask == nil else { return }
    liveClockTask = Task { [weak self] in
      while !Task.isCancelled {
        do {
          try await Task.sleep(for: interval)
        } catch {
          return
        }
        self?.updateLiveInstant()
      }
    }
  }

  func replaceWorlds(_ worlds: [World], activeWorldID: UUID) -> Bool {
    let snapshot = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: worlds,
      activeWorldID: activeWorldID
    )
    guard persistence.save(snapshot) else { return false }
    self.worlds = worlds
    self.activeWorldID = activeWorldID
    return true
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
  func persist() -> Bool {
    persistence.save(
      PersistedApplicationData(
        version: PersistedApplicationData.currentVersion,
        worlds: worlds,
        activeWorldID: activeWorldID
      ))
  }
}
