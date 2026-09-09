import Foundation

protocol WeatherCacheDataStore {
  func loadData() throws -> Data?
  func saveData(_ data: Data) throws
}

struct FileWeatherCacheDataStore: WeatherCacheDataStore {
  private let fileURL: URL

  init(fileManager: FileManager = .default) {
    let baseURL = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    fileURL = baseURL
      .appendingPathComponent("Meridian", isDirectory: true)
      .appendingPathComponent("weather-cache-v1.json", isDirectory: false)
  }

  func loadData() throws -> Data? {
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
    return try Data(contentsOf: fileURL)
  }

  func saveData(_ data: Data) throws {
    try FileManager.default.createDirectory(
      at: fileURL.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try data.write(to: fileURL, options: .atomic)
  }
}

struct WeatherCacheRecord: Codable, Equatable, Sendable {
  let location: WeatherLocationKey
  let payload: CachedWeatherPayload

  var isValid: Bool {
    location.isValid && payload.isValid
  }
}

struct WeatherCacheEnvelope: Codable, Equatable, Sendable {
  static let currentVersion = 2

  let version: Int
  let records: [WeatherCacheRecord]
  let attribution: WeatherAttributionInfo?

  static let empty = WeatherCacheEnvelope(
    version: currentVersion,
    records: [],
    attribution: nil
  )
}

struct WeatherCachePersistence {
  private let store: any WeatherCacheDataStore
  private let encoder = JSONEncoder()
  private let decoder = JSONDecoder()

  init(store: any WeatherCacheDataStore = FileWeatherCacheDataStore()) {
    self.store = store
  }

  func restore() -> WeatherCacheEnvelope {
    do {
      guard
        let data = try store.loadData(),
        let decoded = try? decoder.decode(WeatherCacheEnvelope.self, from: data),
        decoded.version == WeatherCacheEnvelope.currentVersion
      else {
        return repairWithEmptyCache()
      }

      let uniqueRecords = Dictionary(
        decoded.records.filter(\.isValid).map { ($0.location, $0) },
        uniquingKeysWith: { _, newest in newest }
      )
      let repaired = WeatherCacheEnvelope(
        version: WeatherCacheEnvelope.currentVersion,
        records: uniqueRecords.values.sorted {
          if $0.location.latitudeE4 == $1.location.latitudeE4 {
            return $0.location.longitudeE4 < $1.location.longitudeE4
          }
          return $0.location.latitudeE4 < $1.location.latitudeE4
        },
        attribution: decoded.attribution?.isValid == true ? decoded.attribution : nil
      )
      if repaired != decoded {
        _ = save(repaired)
      }
      return repaired
    } catch {
      return repairWithEmptyCache()
    }
  }

  @discardableResult
  func save(_ envelope: WeatherCacheEnvelope) -> Bool {
    guard envelope.version == WeatherCacheEnvelope.currentVersion else { return false }
    do {
      try store.saveData(try encoder.encode(envelope))
      return true
    } catch {
      return false
    }
  }

  private func repairWithEmptyCache() -> WeatherCacheEnvelope {
    _ = save(.empty)
    return .empty
  }
}
