import XCTest
@testable import WorldClock

final class GlobeIntegrationTests: XCTestCase {
  func testSavedFocusedPlaceUsesCanonicalCityBeforeCustomLabel() {
    let entry = WorldEntry(
      id: UUID(),
      city: "Vancouver",
      timeZoneIdentifier: "America/Vancouver",
      coordinates: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
      order: 0,
      personLabel: "Lance",
      placeLabel: nil
    )

    XCTAssertEqual(FocusedPlace(entry: entry).displayTitle, "Vancouver (Lance)")
  }

  func testSearchFocusPreservesSearchResultName() {
    let result = PlaceSearchResult(
      id: "yvr",
      name: "Vancouver International Airport",
      city: "Vancouver",
      context: "British Columbia, Canada",
      timeZoneIdentifier: "America/Vancouver",
      coordinates: WorldCoordinates(latitude: 49.1947, longitude: -123.1792)
    )

    XCTAssertEqual(FocusedPlace(searchResult: result).displayTitle, result.name)
  }

  @MainActor
  func testFocusRotationCentersCoordinateProjection() {
    let model = GlobeViewModel()
    let tokyo = WorldCoordinates(latitude: 35.6762, longitude: 139.6503)
    model.focus(on: tokyo, animated: false)
    model.updateProjection(viewSize: CGSize(width: 900, height: 700))

    let projection = GlobeProjection.project(
      latitude: tokyo.latitude,
      longitude: tokyo.longitude,
      rotation: model.rotation,
      viewport: CGSize(width: 900, height: 700)
    )

    XCTAssertTrue(projection.isVisible)
    XCTAssertEqual(projection.unitPoint.x, 0.5, accuracy: 0.001)
    XCTAssertEqual(projection.unitPoint.y, 0.5, accuracy: 0.001)
  }

  @MainActor
  func testCanonicalSelectedInstantChangesGlobeLightingInput() {
    let first = Date(timeIntervalSince1970: 1_788_177_600)
    let second = first.addingTimeInterval(12 * 60 * 60)
    let model = GlobeViewModel(selectedDate: first)
    let firstSun = model.renderInputs.sunDirection

    model.update(selectedDate: second, places: [])
    let secondSun = model.renderInputs.sunDirection

    XCTAssertNotEqual(firstSun, secondSun)
    XCTAssertEqual(model.renderInputs.selectedDate, second)
  }

  func testCollisionSuppressesLabelsButNeverDotsAndProtectsSelectionAndHome() {
    let selected = GlobeLabelCandidate(
      id: "selected",
      unitPoint: CGPoint(x: 0.5, y: 0.5),
      isSelected: true,
      isHome: false
    )
    let home = GlobeLabelCandidate(
      id: "home",
      unitPoint: CGPoint(x: 0.52, y: 0.5),
      isSelected: false,
      isHome: true
    )
    let remote = GlobeLabelCandidate(
      id: "remote",
      unitPoint: CGPoint(x: 0.8, y: 0.8),
      isSelected: false,
      isHome: false
    )

    let crowded = GlobeLabelCandidate(
      id: "crowded",
      unitPoint: CGPoint(x: 0.51, y: 0.51),
      isSelected: false,
      isHome: false
    )
    let placements = GlobeMarkerLayout.layout(
      candidates: [home, remote, crowded, selected],
      viewport: CGSize(width: 1_000, height: 800)
    )

    XCTAssertEqual(Set(placements.keys), ["selected", "home", "crowded", "remote"])
    XCTAssertTrue(try! XCTUnwrap(placements["selected"]).showsLabelByDefault)
    XCTAssertTrue(try! XCTUnwrap(placements["home"]).showsLabelByDefault)
    XCTAssertFalse(try! XCTUnwrap(placements["crowded"]).showsLabelByDefault)
    XCTAssertTrue(try! XCTUnwrap(placements["remote"]).showsLabelByDefault)
  }

  func testMarkerDotAnchorMatchesProjectedCoordinateAndLabelOffsetIsIndependent() {
    let anchor = GlobeMarkerLayout.anchor(
      unitPoint: CGPoint(x: 0.25, y: 0.75),
      viewport: CGSize(width: 1_120, height: 820)
    )

    XCTAssertEqual(anchor.x, 280, accuracy: 0.001)
    XCTAssertEqual(anchor.y, 615, accuracy: 0.001)
    let rightLabel = GlobeMarkerLayout.labelFrame(
      anchor: anchor,
      labelSize: CGSize(width: 80, height: 26),
      side: .right
    )
    let leftLabel = GlobeMarkerLayout.labelFrame(
      anchor: anchor,
      labelSize: CGSize(width: 80, height: 26),
      side: .left
    )
    XCTAssertEqual(
      rightLabel.minX - anchor.x,
      GlobeMarkerLayout.dotDiameter / 2 + GlobeMarkerLayout.labelGap,
      accuracy: 0.001
    )
    XCTAssertEqual(
      anchor.x - leftLabel.maxX,
      GlobeMarkerLayout.dotDiameter / 2 + GlobeMarkerLayout.labelGap,
      accuracy: 0.001
    )
  }

