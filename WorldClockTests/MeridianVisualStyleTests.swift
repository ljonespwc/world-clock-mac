import XCTest

@testable import WorldClock

@MainActor
final class MeridianVisualStyleTests: XCTestCase {
  func testAcceptedClockTreatmentRemainsExplicit() {
    XCTAssertEqual(MeridianVisualStyle.clockFontName, "Rajdhani-Light")
    XCTAssertEqual(MeridianVisualStyle.clockPeriodSpacing, 2)
  }

  func testAcceptedSurfaceComponentsRemainSharedAcrossRenderingLayers() {
    XCTAssertEqual(MeridianVisualStyle.surfaceRed, 0.018)
    XCTAssertEqual(MeridianVisualStyle.surfaceGreen, 0.026)
    XCTAssertEqual(MeridianVisualStyle.surfaceBlue, 0.034)
  }

  func testWorldSelectorUsesASeparateProminentControlHeight() {
    XCTAssertEqual(MeridianNavigationStyle.height, 34)
    XCTAssertEqual(MeridianNavigationStyle.worldMenuHeight, 42)
    XCTAssertEqual(MeridianNavigationStyle.compactWorldLabelWidth, 205)
    XCTAssertEqual(MeridianNavigationStyle.expandedWorldLabelWidth, 265)
    XCTAssertEqual(CompactPanelStyle.headerHeight, 52)
  }

  func testExpandedPlacesGeometryRemainsStable() {
    XCTAssertEqual(ExpandedPlacesStyle.heroHeight, 256)
    XCTAssertEqual(ExpandedPlacesStyle.accessibilityHeroHeight, 360)
    XCTAssertEqual(ExpandedPlacesStyle.horizontalInset, 42)
    XCTAssertEqual(ExpandedPlacesStyle.rowVerticalInset, 13)
    XCTAssertEqual(ExpandedPlacesStyle.rulerVerticalInset, 6)
  }

  func testGlobeDetailsCenterWhenTheyFitAndRetainScrollableInsetsWhenTheyDoNot() {
    XCTAssertEqual(GlobeDetailLayout.contentInset, 30)
    XCTAssertEqual(GlobeDetailLayout.minimumContentHeight(for: 900), 840)
    XCTAssertEqual(GlobeDetailLayout.minimumContentHeight(for: 40), 0)
  }

  func testCompactPanelPrefersFiveRowsAndFallsBackToFour() {
    XCTAssertEqual(CompactPanelStyle.width, 460)
    XCTAssertEqual(CompactPanelStyle.preferredVisibleRows, 5)
    XCTAssertEqual(CompactPanelStyle.fallbackVisibleRows, 4)
    XCTAssertEqual(
      CompactPanelStyle.visibleRowLimit(
        preferredPanelHeight: 887,
        availablePanelHeight: 887
      ),
      5
    )
    XCTAssertEqual(
      CompactPanelStyle.visibleRowLimit(
        preferredPanelHeight: 887,
        availablePanelHeight: 886
      ),
      4
    )
    XCTAssertEqual(CompactPanelStyle.rowsHeight(entryCount: 0, visibleRowLimit: 5), 0)
    XCTAssertEqual(CompactPanelStyle.standardRowHeight, 128)
    XCTAssertEqual(CompactPanelStyle.placeColumnWidth, 160)
    XCTAssertEqual(CompactPanelStyle.rowsHeight(entryCount: 1, visibleRowLimit: 5), 129)
    XCTAssertEqual(CompactPanelStyle.rowsHeight(entryCount: 4, visibleRowLimit: 5), 516)
    XCTAssertEqual(CompactPanelStyle.rowsHeight(entryCount: 8, visibleRowLimit: 5), 645)
    XCTAssertEqual(CompactPanelStyle.rowsHeight(entryCount: 8, visibleRowLimit: 4), 516)
  }

  func testFindPlaceGeometryKeepsSearchAndResultsComfortable() {
    XCTAssertEqual(PlaceSearchStyle.minimumWidth, 680)
    XCTAssertEqual(PlaceSearchStyle.idealWidth, 760)
    XCTAssertEqual(PlaceSearchStyle.minimumHeight, 520)
    XCTAssertEqual(PlaceSearchStyle.idealHeight, 620)
    XCTAssertEqual(PlaceSearchStyle.resultRowHeight, 76)
  }

