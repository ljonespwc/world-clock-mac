import XCTest

@testable import WorldClock

final class WeatherSelectionTests: XCTestCase {
  func testLiveModeSelectsCurrentWeather() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)

    let result = WeatherSelection.presentation(
      from: payload,
      mode: .live,
      selectedDate: now,
      now: now
    )

    XCTAssertEqual(result.state, .current)
    XCTAssertEqual(result.reading, payload.current)
  }

  func testExploringSelectsTheApplicableHourlyForecast() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)
    let selected = payload.hourly[2].date.addingTimeInterval(37 * 60)

    let result = WeatherSelection.presentation(
      from: payload,
      mode: .exploring,
      selectedDate: selected,
      now: now
    )

    XCTAssertEqual(result.state, .forecast)
    XCTAssertEqual(result.reading, payload.hourly[2])
  }

  func testHourlyAvailabilityIsStartInclusiveAndEndExclusive() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)
    let first = try! XCTUnwrap(payload.hourly.first)
    let last = try! XCTUnwrap(payload.hourly.last)

    XCTAssertEqual(WeatherSelection.applicableHour(at: first.date, in: payload.hourly), first)
    XCTAssertNil(
      WeatherSelection.applicableHour(
        at: first.date.addingTimeInterval(-0.001),
        in: payload.hourly
      )
    )
    XCTAssertEqual(
      WeatherSelection.applicableHour(
        at: last.date.addingTimeInterval(3_599.999),
        in: payload.hourly
      ),
      last
    )
    XCTAssertNil(
      WeatherSelection.applicableHour(
        at: last.date.addingTimeInterval(3_600),
        in: payload.hourly
      )
    )
  }

  func testPastAndFarFutureExplorationAreUnavailable() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)

    for selected in [now.addingTimeInterval(-86_400), now.addingTimeInterval(30 * 86_400)] {
      let result = WeatherSelection.presentation(
        from: payload,
        mode: .exploring,
        selectedDate: selected,
        now: now
      )
      XCTAssertEqual(result, .unavailable)
      XCTAssertNotEqual(result.reading, payload.current)
    }
  }

  func testExploredOutlookStartsAtTheSelectedHourAndLocalDay() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)
    let raw = WeatherOutlook(
      state: .available,
      current: payload.current,
      hourly: payload.hourly,
      daily: payload.daily,
      fetchedAt: payload.fetchedAt
    )
    let selectedHour = payload.hourly[2]
    let selectedDate = selectedHour.date.addingTimeInterval(20 * 60)
    let timeZone = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))

    let result = WeatherOutlookSelection.outlook(
      from: raw,
      mode: .exploring,
      selectedDate: selectedDate,
      timeZone: timeZone
    )

    XCTAssertEqual(result.current, selectedHour)
    XCTAssertEqual(result.hourly.first, selectedHour)
    XCTAssertTrue(result.hourly.allSatisfy { $0.date >= selectedHour.date })

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = timeZone
    let selectedDay = calendar.startOfDay(for: selectedDate)
    XCTAssertTrue(
      result.daily.allSatisfy { calendar.startOfDay(for: $0.date) >= selectedDay }
    )
  }

  func testExploredOutlookNeverFallsBackToLiveConditionsOutsideForecastRange() throws {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now)
    let raw = WeatherOutlook(
      state: .available,
      current: payload.current,
      hourly: payload.hourly,
      daily: payload.daily,
      fetchedAt: payload.fetchedAt
    )
    let timeZone = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))

    let result = WeatherOutlookSelection.outlook(
      from: raw,
      mode: .exploring,
      selectedDate: now.addingTimeInterval(30 * 86_400),
      timeZone: timeZone
    )

    XCTAssertEqual(result, .unavailable)
    XCTAssertNotEqual(result.current, payload.current)
  }

  func testExpiredCurrentAndHourlyDataRemainVisibleAsStale() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let payload = weatherPayload(now: now, isStale: true)

    XCTAssertEqual(
      WeatherSelection.presentation(
        from: payload,
        mode: .live,
        selectedDate: now,
        now: now
      ).state,
      .staleCurrent
    )
    XCTAssertEqual(
      WeatherSelection.presentation(
        from: payload,
        mode: .exploring,
        selectedDate: payload.hourly[1].date,
        now: now
      ).state,
      .staleForecast
    )
  }

  func testProviderExpirationWinsAndInvalidExpirationUsesCentralFallback() {
    let fetched = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = fetched.addingTimeInterval(12 * 60)

    XCTAssertEqual(WeatherFreshness.expiration(providerDate: provider, fetchedAt: fetched), provider)
    XCTAssertEqual(
      WeatherFreshness.expiration(providerDate: fetched, fetchedAt: fetched),
      fetched.addingTimeInterval(WeatherFreshness.fallbackLifetime)
    )
  }

  func testTemperatureFormattingRespectsExplicitAndSystemUnits() {
    let metric = WeatherTemperatureFormatter.string(
      celsius: 17,
      units: .metric,
      locale: Locale(identifier: "en_CA")
    )
    let imperial = WeatherTemperatureFormatter.string(
      celsius: 17,
      units: .imperial,
      locale: Locale(identifier: "en_US")
    )
    let systemUS = WeatherTemperatureFormatter.string(
      celsius: 17,
      units: .system,
      locale: Locale(identifier: "en_US")
    )
    let systemCanada = WeatherTemperatureFormatter.string(
      celsius: 17,
      units: .system,
      locale: Locale(identifier: "en_CA")
    )

    XCTAssertTrue(metric.contains("17"))
    XCTAssertTrue(metric.contains("°C"))
    XCTAssertTrue(imperial.contains("63"))
    XCTAssertTrue(imperial.contains("°F"))
    XCTAssertTrue(systemUS.contains("°F"))
    XCTAssertTrue(systemCanada.contains("°C"))
    XCTAssertFalse(metric.contains(" °"))
    XCTAssertFalse(metric.contains("\u{00A0}°"))
    XCTAssertFalse(metric.contains("\u{202F}°"))
    XCTAssertFalse(imperial.contains(" °"))
    XCTAssertFalse(imperial.contains("\u{00A0}°"))
    XCTAssertFalse(imperial.contains("\u{202F}°"))
  }

  func testAccessibilityDescriptionsNameEveryWeatherState() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let reading = weatherReading(date: now)
    let cases: [(WeatherPresentationState, String)] = [
      (.current, "Current weather"),
      (.forecast, "Hourly forecast"),
      (.staleCurrent, "Stale current weather"),
      (.staleForecast, "Stale hourly forecast"),
    ]

    for (state, expected) in cases {
      let description = WeatherCopy.accessibilityDescription(
        for: WeatherPresentation(state: state, reading: reading, fetchedAt: now),
        units: .metric,
        locale: Locale(identifier: "en_CA")
      )
      XCTAssertTrue(description.contains(expected))
      XCTAssertTrue(description.contains("17"))
      XCTAssertTrue(description.localizedCaseInsensitiveContains("cloud"))
    }
    XCTAssertEqual(
      WeatherCopy.accessibilityDescription(for: .unavailable, units: .metric),
      "Weather unavailable for this instant"
    )
  }

  func testRoutineStaleWeatherDoesNotCreateATransientSurfaceBanner() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let stale = WeatherPresentation(
      state: .staleCurrent,
      reading: weatherReading(date: now.addingTimeInterval(-7_200)),
      fetchedAt: now.addingTimeInterval(-7_200)
    )

    XCTAssertNil(
      WeatherCopy.surfaceStatusMessage(
        presentations: [stale],
        hasFailedRefresh: false,
        retryState: .idle,
        now: now
      )
    )
  }

  func testSurfaceBannerRemainsAvailableForActionableWeatherFailureAndRetry() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let stale = WeatherPresentation(
      state: .staleCurrent,
      reading: weatherReading(date: now.addingTimeInterval(-7_200)),
      fetchedAt: now.addingTimeInterval(-7_200)
    )

    let failed = WeatherCopy.surfaceStatusMessage(
      presentations: [stale],
      hasFailedRefresh: true,
      retryState: .failed,
      now: now
    )
    XCTAssertNotNil(failed)
    XCTAssertTrue(failed?.contains("Weather refresh failed") == true)

    XCTAssertEqual(
      WeatherCopy.surfaceStatusMessage(
        presentations: [stale],
        hasFailedRefresh: false,
        retryState: .refreshing,
        now: now
      ),
      "Updating weather for visible places. Times remain accurate."
    )
  }
}

