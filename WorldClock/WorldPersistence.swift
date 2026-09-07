import Foundation

protocol WorldDataStore {
  func loadData() throws -> Data?
  func saveData(_ data: Data) throws
}

struct UserDefaultsWorldDataStore: WorldDataStore {
  static let storageKey = "worldClock.persistedApplicationData.v1"

  var defaults: UserDefaults = .standard

  func loadData() throws -> Data? {
    defaults.data(forKey: Self.storageKey)
  }

  func saveData(_ data: Data) throws {
    defaults.set(data, forKey: Self.storageKey)
  }
}

struct WorldPersistence {
  private let store: any WorldDataStore
  private let encoder: JSONEncoder
  private let decoder: JSONDecoder

  init(store: any WorldDataStore = UserDefaultsWorldDataStore()) {
    self.store = store
    encoder = JSONEncoder()
    decoder = JSONDecoder()
  }

  func restoreForLaunch() -> WorldLaunchRestoration {
    do {
      guard let data = try store.loadData() else {
        return WorldLaunchRestoration(snapshot: .seed, requiresHomeConfirmation: true)
      }
      guard let restored = try? decoder.decode(PersistedApplicationData.self, from: data) else {
        return WorldLaunchRestoration(
          snapshot: repairWithSeed(),
          requiresHomeConfirmation: false
        )
      }
      if restored.isValid {
        return WorldLaunchRestoration(snapshot: restored, requiresHomeConfirmation: false)
      }
      return WorldLaunchRestoration(snapshot: repair(restored), requiresHomeConfirmation: false)
    } catch {
      return WorldLaunchRestoration(
        snapshot: repairWithSeed(),
        requiresHomeConfirmation: false
      )
    }
  }

  func restore() -> PersistedApplicationData {
    do {
      guard let data = try store.loadData() else { return repairWithSeed() }
      guard let restored = try? decoder.decode(PersistedApplicationData.self, from: data) else {
        return repairWithSeed()
      }
      if restored.isValid { return restored }
      return repair(restored)
    } catch {
      return repairWithSeed()
    }
  }

  @discardableResult
  func save(_ snapshot: PersistedApplicationData) -> Bool {
    guard snapshot.isValid else { return false }
    do {
      try store.saveData(try encoder.encode(snapshot))
      return true
    } catch {
      return false
    }
  }

  private func repairWithSeed() -> PersistedApplicationData {
    _ = save(.seed)
    return .seed
  }

  private func repair(_ snapshot: PersistedApplicationData) -> PersistedApplicationData {
    guard snapshot.version == PersistedApplicationData.currentVersion else {
      return repairWithSeed()
    }

    var seenIDs: Set<UUID> = []
    var validWorlds = snapshot.worlds.filter { world in
      world.isValid && seenIDs.insert(world.id).inserted
    }
    if !validWorlds.contains(where: { $0.id == PersistedApplicationData.personalWorldID }) {
      validWorlds.insert(PersistedApplicationData.seed.worlds[0], at: 0)
    }

    let validIDs = Set(validWorlds.map(\.id))
    let activeWorldID = validIDs.contains(snapshot.activeWorldID)
      ? snapshot.activeWorldID
      : PersistedApplicationData.personalWorldID
    let repaired = PersistedApplicationData(
      version: PersistedApplicationData.currentVersion,
      worlds: validWorlds,
      activeWorldID: activeWorldID
    )
    guard repaired.isValid else { return repairWithSeed() }
    _ = save(repaired)
    return repaired
  }
}

struct WorldLaunchRestoration: Equatable, Sendable {
  var snapshot: PersistedApplicationData
  var requiresHomeConfirmation: Bool
}