  func testEditPlacesGeometryKeepsRowsAndActionsLegible() {
    XCTAssertEqual(PlaceManagementStyle.minimumWidth, 720)
    XCTAssertEqual(PlaceManagementStyle.idealWidth, 820)
    XCTAssertEqual(PlaceManagementStyle.minimumHeight, 560)
    XCTAssertEqual(PlaceManagementStyle.idealHeight, 680)
    XCTAssertEqual(PlaceManagementStyle.rowHeight, 74)
    XCTAssertEqual(PlaceManagementStyle.accessibilityRowHeight, 104)
    XCTAssertEqual(PlaceManagementStyle.homeActionWidth, 112)
  }

  func testWorldManagementGeometryKeepsRowsAndActionsLegible() {
    XCTAssertEqual(WorldManagementStyle.minimumWidth, 720)
    XCTAssertEqual(WorldManagementStyle.idealWidth, 820)
    XCTAssertEqual(WorldManagementStyle.minimumHeight, 560)
    XCTAssertEqual(WorldManagementStyle.idealHeight, 640)
    XCTAssertEqual(WorldManagementStyle.rowHeight, 82)
    XCTAssertEqual(WorldManagementStyle.accessibilityRowHeight, 116)
    XCTAssertEqual(WorldManagementStyle.editorWidth, 500)
  }

  func testWorldManagementGuidesNewWorldsIntoExistingPlaceFlow() {
    XCTAssertEqual(WorldManagementStyle.placesActionTitle(entryCount: 0), "Add Places")
    XCTAssertEqual(WorldManagementStyle.placesActionTitle(entryCount: 1), "Add Places")
    XCTAssertEqual(WorldManagementStyle.placesActionTitle(entryCount: 2), "Edit Places")
    XCTAssertEqual(WorldManagementStyle.placesActionTitle(entryCount: 9), "Edit Places")
  }

  func testWorldImportGeometryKeepsPreviewAndTrustDetailsLegible() {
    XCTAssertEqual(WorldImportStyle.minimumWidth, 720)
    XCTAssertEqual(WorldImportStyle.idealWidth, 820)
    XCTAssertEqual(WorldImportStyle.minimumHeight, 560)
    XCTAssertEqual(WorldImportStyle.idealHeight, 660)
    XCTAssertEqual(WorldImportStyle.rowHeight, 70)
    XCTAssertEqual(WorldImportStyle.accessibilityRowHeight, 104)
  }

  func testWorldImportOmitsRedundantLabelsButKeepsDistinctContext() {
    XCTAssertEqual(
      WorldImportStyle.supplementaryLabel(
        displayName: "Lance",
        personLabel: "lance",
        placeLabel: nil,
        city: "Vancouver"
      ),
      ""
    )
    XCTAssertEqual(
      WorldImportStyle.supplementaryLabel(
        displayName: "Mum",
        personLabel: "Mum",
        placeLabel: "London",
        city: "London"
      ),
      ""
    )
    XCTAssertEqual(
      WorldImportStyle.supplementaryLabel(
        displayName: "Family",
        personLabel: "Maya",
        placeLabel: "Beach House",
        city: "Honolulu"
      ),
      "Person: Maya · Place: Beach House"
    )
  }

  func testWorldImportUsesFamiliarSeasonAwareTimeZoneAbbreviations() throws {
    let summer = try XCTUnwrap(
      Calendar(identifier: .gregorian).date(
        from: DateComponents(timeZone: TimeZone(secondsFromGMT: 0), year: 2026, month: 7, day: 1)
      )
    )
    XCTAssertEqual(
      WorldImportStyle.placeContext(
        city: "Vancouver",
        timeZoneIdentifier: "America/Vancouver",
        at: summer
      ),
      "Vancouver · PDT"
    )
    XCTAssertEqual(
      WorldImportStyle.placeContext(
        city: "London",
        timeZoneIdentifier: "Europe/London",
        at: summer
      ),
      "London · BST"
    )
    XCTAssertEqual(
      WorldImportStyle.placeContext(
        city: "Tokyo",
        timeZoneIdentifier: "Asia/Tokyo",
        at: summer
      ),
      "Tokyo · JST"
    )
  }