  func testMarkerLabelFlipsAwayFromViewportEdge() throws {
    let leftEdge = GlobeLabelCandidate(
      id: "left",
      unitPoint: CGPoint(x: 0.04, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: true,
      isHome: false
    )
    let rightEdge = GlobeLabelCandidate(
      id: "right",
      unitPoint: CGPoint(x: 0.96, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: false,
      isHome: true
    )

    let placements = GlobeMarkerLayout.layout(
      candidates: [leftEdge, rightEdge],
      viewport: CGSize(width: 1_000, height: 800)
    )

    XCTAssertEqual(try XCTUnwrap(placements["left"]).labelSide, .right)
    XCTAssertEqual(try XCTUnwrap(placements["right"]).labelSide, .left)
  }

  func testMarkerLabelSideAndVisibilityStayFixedDuringGlobeMotion() throws {
    let candidate = GlobeLabelCandidate(
      id: "vancouver",
      unitPoint: CGPoint(x: 0.51, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: false,
      isHome: false
    )
    let previous = GlobeMarkerLayoutDecision(
      labelSide: .right,
      showsLabelByDefault: true
    )

    let placement = try XCTUnwrap(
      GlobeMarkerLayout.layout(
        candidates: [candidate],
        viewport: CGSize(width: 1_000, height: 800),
        previousDecisions: [candidate.id: previous],
        allowsDecisionChanges: false
      )[candidate.id]
    )

    XCTAssertEqual(placement.labelSide, .right)
    XCTAssertTrue(placement.showsLabelByDefault)
  }

  func testRepeatedSelectionBetweenNearbyMarkersNeverHidesEitherLabel() throws {
    let paris = GlobeLabelCandidate(
      id: "a-paris",
      unitPoint: CGPoint(x: 0.20, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: false,
      isHome: false
    )
    let london = GlobeLabelCandidate(
      id: "z-london",
      unitPoint: CGPoint(x: 0.21, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: true,
      isHome: false
    )

    let firstPlacements = GlobeMarkerLayout.layout(
      candidates: [london, paris],
      viewport: CGSize(width: 400, height: 300)
    )

    XCTAssertTrue(try XCTUnwrap(firstPlacements[paris.id]).showsLabelByDefault)
    XCTAssertTrue(try XCTUnwrap(firstPlacements[london.id]).showsLabelByDefault)

    var decisions = firstPlacements.mapValues {
      GlobeMarkerLayoutDecision(
        labelSide: $0.labelSide,
        showsLabelByDefault: $0.showsLabelByDefault
      )
    }

    for selectedID in [paris.id, london.id, paris.id, london.id] {
      let candidates = [paris, london].map { candidate in
        GlobeLabelCandidate(
          id: candidate.id,
          unitPoint: candidate.unitPoint,
          labelSize: candidate.labelSize,
          isSelected: candidate.id == selectedID,
          isHome: false
        )
      }
      let placements = GlobeMarkerLayout.layout(
        candidates: candidates,
        viewport: CGSize(width: 400, height: 300),
        previousDecisions: decisions
      )

      XCTAssertTrue(try XCTUnwrap(placements[paris.id]).showsLabelByDefault)
      XCTAssertTrue(try XCTUnwrap(placements[london.id]).showsLabelByDefault)
      decisions = placements.mapValues {
        GlobeMarkerLayoutDecision(
          labelSide: $0.labelSide,
          showsLabelByDefault: $0.showsLabelByDefault
        )
      }
    }
  }

  func testSettledMarkerOnlySwitchesForMateriallyBetterPlacement() throws {
    let nearMiddle = GlobeLabelCandidate(
      id: "middle",
      unitPoint: CGPoint(x: 0.51, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: true,
      isHome: false
    )
    let nearEdge = GlobeLabelCandidate(
      id: "edge",
      unitPoint: CGPoint(x: 0.96, y: 0.5),
      labelSize: CGSize(width: 120, height: 26),
      isSelected: true,
      isHome: false
    )
    let retained = GlobeMarkerLayoutDecision(
      labelSide: .right,
      showsLabelByDefault: true
    )

    let middlePlacement = try XCTUnwrap(
      GlobeMarkerLayout.layout(
        candidates: [nearMiddle],
        viewport: CGSize(width: 1_000, height: 800),
        previousDecisions: [nearMiddle.id: retained]
      )[nearMiddle.id]
    )
    let edgePlacement = try XCTUnwrap(
      GlobeMarkerLayout.layout(
        candidates: [nearEdge],
        viewport: CGSize(width: 1_000, height: 800),
        previousDecisions: [nearEdge.id: retained]
      )[nearEdge.id]
    )

    XCTAssertEqual(middlePlacement.labelSide, .right)
    XCTAssertEqual(edgePlacement.labelSide, .left)
  }

  func testMarkerLabelFlipsToAvoidAnAcceptedLabel() throws {
    let selected = GlobeLabelCandidate(
      id: "selected",
      unitPoint: CGPoint(x: 0.50, y: 0.50),
      labelSize: CGSize(width: 110, height: 26),
      isSelected: true,
      isHome: false
    )
    let home = GlobeLabelCandidate(
      id: "home",
      unitPoint: CGPoint(x: 0.57, y: 0.50),
      labelSize: CGSize(width: 90, height: 26),
      isSelected: false,
      isHome: true
    )

    let placements = GlobeMarkerLayout.layout(
      candidates: [home, selected],
      viewport: CGSize(width: 1_000, height: 800)
    )

    XCTAssertEqual(try XCTUnwrap(placements["selected"]).labelSide, .left)
    XCTAssertEqual(try XCTUnwrap(placements["home"]).labelSide, .right)
  }

  func testCombinedMarkerTargetContainsDotAndAdjacentLabel() throws {
    let candidate = GlobeLabelCandidate(
      id: "vancouver",
      unitPoint: CGPoint(x: 0.42, y: 0.38),
      labelSize: CGSize(width: 104, height: 26),
      isSelected: true,
      isHome: true
    )
    let placement = try XCTUnwrap(
      GlobeMarkerLayout.layout(
        candidates: [candidate],
        viewport: CGSize(width: 1_120, height: 820)
      )[candidate.id]
    )

    XCTAssertTrue(placement.combinedTargetFrame.contains(placement.anchor))
    XCTAssertTrue(placement.combinedTargetFrame.contains(placement.labelFrame.origin))
    XCTAssertTrue(
      placement.combinedTargetFrame.contains(
        CGPoint(x: placement.labelFrame.maxX - 0.5, y: placement.labelFrame.maxY - 0.5)
      )
    )
    let dotVisualFrame = CGRect(
      x: placement.anchor.x - GlobeMarkerLayout.dotDiameter / 2,
      y: placement.anchor.y - GlobeMarkerLayout.dotDiameter / 2,
      width: GlobeMarkerLayout.dotDiameter,
      height: GlobeMarkerLayout.dotDiameter
    )
    XCTAssertFalse(dotVisualFrame.intersects(placement.labelFrame))
  }

  func testHomeHaloStateStopsWhenHiddenAndBecomesStaticForReduceMotion() {
    XCTAssertEqual(
      GlobeHomeHalo.mode(isHome: true, globeIsVisible: true, reduceMotion: false),
      .breathing
    )
    XCTAssertEqual(
      GlobeHomeHalo.mode(isHome: true, globeIsVisible: true, reduceMotion: true),
      .quietStatic
    )
    XCTAssertEqual(
      GlobeHomeHalo.mode(isHome: true, globeIsVisible: false, reduceMotion: false),
      .hidden
    )
    XCTAssertEqual(
      GlobeHomeHalo.mode(isHome: false, globeIsVisible: true, reduceMotion: false),
      .hidden
    )
  }

  func testHomeHaloUsesAQuietFourSecondCycle() {
    XCTAssertEqual(GlobeHomeHalo.duration, 4)
    XCTAssertEqual(GlobeHomeHalo.minimumOpacity, 0.18)
    XCTAssertEqual(GlobeHomeHalo.maximumOpacity, 0.36)
    XCTAssertEqual(GlobeHomeHalo.minimumScale, 1)
    XCTAssertEqual(GlobeHomeHalo.maximumScale, 1.14)
  }

  @MainActor
  func testFocusAnimationReturnsToIdle() async throws {
    let model = GlobeViewModel()
    model.focus(
      on: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
      animated: true
    )
    XCTAssertTrue(model.isAnimating)

    try await Task.sleep(for: .milliseconds(650))

    XCTAssertFalse(model.isAnimating)
    XCTAssertFalse(model.isInteracting)
  }
}
