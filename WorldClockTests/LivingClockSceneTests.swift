import XCTest
@testable import WorldClock

final class LivingClockSceneTests: XCTestCase {
  func testAllWeatherKitConditionsMapToTheTenApprovedFamilies() {
    let expected: [LivingClockWeatherFamily: [String]] = [
      .clear: ["clear", "mostlyClear"],
      .partialCloud: ["partlyCloudy"],
      .overcast: ["cloudy", "mostlyCloudy"],
      .lowVisibility: ["blowingDust", "foggy", "haze", "smoky"],
      .wind: ["breezy", "windy"],
      .rain: ["drizzle", "heavyRain", "rain", "sunShowers"],
      .storm: [
        "hail", "hurricane", "isolatedThunderstorms", "scatteredThunderstorms",
        "strongStorms", "thunderstorms", "tropicalStorm",
      ],
      .snow: ["blizzard", "blowingSnow", "flurries", "heavySnow", "snow", "sunFlurries"],
      .iceWintry: ["freezingDrizzle", "freezingRain", "frigid", "sleet", "wintryMix"],
      .extremeHeat: ["hot"],
    ]

    XCTAssertEqual(expected.values.flatMap { $0 }.count, 34)
    for (family, codes) in expected {
      for code in codes {
        XCTAssertEqual(LivingClockWeatherFamily(conditionCode: code), family, code)
      }
    }
    XCTAssertNil(LivingClockWeatherFamily(conditionCode: "futureWeather"))
  }

  func testCatalogueContainsEveryPhaseAndFamilyExactlyOnce() {
    let scenes = LivingClockScene.allScenes
    XCTAssertEqual(scenes.count, 30)
    XCTAssertEqual(Set(scenes).count, 30)

    for phase in AmbientDaylightPhase.allCases {
      XCTAssertEqual(scenes.filter { $0.phase == phase }.count, 10)
    }
    for family in LivingClockWeatherFamily.allCases {
      XCTAssertEqual(scenes.filter { $0.family == family }.count, 3)
    }
  }

  func testForegroundTonePreservesBrightDayScenesWithoutAFullCanvasScrim() {
    for family in LivingClockWeatherFamily.allCases {
      XCTAssertEqual(
        LivingClockScene(phase: .day, family: family).foregroundTone,
        .dark
      )
      XCTAssertEqual(
        LivingClockScene(phase: .twilight, family: family).foregroundTone,
        .light
      )
      XCTAssertEqual(
        LivingClockScene(phase: .night, family: family).foregroundTone,
        .light
      )
    }
  }

  func testEveryCatalogueResourceLoadsFromTheApplicationBundle() {
    for scene in LivingClockScene.allScenes {
      XCTAssertNotNil(scene.image(), scene.resourceName)
    }
  }

  func testSceneSelectionUsesReadingForCurrentForecastAndStaleWeather() {
    let reading = WeatherReading(
      date: Date(timeIntervalSince1970: 100),
      temperatureCelsius: 19,
      conditionCode: "freezingRain",
      conditionDescription: "Freezing Rain",
      accessibilityDescription: "Freezing rain",
      symbolName: "cloud.sleet.fill"
    )

    for state: WeatherPresentationState in [.current, .forecast, .staleCurrent, .staleForecast] {
      let presentation = WeatherPresentation(state: state, reading: reading, fetchedAt: reading.date)
      XCTAssertEqual(
        LivingClockSceneSelection.resolve(phase: .twilight, weather: presentation),
        LivingClockScene(phase: .twilight, family: .iceWintry)
      )
    }
  }

  func testUnavailableAndUnknownWeatherKeepTheNeutralPhaseBackground() {
    XCTAssertNil(LivingClockSceneSelection.resolve(phase: .day, weather: .unavailable))
    XCTAssertNil(LivingClockSceneSelection.resolve(phase: .night, weather: .loading))

    let reading = WeatherReading(
      date: Date(timeIntervalSince1970: 100),
      temperatureCelsius: 19,
      conditionCode: "futureWeather",
      conditionDescription: "Future Weather",
      accessibilityDescription: "Future weather",
      symbolName: "questionmark"
    )
    XCTAssertNil(
      LivingClockSceneSelection.resolve(
        phase: .twilight,
        weather: WeatherPresentation(state: .current, reading: reading, fetchedAt: reading.date)
      )
    )
  }

  func testRotationStartsAtHomeAndAdvancesInSavedOrder() throws {
    let world = PersistedApplicationData.seed.worlds[0]
    let entries = world.orderedEntries

    XCTAssertEqual(LivingClockRotation.interval, .seconds(60))
    XCTAssertEqual(LivingClockRotation.transitionDuration, 1.2)
    XCTAssertEqual(
      LivingClockRotation.featuredEntry(in: world, selectedEntryID: nil)?.id,
      world.homeEntryID
    )
    XCTAssertEqual(
      LivingClockRotation.nextEntryID(after: entries[0].id, in: world),
      entries[1].id
    )
    XCTAssertEqual(
      LivingClockRotation.nextEntryID(after: entries.last?.id, in: world),
      entries[0].id
    )
  }

  func testNavigationPlacesPreserveSavedOrderAndKeepTheFeatureInItsSlot() throws {
    let world = PersistedApplicationData.seed.worlds[0]
    let featured = try XCTUnwrap(world.orderedEntries.dropFirst(2).first)
    let navigation = LivingClockRotation.navigationEntries(in: world)

    XCTAssertEqual(navigation.map(\.id), world.orderedEntries.map(\.id))
    XCTAssertEqual(
      navigation.firstIndex(where: { $0.id == featured.id }),
      world.orderedEntries.firstIndex(where: { $0.id == featured.id })
    )
  }

  func testSceneIdentifierRoundTripsHyphenatedFamilies() {
    let scene = LivingClockScene(phase: .night, family: .lowVisibility)
    XCTAssertEqual(scene.identifier, "night-low-visibility")
    XCTAssertEqual(LivingClockScene(identifier: scene.identifier), scene)
    XCTAssertNil(LivingClockScene(identifier: "night-future-weather"))
  }
}