  func testWorldShareGeometryKeepsDisclosureAndLinkActionsVisible() {
    XCTAssertEqual(WorldShareStyle.minimumWidth, 680)
    XCTAssertEqual(WorldShareStyle.idealWidth, 760)
    XCTAssertEqual(WorldShareStyle.minimumHeight, 560)
    XCTAssertEqual(WorldShareStyle.idealHeight, 620)
    XCTAssertEqual(WorldShareStyle.maximumPreviewEntries, 6)
  }

  func testWorldSharePickerDelegateReportsPickerDismissal() {
    var dismissalCount = 0
    let delegate = WorldSharePickerDelegate { dismissalCount += 1 }

    delegate.notifyDismissal()

    XCTAssertEqual(dismissalCount, 1)
  }

  func testSettingsAboutGeometryAndLegalDestinationRemainExplicit() {
    XCTAssertEqual(SettingsAboutStyle.minimumWidth, 620)
    XCTAssertEqual(SettingsAboutStyle.idealWidth, 680)
    XCTAssertEqual(SettingsAboutStyle.minimumHeight, 540)
    XCTAssertEqual(SettingsAboutStyle.idealHeight, 640)
    XCTAssertEqual(
      SettingsAboutStyle.appleWeatherLegalURL.absoluteString,
      "https://weather.apple.com/legal-attribution.html"
    )
  }

  func testReleaseEntitlementsKeepTheAppSandboxedWithOnlyOutboundNetworking() throws {
    let repositoryRoot = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let entitlementURL = repositoryRoot
      .appendingPathComponent("WorldClock")
      .appendingPathComponent("WorldClock.entitlements")
    let data = try Data(contentsOf: entitlementURL)
    let propertyList = try PropertyListSerialization.propertyList(from: data, format: nil)
    let entitlements = try XCTUnwrap(propertyList as? [String: Any])

    XCTAssertEqual(entitlements["com.apple.security.app-sandbox"] as? Bool, true)
    XCTAssertEqual(entitlements["com.apple.security.network.client"] as? Bool, true)
    XCTAssertEqual(entitlements["com.apple.developer.weatherkit"] as? Bool, true)
    XCTAssertNil(entitlements["com.apple.security.network.server"])
    XCTAssertNil(entitlements["com.apple.security.files.user-selected.read-only"])
    XCTAssertNil(entitlements["com.apple.security.files.user-selected.read-write"])
  }

  func testReleasePrivacyManifestMatchesSharedWorldBoundary() throws {
    let repositoryRoot = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let manifestURL = repositoryRoot
      .appendingPathComponent("WorldClock")
      .appendingPathComponent("PrivacyInfo.xcprivacy")
    let data = try Data(contentsOf: manifestURL)
    let propertyList = try PropertyListSerialization.propertyList(from: data, format: nil)
    let manifest = try XCTUnwrap(propertyList as? [String: Any])

    XCTAssertEqual(manifest["NSPrivacyTracking"] as? Bool, false)
    XCTAssertEqual(manifest["NSPrivacyTrackingDomains"] as? [String], [])

    let collected = try XCTUnwrap(
      manifest["NSPrivacyCollectedDataTypes"] as? [[String: Any]]
    )
    XCTAssertEqual(
      Set(collected.compactMap { $0["NSPrivacyCollectedDataType"] as? String }),
      [
        "NSPrivacyCollectedDataTypeName",
        "NSPrivacyCollectedDataTypeCoarseLocation",
        "NSPrivacyCollectedDataTypeOtherUserContent",
      ]
    )
    for item in collected {
      XCTAssertEqual(item["NSPrivacyCollectedDataTypeLinked"] as? Bool, true)
      XCTAssertEqual(item["NSPrivacyCollectedDataTypeTracking"] as? Bool, false)
      XCTAssertEqual(
        item["NSPrivacyCollectedDataTypePurposes"] as? [String],
        ["NSPrivacyCollectedDataTypePurposeAppFunctionality"]
      )
    }
  }

  func testReleaseConfigurationProducesCrashSymbols() throws {
    let repositoryRoot = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .deletingLastPathComponent()
    let projectURL = repositoryRoot
      .appendingPathComponent("WorldClock.xcodeproj")
      .appendingPathComponent("project.pbxproj")
    let project = try String(contentsOf: projectURL, encoding: .utf8)

    XCTAssertTrue(project.contains("DEBUG_INFORMATION_FORMAT = \"dwarf-with-dsym\""))
  }
}
