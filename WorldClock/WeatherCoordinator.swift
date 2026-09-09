import Combine
import Foundation

enum WeatherRetryState: Equatable {
  case idle
  case refreshing
  case failed
}

@MainActor
final class WeatherCoordinator: ObservableObject {
  private struct ConsumerRegistration {
    let keys: Set<WeatherLocationKey>
    let mode: SelectedInstantMode
  }

  @Published private(set) var revision = 0
  @Published private(set) var attribution: WeatherAttributionInfo?
  @Published private(set) var retryState: WeatherRetryState = .idle

  private let provider: any WeatherProviding
  private let persistence: WeatherCachePersistence
  private let nowProvider: () -> Date
  private var payloads: [WeatherLocationKey: CachedWeatherPayload]
  private var failures: [WeatherLocationKey: Date] = [:]
  private var consumers: [UUID: ConsumerRegistration] = [:]
  private var requests: [WeatherLocationKey: Task<Void, Never>] = [:]
  private var attributionTask: Task<Void, Never>?
  private var retryKeys: Set<WeatherLocationKey> = []
  private var retryHadFailure = false

  init(
    provider: any WeatherProviding = LiveWeatherProvider(),
    persistence: WeatherCachePersistence = WeatherCachePersistence(),
    nowProvider: @escaping () -> Date = Date.init
  ) {
    self.provider = provider
    self.persistence = persistence
    self.nowProvider = nowProvider
    let restored = persistence.restore()
    payloads = Dictionary(
      restored.records.map { ($0.location, $0.payload) },
      uniquingKeysWith: { _, newest in newest }
    )
    attribution = restored.attribution
  }

  deinit {
    requests.values.forEach { $0.cancel() }
    attributionTask?.cancel()
  }

  func activate(
    consumer id: UUID,
    locations: [WeatherLocation],
    mode: SelectedInstantMode
  ) {
    consumers[id] = ConsumerRegistration(keys: Set(locations.map(\.key)), mode: mode)
    cancelObsoleteRequests()
    ensureAttribution()
    refreshIfNeeded(locations: locations)
  }

  func deactivate(consumer id: UUID) {
    consumers[id] = nil
    cancelObsoleteRequests()
    if consumers.isEmpty {
      attributionTask?.cancel()
      attributionTask = nil
    }
  }

  func refreshIfNeeded(locations: [WeatherLocation]) {
    let active = activeKeys
    for location in locations where active.contains(location.key) {
      startRequest(for: location, force: false)
    }
  }

  func retryActive() {
    guard retryState != .refreshing else { return }
    let keys = activeKeys
    guard !keys.isEmpty else { return }

    retryState = .refreshing
    retryKeys = keys
    retryHadFailure = false
    ensureAttribution(force: true)
    for key in keys {
      startRequest(for: WeatherLocation(coordinates: key.coordinates), force: true)
    }
  }

  /// Loads the provider's required legal attribution without activating a
  /// weather-reading consumer or starting location requests.
  func prepareAttribution() {
    ensureAttribution(allowsNoConsumers: true)
  }

  func presentation(
    for coordinates: WorldCoordinates,
    mode: SelectedInstantMode,
    selectedDate: Date,
    now: Date
  ) -> WeatherPresentation {
    let key = WeatherLocationKey(coordinates: coordinates)
    let presentation = WeatherSelection.presentation(
      from: payloads[key],
      mode: mode,
      selectedDate: selectedDate,
      now: now
    )
    if presentation.state == .unavailable, requests[key] != nil {
      return .loading
    }
    return presentation
  }

  func outlook(
    for coordinates: WorldCoordinates,
    now: Date
  ) -> WeatherOutlook {
    let key = WeatherLocationKey(coordinates: coordinates)
    guard let payload = payloads[key] else {
      return requests[key] == nil ? .unavailable : .loading
    }
    let dailyExpiration = payload.dailyExpiresAt ?? payload.hourlyExpiresAt
    let earliestExpiration = min(
      min(payload.currentExpiresAt, payload.hourlyExpiresAt),
      dailyExpiration
    )
    let state: WeatherOutlookState = earliestExpiration > now ? .available : .stale
    return WeatherOutlook(
      state: state,
      current: payload.current,
      hourly: payload.hourly,
      daily: payload.daily,
      fetchedAt: payload.fetchedAt
    )
  }