final class WeatherCacheTests: XCTestCase {
  func testCurrentCacheSchemaCarriesDailyOutlookData() {
    XCTAssertEqual(WeatherCacheEnvelope.currentVersion, 2)
    let payload = weatherPayload(now: Date(timeIntervalSince1970: 1_800_000_000))
    XCTAssertFalse(payload.daily.isEmpty)
    XCTAssertNotNil(payload.dailyExpiresAt)
    XCTAssertTrue(payload.isValid)
  }

  func testCacheRoundTripPreservesWeatherAndAttribution() {
    let store = MemoryWeatherCacheStore()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let key = WeatherLocation(coordinates: testCoordinates).key
    let envelope = WeatherCacheEnvelope(
      version: WeatherCacheEnvelope.currentVersion,
      records: [WeatherCacheRecord(location: key, payload: weatherPayload(now: now))],
      attribution: testAttribution
    )

    let persistence = WeatherCachePersistence(store: store)
    XCTAssertTrue(persistence.save(envelope))
    XCTAssertEqual(persistence.restore(), envelope)
  }

  func testCorruptAndUnsupportedCachesRepairToEmptyVersionedData() throws {
    let corrupt = MemoryWeatherCacheStore(data: Data("not-json".utf8))
    XCTAssertEqual(WeatherCachePersistence(store: corrupt).restore(), .empty)
    XCTAssertNotNil(corrupt.data)

    let unsupported = MemoryWeatherCacheStore()
    unsupported.data = try JSONEncoder().encode(
      WeatherCacheEnvelope(version: 999, records: [], attribution: nil)
    )
    XCTAssertEqual(WeatherCachePersistence(store: unsupported).restore(), .empty)
    XCTAssertEqual(
      try JSONDecoder().decode(WeatherCacheEnvelope.self, from: XCTUnwrap(unsupported.data)).version,
      WeatherCacheEnvelope.currentVersion
    )
  }

