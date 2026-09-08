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

  func testResponsiveCompositionRecomposesRatherThanScalingOneCanvas() {
    XCTAssertEqual(
      AmbientLayoutDecision.resolve(width: 1_600, height: 900, usesAccessibilityTextSize: false),
      AmbientLayoutDecision(kind: .panorama, remotePlaceLimit: 5, usesHorizontalRemotePlaces: true)
    )
    XCTAssertEqual(
      AmbientLayoutDecision.resolve(width: 900, height: 620, usesAccessibilityTextSize: false).kind,
      .landscape
    )
    let accessibility = AmbientLayoutDecision.resolve(
      width: 900,
      height: 620,
      usesAccessibilityTextSize: true
    )
    XCTAssertEqual(accessibility.remotePlaceLimit, 2)
    XCTAssertFalse(accessibility.usesHorizontalRemotePlaces)
    XCTAssertEqual(
      AmbientLayoutDecision.resolve(width: 650, height: 430, usesAccessibilityTextSize: false).kind,
      .compact
    )
    let wideCompact = AmbientLayoutDecision.resolve(
      width: 1_600,
      height: 430,
      usesAccessibilityTextSize: false
    )
    XCTAssertEqual(wideCompact.kind, .compact)
    XCTAssertEqual(wideCompact.remotePlaceLimit, 5)
    XCTAssertTrue(wideCompact.usesHorizontalRemotePlaces)
  }

  func testEnvironmentalScenesUseOneStableLeadingHeroAnchorAcrossEveryPhase() {
    for phase in AmbientDaylightPhase.allCases {
      XCTAssertEqual(
        AmbientHeroPlacement.resolve(phase: phase, usesEnvironmentalScene: true),
        .leading
      )
    }

    XCTAssertEqual(
      AmbientHeroPlacement.resolve(phase: .day, usesEnvironmentalScene: false),
      .leading
    )
    XCTAssertEqual(
      AmbientHeroPlacement.resolve(phase: .twilight, usesEnvironmentalScene: false),
      .centered
    )
    XCTAssertEqual(
      AmbientHeroPlacement.resolve(phase: .night, usesEnvironmentalScene: false),
      .trailing
    )
  }

  func testHomeIdentityPrefersSavedLabelWithoutDuplicatingAnUnlabelledCity() {
    var labelled = vancouver
    labelled.personLabel = "Lance"
    XCTAssertEqual(
      AmbientHomeIdentity.resolve(entry: labelled, date: "Thursday, September 3"),
      AmbientHomeIdentity(
        primary: "Lance",
        secondary: "Vancouver · Thursday, September 3"
      )
    )
    XCTAssertEqual(
      AmbientHomeIdentity.resolve(entry: vancouver, date: "Thursday, September 3"),
      AmbientHomeIdentity(primary: "Vancouver", secondary: "Thursday, September 3")
    )
  }

  func testCelestialArtworkUsesPhaseSpecificAssetsAndResponsivePlacement() {
    let panorama = CGSize(width: 1_600, height: 900)
    let compact = CGSize(width: 640, height: 420)

    let day = AmbientCelestialPlacement.resolve(
      phase: .day,
      canvasSize: panorama,
      increasedContrast: false
    )
    XCTAssertEqual(day.asset, .sunCinematic)
    XCTAssertEqual(day.center.x, 1_536, accuracy: 0.001)
    XCTAssertEqual(day.center.y, 63, accuracy: 0.001)
    XCTAssertEqual(day.diameter, 832)
    XCTAssertEqual(day.opacity, 0.74)

    let twilight = AmbientCelestialPlacement.resolve(
      phase: .twilight,
      canvasSize: compact,
      increasedContrast: false
    )
    XCTAssertEqual(twilight.asset, .sunCinematic)
    XCTAssertEqual(twilight.diameter, 320)
    XCTAssertLessThan(twilight.center.y, compact.height * 0.5)

    let night = AmbientCelestialPlacement.resolve(
      phase: .night,
      canvasSize: panorama,
      increasedContrast: true
    )
    XCTAssertEqual(night.asset, .moonCinematic)
    XCTAssertEqual(night.center, CGPoint(x: 1_440, y: 108))
    XCTAssertEqual(night.diameter, 720)
    XCTAssertEqual(night.opacity, 0.98)

    let ultraWideNight = AmbientCelestialPlacement.resolve(
      phase: .night,
      canvasSize: CGSize(width: 3_840, height: 1_570),
      increasedContrast: false
    )
    XCTAssertEqual(ultraWideNight.center.x, 499.2, accuracy: 0.001)
    XCTAssertEqual(ultraWideNight.center.y, 266.9, accuracy: 0.001)
    XCTAssertEqual(ultraWideNight.diameter, 1_507.2, accuracy: 0.001)
    XCTAssertNotNil(AmbientCelestialAsset.sunCinematic.image())
    XCTAssertNotNil(AmbientCelestialAsset.moonCinematic.image())
  }

  func testDriftIsBoundedInfrequentAndEliminatedByReduceMotion() {
    for step in -100...100 {
      XCTAssertTrue(AmbientDrift.isWithinBounds(AmbientDrift.offset(step: step, reduceMotion: false)))
      XCTAssertEqual(AmbientDrift.offset(step: step, reduceMotion: true), .zero)
    }
    XCTAssertEqual(AmbientDrift.interval, .seconds(660))
    XCTAssertLessThanOrEqual(AmbientDrift.maximumOffset, 8)
  }

  func testLargestWindowGeometryUsesTheRestoredDisplayAndFallsBackFromOffscreenFrames() {
    let primary = NSRect(x: 0, y: 0, width: 1_440, height: 900)
    let secondary = NSRect(x: -1_920, y: 0, width: 1_920, height: 1_080)
    let restored = NSRect(x: -1_700, y: 100, width: 1_200, height: 760)
    let secondaryResult = AmbientWindowPositioning.largestFrame(
      restoredFrame: restored,
      visibleFrames: [primary, secondary],
      preferredVisibleFrame: primary
    )
    XCTAssertEqual(secondaryResult, secondary.insetBy(dx: 12, dy: 12))

    let disconnected = NSRect(x: 8_000, y: -4_000, width: 1_500, height: 900)
    let fallback = AmbientWindowPositioning.largestFrame(
      restoredFrame: disconnected,
      visibleFrames: [primary],
      preferredVisibleFrame: primary
    )
    XCTAssertEqual(fallback, primary.insetBy(dx: 12, dy: 12))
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
