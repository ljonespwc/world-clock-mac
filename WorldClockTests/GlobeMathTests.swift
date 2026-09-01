import XCTest
import simd

@testable import WorldClock

final class GlobeMathTests: XCTestCase {
  func testSunDirectionIsDeterministicAndNormalized() throws {
    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-03-20T14:46:00Z"))

    let first = SunPosition.direction(at: date)
    let second = SunPosition.direction(at: date)

    XCTAssertEqual(first, second)
    XCTAssertEqual(simd_length(first), 1, accuracy: 0.000_001)
    XCTAssertEqual(
      first.y, 0, accuracy: 0.01, "The March equinox subsolar latitude should be near the equator")
  }

  func testCoordinateProjectionPlacesFrontCenterOnScreen() {
    let result = GlobeProjection.project(
      latitude: 0,
      longitude: 0,
      rotation: GlobeRotation(cameraDistance: 2.65),
      viewport: CGSize(width: 1_000, height: 1_000)
    )

    XCTAssertTrue(result.isVisible)
    XCTAssertEqual(result.unitPoint.x, 0.5, accuracy: 0.000_001)
    XCTAssertEqual(result.unitPoint.y, 0.5, accuracy: 0.000_001)
  }

  func testCoordinateProjectionHidesBackOfGlobe() {
    let result = GlobeProjection.project(
      latitude: 0,
      longitude: 180,
      rotation: GlobeRotation(cameraDistance: 2.65),
      viewport: CGSize(width: 1_000, height: 1_000)
    )

    XCTAssertFalse(result.isVisible)
  }

  func testProjectionVisibilityStaysInsideRenderedGlobeDisk() {
    XCTAssertTrue(
      GlobeProjection.isWithinVisibleDisk(
        ndcX: 0,
        ndcY: 0,
        cameraDistance: 2.65,
        aspect: 2
      ))
    XCTAssertFalse(
      GlobeProjection.isWithinVisibleDisk(
        ndcX: 0.45,
        ndcY: 0.7,
        cameraDistance: 2.65,
        aspect: 2
      ))
  }

  func testRotationAccumulatesAndClamps() {
    var rotation = GlobeRotation()

    rotation.rotate(deltaX: 50, deltaY: 10_000)
    rotation.zoom(delta: 10_000)

    XCTAssertEqual(rotation.yaw, 0.3, accuracy: 0.000_001)
    XCTAssertEqual(rotation.pitch, GlobeRotation.maximumPitch, accuracy: 0.000_001)
    XCTAssertEqual(
      rotation.cameraDistance, GlobeRotation.minimumCameraDistance, accuracy: 0.000_001)
  }

  func testMouseDragDirectionsMatchArrowKeyDirections() {
    let upwardAndRightwardDrag = GlobeInteraction.dragDelta(
      from: CGPoint(x: 20, y: 20),
      to: CGPoint(x: 28, y: 32)
    )

    XCTAssertGreaterThan(
      upwardAndRightwardDrag.x, 0, "Dragging right should match the Right arrow")
    XCTAssertLessThan(upwardAndRightwardDrag.y, 0, "Dragging up should match the Up arrow")
  }
}