  func testPartiallyInvalidCachePreservesValidRecordsAndRepairsStoredData() throws {
    let store = MemoryWeatherCacheStore()
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let validRecord = WeatherCacheRecord(
      location: WeatherLocation(coordinates: testCoordinates).key,
      payload: weatherPayload(now: now)
    )
    let validPayload = weatherPayload(now: now)
    let invalidRecord = WeatherCacheRecord(
      location: WeatherLocation(coordinates: testCoordinates).key,
      payload: CachedWeatherPayload(
        current: WeatherReading(
          date: now,
          temperatureCelsius: 17,
          conditionCode: "cloudy",
          conditionDescription: "",
          accessibilityDescription: "Cloudy",
          symbolName: "cloud.fill"
        ),
        currentExpiresAt: validPayload.currentExpiresAt,
        hourly: validPayload.hourly,
        hourlyExpiresAt: validPayload.hourlyExpiresAt,
        fetchedAt: validPayload.fetchedAt
      )
    )
    store.data = try JSONEncoder().encode(
      WeatherCacheEnvelope(
        version: WeatherCacheEnvelope.currentVersion,
        records: [invalidRecord, validRecord],
        attribution: nil
      )
    )

    let restored = WeatherCachePersistence(store: store).restore()

    XCTAssertEqual(restored.records, [validRecord])
    XCTAssertEqual(
      try JSONDecoder().decode(WeatherCacheEnvelope.self, from: XCTUnwrap(store.data)),
      restored
    )
  }
}

