import AppKit
import XCTest
@testable import WorldClock

final class AmbientDisplayTests: XCTestCase {
  private let vancouver = PersistedApplicationData.seed.worlds[0].homeEntry!
  private let utc = TimeZone(secondsFromGMT: 0)!

  func testDayTwilightAndNightClassificationAroundSunriseAndSunset() throws {
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z"))
    let day = SolarAlmanac.day(
      containing: date,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    let sunrise = try XCTUnwrap(day.sunrise)
    let sunset = try XCTUnwrap(day.sunset)

    XCTAssertEqual(phase(at: sunrise.addingTimeInterval(-30 * 60), day: day), .twilight)
    XCTAssertEqual(phase(at: sunrise.addingTimeInterval(30 * 60), day: day), .day)
    XCTAssertEqual(phase(at: sunset.addingTimeInterval(-30 * 60), day: day), .day)
    XCTAssertEqual(phase(at: sunset.addingTimeInterval(30 * 60), day: day), .twilight)
    XCTAssertEqual(phase(at: sunset.addingTimeInterval(90 * 60), day: day), .night)
  }

  func testSolarStatusUsesTitleCaseTransitionNamesAndWorldClockFormat() throws {
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z"))
    let snapshot = SolarAlmanac.snapshot(
      at: date,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )

    XCTAssertTrue(
      AmbientSolarCopy.visibleDescription(
        phase: .day,
        snapshot: snapshot,
        timeZone: timeZone,
        clockFormat: .twelveHour
      ).contains(
        "· Sunset \(WorldTime.timeString(at: try XCTUnwrap(snapshot.day.sunset), in: timeZone, clockFormat: .twelveHour))"
      )
    )
    let nightTwelveHour = AmbientSolarCopy.visibleDescription(
      phase: .night,
      snapshot: snapshot,
      timeZone: timeZone,
      clockFormat: .twelveHour
    )
    let nightTwentyFourHour = AmbientSolarCopy.visibleDescription(
      phase: .night,
      snapshot: snapshot,
      timeZone: timeZone,
      clockFormat: .twentyFourHour
    )
    let sunrise = try XCTUnwrap(snapshot.day.sunrise)
    XCTAssertTrue(
      nightTwelveHour.contains(
        "· Sunrise \(WorldTime.timeString(at: sunrise, in: timeZone, clockFormat: .twelveHour))"
      )
    )
    XCTAssertTrue(
      nightTwentyFourHour.contains(
        "· Sunrise \(WorldTime.timeString(at: sunrise, in: timeZone, clockFormat: .twentyFourHour))"
      )
    )
    XCTAssertTrue(nightTwelveHour.contains("AM") || nightTwelveHour.contains("PM"))
    XCTAssertFalse(nightTwentyFourHour.contains("AM"))
    XCTAssertFalse(nightTwentyFourHour.contains("PM"))
  }

  func testSolarStatusUsesHumanTwilightNames() throws {
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z"))
    let day = SolarAlmanac.day(
      containing: date,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    let sunrise = try XCTUnwrap(day.sunrise)
    let sunset = try XCTUnwrap(day.sunset)
    let dawnDate = sunrise.addingTimeInterval(-30 * 60)
    let duskDate = sunset.addingTimeInterval(30 * 60)

    let dawn = AmbientSolarCopy.visibleDescription(
      phase: .twilight,
      snapshot: SolarAlmanac.snapshot(
        at: dawnDate,
        coordinates: vancouver.coordinates,
        timeZone: timeZone
      ),
      timeZone: timeZone,
      clockFormat: .twelveHour
    )
    let dusk = AmbientSolarCopy.visibleDescription(
      phase: .twilight,
      snapshot: SolarAlmanac.snapshot(
        at: duskDate,
        coordinates: vancouver.coordinates,
        timeZone: timeZone
      ),
      timeZone: timeZone,
      clockFormat: .twelveHour
    )

    XCTAssertTrue(dawn.hasPrefix("Dawn · Sunrise "))
    XCTAssertTrue(dusk.hasPrefix("Dusk · Sunset "))
    XCTAssertFalse(dawn.contains("Civil twilight"))
    XCTAssertFalse(dusk.contains("Civil twilight"))
  }

  @MainActor
  func testPresentationDerivesFromCanonicalHomeAndSelectedInstant() throws {
    let selected = try XCTUnwrap(
      ISO8601DateFormatter().date(from: "2026-09-02T08:18:00Z")
    )
    let state = ApplicationState(
      persistence: WorldPersistence(store: AmbientWorldStore()),
      selectedDate: selected,
      selectedInstantMode: .exploring,
      startsLiveClock: false,
      nowProvider: { selected.addingTimeInterval(-3_600) }
    )
    let home = try XCTUnwrap(state.activeWorld.homeEntry)
    let timeZone = try XCTUnwrap(home.timeZone)
    let snapshot = SolarAlmanac.snapshot(
      at: state.selectedDate,
      coordinates: home.coordinates,
      timeZone: timeZone
    )

    XCTAssertEqual(state.selectedDate, selected)
    XCTAssertEqual(AmbientDaylightClassifier.phase(at: state.selectedDate, snapshot: snapshot), .night)
    XCTAssertEqual(state.selectedInstantMode, .exploring)
  }

  @MainActor
  func testReturnToNowRestoresTheSharedCanonicalInstant() throws {
    let now = try XCTUnwrap(
      ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z")
    )
    let explored = now.addingTimeInterval(15 * 60 * 60)
    let state = ApplicationState(
      persistence: WorldPersistence(store: AmbientWorldStore()),
      selectedDate: explored,
      selectedInstantMode: .exploring,
      startsLiveClock: false,
      nowProvider: { now }
    )
    let home = try XCTUnwrap(state.activeWorld.homeEntry)
    let timeZone = try XCTUnwrap(home.timeZone)

    XCTAssertEqual(state.selectedDate, explored)
    XCTAssertEqual(
      AmbientDaylightClassifier.phase(
        at: state.selectedDate,
        snapshot: SolarAlmanac.snapshot(
          at: state.selectedDate,
          coordinates: home.coordinates,
          timeZone: timeZone
        )
      ),
      .night
    )

    state.returnToLive()

    XCTAssertEqual(state.selectedInstantMode, .live)
    XCTAssertEqual(state.selectedDate, now)
    XCTAssertEqual(
      AmbientDaylightClassifier.phase(
        at: state.selectedDate,
        snapshot: SolarAlmanac.snapshot(
          at: state.selectedDate,
          coordinates: home.coordinates,
          timeZone: timeZone
        )
      ),
      .day
    )
  }

  func testWeatherCopyCoversLiveForecastStaleLoadingAndUnavailable() {
    let reading = WeatherReading(
      date: Date(timeIntervalSince1970: 100),
      temperatureCelsius: 17,
      conditionCode: "rain",
      conditionDescription: "Rain",
      accessibilityDescription: "Rain",
      symbolName: "cloud.rain.fill"
    )
    let current = WeatherPresentation(state: .current, reading: reading, fetchedAt: reading.date)
    let forecast = WeatherPresentation(state: .forecast, reading: reading, fetchedAt: reading.date)
    let stale = WeatherPresentation(state: .staleCurrent, reading: reading, fetchedAt: reading.date)
    let staleForecast = WeatherPresentation(
      state: .staleForecast,
      reading: reading,
      fetchedAt: reading.date
    )

    XCTAssertTrue(AmbientWeatherCopy.visibleDescription(for: current, units: .metric).contains("Rain"))
    XCTAssertTrue(AmbientWeatherCopy.visibleDescription(for: forecast, units: .metric).hasPrefix("Forecast"))
    XCTAssertEqual(AmbientWeatherCopy.visibleDescription(for: stale, units: .metric), "17°C · Rain")
    XCTAssertEqual(
      AmbientWeatherCopy.visibleDescription(for: staleForecast, units: .metric),
      "Forecast · 17°C · Rain"
    )
    XCTAssertEqual(AmbientWeatherCopy.visibleDescription(for: .loading, units: .metric), "Weather loading")
    XCTAssertTrue(AmbientWeatherCopy.visibleDescription(for: .unavailable, units: .metric).contains("time and daylight remain live"))
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: current, units: .metric),
      "17°C · Rain"
    )
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: forecast, units: .metric),
      "Forecast · 17°C · Rain"
    )
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: stale, units: .metric),
      "17°C · Rain"
    )
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: staleForecast, units: .metric),
      "Forecast · 17°C · Rain"
    )
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: .loading, units: .metric),
      "Weather loading"
    )
    XCTAssertEqual(
      AmbientWeatherCopy.remoteDescription(for: .unavailable, units: .metric),
      "Weather unavailable"
    )

    XCTAssertEqual(
      AmbientWeatherCopy.components(
        for: current,
        units: .metric,
        includesUnavailableContext: true
      ),
      AmbientWeatherCopy.Components(temperature: "17°C", detail: "Rain")
    )
    XCTAssertEqual(
      AmbientWeatherCopy.components(
        for: forecast,
        units: .metric,
        includesUnavailableContext: false
      ),
      AmbientWeatherCopy.Components(temperature: "17°C", detail: "Forecast · Rain")
    )
    XCTAssertEqual(
      AmbientWeatherCopy.components(
        for: stale,
        units: .metric,
        includesUnavailableContext: false
      ),
      AmbientWeatherCopy.Components(temperature: "17°C", detail: "Rain")
    )
    XCTAssertEqual(
      AmbientWeatherCopy.components(
        for: staleForecast,
        units: .metric,
        includesUnavailableContext: false
      ),
      AmbientWeatherCopy.Components(temperature: "17°C", detail: "Forecast · Rain")
    )
    XCTAssertEqual(
      AmbientWeatherCopy.components(
        for: .unavailable,
        units: .metric,
        includesUnavailableContext: false
      ),
      AmbientWeatherCopy.Components(temperature: nil, detail: "Weather unavailable")
    )
  }

  func testRemoteAccessibilityLabelIncludesWeatherAndDaylight() {
    let reading = WeatherReading(
      date: Date(timeIntervalSince1970: 100),
      temperatureCelsius: 17,
      conditionCode: "rain",
      conditionDescription: "Rain",
      accessibilityDescription: "Rain",
      symbolName: "cloud.rain.fill"
    )
    let weather = WeatherPresentation(state: .forecast, reading: reading, fetchedAt: reading.date)
    let label = AmbientAccessibility.remoteLabel(
      entry: vancouver,
      time: "10:18 AM",
      relativeDay: "Today",
      phase: .day,
      weather: weather,
      units: .metric
    )

    XCTAssertTrue(label.contains("Vancouver"))
    XCTAssertTrue(label.contains("10:18 AM"))
    XCTAssertTrue(label.contains("Today"))
    XCTAssertTrue(label.contains("Daylight"))
    XCTAssertTrue(label.contains("Hourly forecast"))
    XCTAssertTrue(label.contains("17°C"))
  }

  func testStripLayoutShowsSixPlacesAtNormalWidthAndRecomposesForSmallerWindows() {
    let fullLayout = LivingClockStripLayout.resolve(
      width: 1_200,
      usesAccessibilityTextSize: false
    )
    XCTAssertEqual(fullLayout.visiblePlaces, 6)
    XCTAssertEqual(fullLayout.horizontalInset, 36)
    XCTAssertEqual(fullLayout.cardHeight, 206)
    let cardTopInset = fullLayout.cardTopInset(in: 330)
    XCTAssertEqual(cardTopInset, 62)
    XCTAssertEqual(330 - cardTopInset - fullLayout.cardHeight, cardTopInset)
    XCTAssertEqual(
      LivingClockStripLayout.resolve(width: 1_000, usesAccessibilityTextSize: false).visiblePlaces,
      5
    )
    XCTAssertEqual(
      LivingClockStripLayout.resolve(width: 800, usesAccessibilityTextSize: false).visiblePlaces,
      4
    )
    let accessibility = LivingClockStripLayout.resolve(
      width: 1_200,
      usesAccessibilityTextSize: true
    )
    XCTAssertEqual(accessibility.visiblePlaces, 4)
    XCTAssertGreaterThan(accessibility.cardHeight, 218)
  }

  func testForecastTrayGrowsDownwardWithoutMovingTheLivingClockTopEdge() {
    let visible = NSRect(x: 0, y: 0, width: 1_920, height: 1_080)
    let collapsed = NSRect(x: 240, y: 738, width: 1_440, height: 330)
    let expanded = AmbientWindowPositioning.forecastTrayFrame(
      collapsedFrame: collapsed,
      visibleFrame: visible,
      isVisible: true
    )
    XCTAssertEqual(expanded.maxY, collapsed.maxY)
    XCTAssertEqual(expanded.width, collapsed.width)
    XCTAssertEqual(
      expanded.height,
      collapsed.height + AmbientWindowPositioning.forecastTrayHeight
    )

    let restored = AmbientWindowPositioning.forecastTrayFrame(
      collapsedFrame: collapsed,
      visibleFrame: visible,
      isVisible: false
    )
    XCTAssertEqual(restored, collapsed)
  }

  func testForecastTrayCapsToAShortScreensUsableHeightWithoutMovingItsTopEdge() {
    let visible = NSRect(x: 0, y: 0, width: 1_440, height: 900)
    let collapsed = NSRect(x: 120, y: 558, width: 1_200, height: 330)
    let expanded = AmbientWindowPositioning.forecastTrayFrame(
      collapsedFrame: collapsed,
      visibleFrame: visible,
      isVisible: true
    )

    XCTAssertEqual(expanded.maxY, collapsed.maxY)
    XCTAssertEqual(expanded.height, visible.height - 24)
    XCTAssertEqual(expanded.minY, 12)
  }

  func testCardDateLineCombinesCalendarRelationshipAndActualLocalDate() throws {
    let instant = try XCTUnwrap(
      ISO8601DateFormatter().date(from: "2026-09-08T23:30:00Z")
    )
    let vancouverTimeZone = try XCTUnwrap(TimeZone(identifier: "America/Vancouver"))
    let tokyoTimeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))

    XCTAssertEqual(
      LivingClockCardCopy.dateLine(
        at: instant,
        entryTimeZone: vancouverTimeZone,
        homeTimeZone: vancouverTimeZone
      ),
      "TODAY · SEP 8"
    )
    XCTAssertEqual(
      LivingClockCardCopy.dateLine(
        at: instant,
        entryTimeZone: tokyoTimeZone,
        homeTimeZone: vancouverTimeZone
      ),
      "TOMORROW · SEP 9"
    )
  }

  func testLivingClockAlwaysPutsHomeFirstInTheFixedRail() throws {
    var world = PersistedApplicationData.seed.worlds[0]
    let home = try XCTUnwrap(world.homeEntry)
    world.entries = world.entries.reversed().enumerated().map { index, entry in
      var reordered = entry
      reordered.order = index
      return reordered
    }

    XCTAssertEqual(LivingClockRotation.navigationEntries(in: world).first?.id, home.id)
  }

  func testLivingClockUsesATopAnchoredStripAndRepairsLegacyLargeFrames() {
    let primary = NSRect(x: 0, y: 0, width: 1_440, height: 900)
    let secondary = NSRect(x: -1_920, y: 0, width: 1_920, height: 1_080)
    let restored = NSRect(x: -1_700, y: 100, width: 1_200, height: 760)
    let secondaryResult = AmbientWindowPositioning.stripFrame(
      restoredFrame: restored,
      visibleFrames: [primary, secondary],
      preferredVisibleFrame: primary
    )
    XCTAssertEqual(secondaryResult.size, AmbientWindowPositioning.idealSize)
    XCTAssertEqual(secondaryResult.maxY, secondary.maxY - 12)
    XCTAssertLessThanOrEqual(secondaryResult.height, AmbientWindowPositioning.preferredMaximumHeight)

    let disconnected = NSRect(x: 8_000, y: -4_000, width: 1_500, height: 900)
    let fallback = AmbientWindowPositioning.stripFrame(
      restoredFrame: disconnected,
      visibleFrames: [primary],
      preferredVisibleFrame: primary
    )
    XCTAssertEqual(
      fallback.size,
      NSSize(width: primary.width - 24, height: AmbientWindowPositioning.idealSize.height)
    )
    XCTAssertEqual(fallback.midX, primary.midX)
    XCTAssertEqual(fallback.maxY, primary.maxY - 12)

    let validRestored = NSRect(x: 100, y: 100, width: 1_000, height: 320)
    XCTAssertEqual(
      AmbientWindowPositioning.stripFrame(
        restoredFrame: validRestored,
        visibleFrames: [primary],
        preferredVisibleFrame: primary
      ),
      NSRect(
        x: validRestored.minX,
        y: validRestored.minY,
        width: validRestored.width,
        height: AmbientWindowPositioning.preferredMinimumSize.height
      )
    )
  }

  @MainActor
  func testAmbientWindowIsReusedAndClosingDoesNotTerminatePresentationOwner() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: AmbientWorldStore()),
      startsLiveClock: false
    )
    let weather = WeatherCoordinator(
      provider: AmbientNoopWeatherProvider(),
      persistence: WeatherCachePersistence(store: AmbientWeatherStore())
    )
    let preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: AmbientInteractionStore())
    )
    let coordinator = NativePresentationCoordinator(
      applicationState: state,
      weatherCoordinator: weather,
      preferences: preferences
    )

    coordinator.showAmbientWindow()
    let first = coordinator.ambientWindowIdentity
    coordinator.showAmbientWindow()
    XCTAssertNotNil(first)
    XCTAssertEqual(coordinator.ambientWindowIdentity, first)
  }

  @MainActor
  func testDockReopenShowsAndReusesTheMainWindow() {
    let state = ApplicationState(
      persistence: WorldPersistence(store: AmbientWorldStore()),
      startsLiveClock: false
    )
    let weather = WeatherCoordinator(
      provider: AmbientNoopWeatherProvider(),
      persistence: WeatherCachePersistence(store: AmbientWeatherStore())
    )
    let preferences = NativeInteractionPreferences(
      persistence: NativeInteractionPreferencesPersistence(store: AmbientInteractionStore())
    )
    let coordinator = NativePresentationCoordinator(
      applicationState: state,
      weatherCoordinator: weather,
      preferences: preferences
    )

    coordinator.handleApplicationReopen()
    let first = coordinator.expandedWindowIdentity
    XCTAssertNotNil(first)
    XCTAssertTrue(coordinator.isExpandedWindowVisible)

    coordinator.handleApplicationReopen()
    XCTAssertEqual(coordinator.expandedWindowIdentity, first)
  }

  func testAccessibilityHomeLabelIncludesOrderedMeaningfulState() throws {
    let selected = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-09-01T17:18:00Z"))
    let timeZone = try XCTUnwrap(vancouver.timeZone)
    let solar = SolarAlmanac.snapshot(
      at: selected,
      coordinates: vancouver.coordinates,
      timeZone: timeZone
    )
    let label = AmbientAccessibility.homeLabel(
      entry: vancouver,
      selectedDate: selected,
      clockFormat: .twelveHour,
      phase: .day,
      solar: solar,
      weather: .unavailable,
      units: .metric,
      mode: .exploring,
      distanceFromNow: "2 hours from now"
    )
    XCTAssertTrue(label.hasPrefix("Home, Vancouver"))
    XCTAssertTrue(label.contains("Exploring"))
    XCTAssertTrue(label.contains("Daylight"))
    XCTAssertTrue(label.contains("Weather unavailable"))
  }

  #if DEBUG
  @MainActor
  func testReviewFixturesRequireExactExplicitDebugArgument() {
    XCTAssertNil(AmbientReviewConfiguration.scenario(arguments: []))
    XCTAssertNil(AmbientReviewConfiguration.scenario(arguments: ["-MeridianAmbientReview"]))
    XCTAssertNil(AmbientReviewConfiguration.scenario(arguments: ["-MeridianAmbientReview", "invalid"]))
    XCTAssertEqual(
      AmbientReviewConfiguration.scenario(arguments: ["-MeridianAmbientReview", "night"]),
      .night
    )
    XCTAssertNil(AmbientReviewConfiguration.scene(arguments: []))
    XCTAssertNil(
      AmbientReviewConfiguration.scene(
        arguments: ["-MeridianLivingClockScene", "not-a-scene"]
      )
    )
    XCTAssertEqual(
      AmbientReviewConfiguration.scene(
        arguments: ["-MeridianLivingClockScene", "night-ice-wintry"]
      ),
      LivingClockScene(phase: .night, family: .iceWintry)
    )
    let accessibility = AmbientReviewConfiguration(
      arguments: [
        "-MeridianAmbientReview", "accessibility",
        "-MeridianLivingClockScene", "day-clear",
      ]
    )
    XCTAssertEqual(
      accessibility?.overrides,
      AmbientReviewOverrides(
        reduceMotion: true,
        increasedContrast: true,
        accessibilityText: true,
        scene: LivingClockScene(phase: .day, family: .clear)
      )
    )
  }
  #endif

  private func phase(at date: Date, day: SolarDay) -> AmbientDaylightPhase {
    let snapshot = SolarAlmanac.snapshot(
      at: date,
      coordinates: vancouver.coordinates,
      timeZone: vancouver.timeZone ?? utc,
      day: day
    )
    return AmbientDaylightClassifier.phase(at: date, snapshot: snapshot)
  }
}

private final class AmbientWorldStore: WorldDataStore {
  private var data = try? JSONEncoder().encode(PersistedApplicationData.seed)
  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private final class AmbientWeatherStore: WeatherCacheDataStore {
  private var data: Data?
  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

private final class AmbientInteractionStore: NativeInteractionDataStore {
  private var data: Data?
  func loadData() throws -> Data? { data }
  func saveData(_ data: Data) throws { self.data = data }
}

@MainActor
private struct AmbientNoopWeatherProvider: WeatherProviding {
  func weather(for location: WeatherLocation) async throws -> CachedWeatherPayload {
    throw CancellationError()
  }

  func attribution() async throws -> WeatherAttributionInfo {
    throw CancellationError()
  }
}
