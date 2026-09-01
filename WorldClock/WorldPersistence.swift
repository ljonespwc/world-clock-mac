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

  func restore() -> PersistedApplicationData {
    do {
      guard
        let data = try store.loadData(),
        let restored = try? decoder.decode(PersistedApplicationData.self, from: data),
        restored.isValid
      else {
        return repairWithSeed()
      }
      return restored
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
}