@MainActor
final class WeatherCoordinatorTests: XCTestCase {
  func testOutlookUsesCurrentHourlyAndDailyDataAndReportsStaleness() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let freshPayload = weatherPayload(now: now)
    let fresh = coordinatorWithCache(
      payload: freshPayload,
      provider: ControlledWeatherProvider(result: .success(freshPayload)),
      now: now
    ).outlook(for: testCoordinates, now: now)

    XCTAssertEqual(fresh.state, .available)
    XCTAssertEqual(fresh.current, freshPayload.current)
    XCTAssertEqual(fresh.hourly, freshPayload.hourly)
    XCTAssertEqual(fresh.daily, freshPayload.daily)

    let stalePayload = weatherPayload(now: now, isStale: true)
    let stale = coordinatorWithCache(
      payload: stalePayload,
      provider: ControlledWeatherProvider(result: .success(stalePayload)),
      now: now
    ).outlook(for: testCoordinates, now: now)
    XCTAssertEqual(stale.state, .stale)
  }

  func testFreshCacheSatisfiesTwoConsumersWithoutARequest() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .success(weatherPayload(now: now)))
    let coordinator = coordinatorWithCache(
      payload: weatherPayload(now: now),
      provider: provider,
      now: now
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await settle()

    XCTAssertEqual(provider.requestCount, 0)
    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: .live,
        selectedDate: now,
        now: now
      ).state,
      .current
    )
  }

  func testCompactAndExpandedConsumersDeduplicateOneMissingCacheRequest() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .success(weatherPayload(now: now)))
    let coordinator = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { provider.requestCount == 1 }

    XCTAssertEqual(provider.requestCount, 1)
  }

  func testMinuteLevelSelectedDateChangesUseTheExistingHourlyPayloadLocally() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .success(weatherPayload(now: now)))
    let coordinator = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    let location = WeatherLocation(coordinates: testCoordinates)
    let consumer = UUID()
    coordinator.activate(consumer: consumer, locations: [location], mode: .exploring)
    await eventually { provider.requestCount == 1 }

    for minute in 0..<60 {
      coordinator.refreshIfNeeded(locations: [location])
      let presentation = coordinator.presentation(
        for: testCoordinates,
        mode: .exploring,
        selectedDate: now.addingTimeInterval(Double(minute * 60)),
        now: now
      )
      XCTAssertEqual(presentation.state, .forecast)
    }
    await settle()
    XCTAssertEqual(provider.requestCount, 1)
  }

  func testExploringRefreshesAnExpiredDailyOutlook() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    var cached = weatherPayload(now: now)
    cached.dailyExpiresAt = now.addingTimeInterval(-60)
    let fresh = weatherPayload(now: now)
    let provider = ControlledWeatherProvider(result: .success(fresh))
    let coordinator = coordinatorWithCache(
      payload: cached,
      provider: provider,
      now: now
    )

    coordinator.activate(
      consumer: UUID(),
      locations: [WeatherLocation(coordinates: testCoordinates)],
      mode: .exploring
    )
    await eventually { provider.requestCount == 1 }

    XCTAssertEqual(provider.requestCount, 1)
  }

  func testFailedRefreshPreservesStaleCachedWeather() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .failure(TestWeatherError.offline))
    let coordinator = coordinatorWithCache(
      payload: weatherPayload(now: now, isStale: true),
      provider: provider,
      now: now
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { provider.requestCount == 1 }
    XCTAssertEqual(coordinator.retryState, .idle)

    coordinator.retryActive()
    XCTAssertEqual(coordinator.retryState, .refreshing)
    await eventually { provider.requestCount == 2 && coordinator.retryState == .failed }

    let result = coordinator.presentation(
      for: testCoordinates,
      mode: .live,
      selectedDate: now,
      now: now
    )
    XCTAssertEqual(result.state, .staleCurrent)
    XCTAssertNotNil(result.reading)
    XCTAssertTrue(coordinator.hasFailedRefresh(for: testCoordinates))
  }

  func testRetryShowsProgressImmediatelyAndSuppressesDuplicates() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(
      result: .success(weatherPayload(now: now)),
      delay: .seconds(60)
    )
    let coordinator = coordinatorWithCache(
      payload: weatherPayload(now: now, isStale: true),
      provider: provider,
      now: now
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { provider.requestCount == 1 }
    coordinator.retryActive()
    coordinator.retryActive()

    XCTAssertEqual(coordinator.retryState, .refreshing)
    XCTAssertEqual(provider.requestCount, 1)
    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: .live,
        selectedDate: now,
        now: now
      ).state,
      .staleCurrent
    )
  }

  func testMissingCacheAndFailedFetchBecomeUnavailable() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .failure(TestWeatherError.offline))
    let coordinator = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { coordinator.hasFailedRefresh(for: testCoordinates) }

    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: .live,
        selectedDate: now,
        now: now
      ),
      .unavailable
    )
  }

  func testRetryReplacesStaleFailureWithFreshWeather() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .failure(TestWeatherError.offline))
    let coordinator = coordinatorWithCache(
      payload: weatherPayload(now: now, isStale: true),
      provider: provider,
      now: now
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { coordinator.hasFailedRefresh(for: testCoordinates) }
    let freshPayload = weatherPayload(now: now)
    provider.result = .success(freshPayload)
    coordinator.retryActive()
    XCTAssertEqual(coordinator.retryState, .refreshing)
    await eventually {
      coordinator.presentation(
        for: testCoordinates,
        mode: .live,
        selectedDate: now,
        now: now
      ).state == .current
    }

    XCTAssertEqual(provider.requestCount, 2)
    XCTAssertFalse(coordinator.hasFailedRefresh(for: testCoordinates))
    XCTAssertEqual(coordinator.retryState, .idle)
    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: .live,
        selectedDate: now,
        now: now
      ).fetchedAt,
      freshPayload.fetchedAt
    )
  }

  func testChangingConsumerLocationsCancelsObsoleteWork() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(
      result: .success(weatherPayload(now: now)),
      delay: .seconds(60)
    )
    let coordinator = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    let consumer = UUID()
    let first = WeatherLocation(coordinates: testCoordinates)
    let second = WeatherLocation(
      coordinates: WorldCoordinates(latitude: 51.5074, longitude: -0.1278)
    )

    coordinator.activate(consumer: consumer, locations: [first], mode: .live)
    await eventually { provider.requestCount == 1 }
    coordinator.activate(consumer: consumer, locations: [second], mode: .live)
    await eventually { provider.cancellationCount == 1 && provider.requestCount == 2 }

    XCTAssertEqual(provider.cancellationCount, 1)
  }

  func testReturnToNowRestoresCurrentWeatherPresentation() {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(result: .success(weatherPayload(now: now)))
    let coordinator = coordinatorWithCache(
      payload: weatherPayload(now: now),
      provider: provider,
      now: now
    )
    let state = ApplicationState(
      persistence: WorldPersistence(store: TestWorldStore()),
      selectedDate: now,
      startsLiveClock: false,
      nowProvider: { now }
    )
    state.explore(now.addingTimeInterval(2 * 60 * 60))

    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: state.selectedInstantMode,
        selectedDate: state.selectedDate,
        now: now
      ).state,
      .forecast
    )

    state.returnToLive()
    XCTAssertEqual(
      coordinator.presentation(
        for: testCoordinates,
        mode: state.selectedInstantMode,
        selectedDate: state.selectedDate,
        now: now
      ).state,
      .current
    )
  }

  func testWeatherFailureDoesNotMutateClockDaylightSelectionOrGlobeInputs() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let state = ApplicationState(
      persistence: WorldPersistence(store: TestWorldStore()),
      selectedDate: now,
      startsLiveClock: false,
      nowProvider: { now }
    )
    let worldBefore = state.activeWorld
    let focusBefore = state.focusedPlace
    let dateBefore = state.selectedDate
    let provider = ControlledWeatherProvider(result: .failure(TestWeatherError.offline))
    let coordinator = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    let location = WeatherLocation(coordinates: testCoordinates)

    coordinator.activate(consumer: UUID(), locations: [location], mode: .live)
    await eventually { coordinator.hasFailedRefresh(for: testCoordinates) }

    XCTAssertEqual(state.activeWorld, worldBefore)
    XCTAssertEqual(state.focusedPlace, focusBefore)
    XCTAssertEqual(state.selectedDate, dateBefore)
    XCTAssertEqual(
      WorldTime.timeString(
        at: state.selectedDate,
        in: try! XCTUnwrap(worldBefore.homeEntry?.timeZone),
        clockFormat: .twentyFourHour
      ),
      WorldTime.timeString(
        at: dateBefore,
        in: try! XCTUnwrap(worldBefore.homeEntry?.timeZone),
        clockFormat: .twentyFourHour
      )
    )
    let globe = GlobeViewModel()
    globe.update(selectedDate: state.selectedDate, places: [])
    XCTAssertEqual(globe.selectedDate, dateBefore)
  }

  func testCoordinatorDoesNotRetainItselfAcrossAnInFlightRequest() async {
    let now = Date(timeIntervalSince1970: 1_800_000_000)
    let provider = ControlledWeatherProvider(
      result: .success(weatherPayload(now: now)),
      delay: .seconds(60)
    )
    var coordinator: WeatherCoordinator? = WeatherCoordinator(
      provider: provider,
      persistence: WeatherCachePersistence(store: MemoryWeatherCacheStore()),
      nowProvider: { now }
    )
    weak let releasedCoordinator = coordinator
    coordinator?.activate(
      consumer: UUID(),
      locations: [WeatherLocation(coordinates: testCoordinates)],
      mode: .live
    )

    await Task.yield()
    coordinator = nil
    for _ in 0..<10 where releasedCoordinator != nil {
      await Task.yield()
    }

    XCTAssertNil(releasedCoordinator)
  }

  private func coordinatorWithCache(
    payload: CachedWeatherPayload,
    provider: ControlledWeatherProvider,
    now: Date
  ) -> WeatherCoordinator {
    let store = MemoryWeatherCacheStore()
    let key = WeatherLocation(coordinates: testCoordinates).key
    let persistence = WeatherCachePersistence(store: store)
    XCTAssertTrue(
      persistence.save(
        WeatherCacheEnvelope(
          version: WeatherCacheEnvelope.currentVersion,
          records: [WeatherCacheRecord(location: key, payload: payload)],
          attribution: testAttribution
        )))
    return WeatherCoordinator(provider: provider, persistence: persistence, nowProvider: { now })
  }

  private func settle() async {
    try? await Task.sleep(for: .milliseconds(25))
  }

  private func eventually(
    _ condition: @escaping @MainActor () -> Bool,
    file: StaticString = #filePath,
    line: UInt = #line
  ) async {
    for _ in 0..<100 {
      if condition() { return }
      try? await Task.sleep(for: .milliseconds(5))
    }
    XCTFail("Condition did not become true", file: file, line: line)
  }
}

