import XCTest
@testable import WorldClock

final class GlobeIntegrationTests: XCTestCase {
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
    let visibility = GlobeMarkerLayout.visibility(
      candidates: [home, remote, crowded, selected]
    )

    XCTAssertEqual(visibility.dotIDs, ["selected", "home", "crowded", "remote"])
    XCTAssertEqual(visibility.labelIDs, ["selected", "home", "remote"])
  }

  func testMarkerDotAnchorMatchesProjectedCoordinateAndLabelOffsetIsIndependent() {
    let anchor = GlobeMarkerLayout.anchor(
      unitPoint: CGPoint(x: 0.25, y: 0.75),
      viewport: CGSize(width: 1_120, height: 820)
    )

    XCTAssertEqual(anchor.x, 280, accuracy: 0.001)
    XCTAssertEqual(anchor.y, 615, accuracy: 0.001)
    XCTAssertNotEqual(GlobeMarkerLayout.labelEdgeOffset(for: .right), 0)
    XCTAssertEqual(
      GlobeMarkerLayout.labelEdgeOffset(for: .left),
      -GlobeMarkerLayout.labelEdgeOffset(for: .right)
    )
  }

  func testMarkerLabelChoosesTheSideWithMoreViewportRoom() {
    XCTAssertEqual(GlobeMarkerLayout.labelSide(anchorX: 80, viewportWidth: 1_120), .right)
    XCTAssertEqual(GlobeMarkerLayout.labelSide(anchorX: 1_040, viewportWidth: 1_120), .left)
  }

  func testIdleRenderPolicyStopsAfterInteractionAndAnimation() {
    XCTAssertFalse(GlobeRenderPolicy.rendersContinuously(isInteracting: false, isAnimating: false))
    XCTAssertTrue(GlobeRenderPolicy.rendersContinuously(isInteracting: true, isAnimating: false))
    XCTAssertTrue(GlobeRenderPolicy.rendersContinuously(isInteracting: false, isAnimating: true))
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
    XCTAssertFalse(
      GlobeRenderPolicy.rendersContinuously(
        isInteracting: model.isInteracting,
        isAnimating: model.isAnimating
      ))
  }
}