  func hasFailedRefresh(for coordinates: WorldCoordinates) -> Bool {
    failures[WeatherLocationKey(coordinates: coordinates)] != nil
  }

  private var activeKeys: Set<WeatherLocationKey> {
    consumers.values.reduce(into: Set<WeatherLocationKey>()) { result, registration in
      result.formUnion(registration.keys)
    }
  }

  private func startRequest(for location: WeatherLocation, force: Bool) {
    let key = location.key
    guard activeKeys.contains(key), requests[key] == nil else { return }
    if !force, !needsRefresh(for: key) { return }

    let provider = provider
    requests[key] = Task { @MainActor [weak self, provider, location, key] in
      do {
        let payload = try await provider.weather(for: location)
        guard !Task.isCancelled else {
          self?.finishRequest(for: key)
          return
        }
        self?.finishRequest(for: key, payload: payload)
      } catch is CancellationError {
        self?.finishRequest(for: key)
      } catch {
        self?.finishRequest(for: key, failedAt: Date())
      }
    }
  }

  private func needsRefresh(for key: WeatherLocationKey) -> Bool {
    guard let payload = payloads[key] else { return true }
    let now = nowProvider()
    return consumers.values.contains { registration in
      guard registration.keys.contains(key) else { return false }
      switch registration.mode {
      case .live:
        return payload.currentExpiresAt <= now
          || (payload.dailyExpiresAt ?? payload.hourlyExpiresAt) <= now
      case .exploring:
        return payload.hourlyExpiresAt <= now
          || (payload.dailyExpiresAt ?? payload.hourlyExpiresAt) <= now
      }
    }
  }

  private func finishRequest(
    for key: WeatherLocationKey,
    payload: CachedWeatherPayload? = nil,
    failedAt: Date? = nil
  ) {
    requests[key] = nil
    guard activeKeys.contains(key) else {
      settleRetry(for: key, failed: false)
      return
    }

    let requestFailed = failedAt != nil || (payload != nil && payload?.isValid != true)
    if let payload, payload.isValid {
      payloads[key] = payload
      failures[key] = nil
      if retryState == .failed, activeKeys.allSatisfy({ failures[$0] == nil }) {
        retryState = .idle
      }
      persistCache()
    } else if requestFailed {
      failures[key] = failedAt ?? nowProvider()
    }
    settleRetry(for: key, failed: requestFailed)
    revision &+= 1
  }

  private func settleRetry(for key: WeatherLocationKey, failed: Bool) {
    guard retryKeys.remove(key) != nil else { return }
    retryHadFailure = retryHadFailure || failed
    guard retryKeys.isEmpty else { return }
    retryState = retryHadFailure ? .failed : .idle
    retryHadFailure = false
  }

  private func ensureAttribution(force: Bool = false, allowsNoConsumers: Bool = false) {
    guard (allowsNoConsumers || !consumers.isEmpty), attributionTask == nil else { return }
    if attribution != nil, !force { return }

    let provider = provider
    attributionTask = Task { @MainActor [weak self, provider] in
      do {
        let value = try await provider.attribution()
        guard !Task.isCancelled else {
          self?.attributionTask = nil
          return
        }
        self?.attribution = value.isValid ? value : nil
        self?.attributionTask = nil
        self?.persistCache()
      } catch {
        self?.attributionTask = nil
      }
    }
  }

  private func cancelObsoleteRequests() {
    let active = activeKeys
    for (key, request) in requests where !active.contains(key) {
      request.cancel()
      requests[key] = nil
      settleRetry(for: key, failed: false)
    }
    for key in Array(retryKeys) where !active.contains(key) && requests[key] == nil {
      settleRetry(for: key, failed: false)
    }
  }

  private func persistCache() {
    let records = payloads.map { WeatherCacheRecord(location: $0.key, payload: $0.value) }
      .sorted {
        if $0.location.latitudeE4 == $1.location.latitudeE4 {
          return $0.location.longitudeE4 < $1.location.longitudeE4
        }
        return $0.location.latitudeE4 < $1.location.latitudeE4
      }
    _ = persistence.save(
      WeatherCacheEnvelope(
        version: WeatherCacheEnvelope.currentVersion,
        records: records,
        attribution: attribution
      ))
  }
}