private let testCoordinates = WorldCoordinates(latitude: 49.2827, longitude: -123.1207)

private let testAttribution = WeatherAttributionInfo(
  serviceName: "Apple Weather",
  legalPageURL: URL(string: "https://weather.apple.com/legal-attribution.html")!,
  combinedMarkLightURL: URL(string: "https://weatherkit.apple.com/mark-light.svg")!,
  combinedMarkDarkURL: URL(string: "https://weatherkit.apple.com/mark-dark.svg")!
)

private func weatherReading(
  date: Date,
  temperature: Double = 17,
  code: String = "cloudy",
  symbol: String = "cloud.fill"
) -> WeatherReading {
  WeatherReading(
    date: date,
    temperatureCelsius: temperature,
    conditionCode: code,
    conditionDescription: "Cloudy",
    accessibilityDescription: "Cloudy",
    symbolName: symbol,
    apparentTemperatureCelsius: temperature - 1,
    precipitationChance: 0.25,
    humidity: 0.72,
    windSpeedKilometresPerHour: 18,
    windDirection: "SW",
    visibilityKilometres: 16,
    uvIndex: 3
  )
}

private func weatherPayload(now: Date, isStale: Bool = false) -> CachedWeatherPayload {
  let firstHour = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970 / 3_600) * 3_600)
  return CachedWeatherPayload(
    current: weatherReading(date: now),
    currentExpiresAt: now.addingTimeInterval(isStale ? -60 : 20 * 60),
    hourly: (0..<6).map {
      weatherReading(
        date: firstHour.addingTimeInterval(Double($0 * 3_600)),
        temperature: 17 + Double($0),
        code: $0.isMultiple(of: 2) ? "cloudy" : "rain",
        symbol: $0.isMultiple(of: 2) ? "cloud.fill" : "cloud.rain.fill"
      )
    },
    hourlyExpiresAt: now.addingTimeInterval(isStale ? -60 : 20 * 60),
    daily: (0..<7).map {
      WeatherDayReading(
        date: now.addingTimeInterval(Double($0 * 86_400)),
        lowTemperatureCelsius: 10 + Double($0),
        highTemperatureCelsius: 18 + Double($0),
        conditionCode: $0.isMultiple(of: 2) ? "cloudy" : "rain",
        conditionDescription: $0.isMultiple(of: 2) ? "Cloudy" : "Rain",
        accessibilityDescription: $0.isMultiple(of: 2) ? "Cloudy" : "Rain",
        symbolName: $0.isMultiple(of: 2) ? "cloud.fill" : "cloud.rain.fill",
        precipitationChance: $0.isMultiple(of: 2) ? 0.1 : 0.6
      )
    },
    dailyExpiresAt: now.addingTimeInterval(isStale ? -60 : 20 * 60),
    fetchedAt: now.addingTimeInterval(isStale ? -42 * 60 : -60)
  )
}

private enum TestWeatherError: Error {
  case offline
}

@MainActor
private final class ControlledWeatherProvider: WeatherProviding {
  var requestCount = 0
  var attributionCount = 0
  var cancellationCount = 0
  var result: Result<CachedWeatherPayload, Error>
  let delay: Duration?

  init(result: Result<CachedWeatherPayload, Error>, delay: Duration? = nil) {
    self.result = result
    self.delay = delay
  }

  func weather(for location: WeatherLocation) async throws -> CachedWeatherPayload {
    requestCount += 1
    if let delay {
      do {
        try await Task.sleep(for: delay)
      } catch is CancellationError {
        cancellationCount += 1
        throw CancellationError()
      }
    }
    return try result.get()
  }

  func attribution() async throws -> WeatherAttributionInfo {
    attributionCount += 1
    return testAttribution
  }
}

private final class MemoryWeatherCacheStore: WeatherCacheDataStore {
  var data: Data?

  init(data: Data? = nil) {
    self.data = data
  }

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private final class TestWorldStore: WorldDataStore {
  var data: Data?

  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}
