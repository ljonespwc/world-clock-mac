import CoreGraphics
import Foundation
import simd

struct Angle: Equatable, Sendable {
  var radians: Double

  static func degrees(_ value: Double) -> Angle {
    Angle(radians: value * .pi / 180)
  }
}

struct GlobeRotation: Equatable, Sendable {
  static let minimumPitch = Angle.degrees(-80).radians
  static let maximumPitch = Angle.degrees(80).radians
  static let minimumCameraDistance = 1.72
  static let maximumCameraDistance = 3.6

  var yaw: Double
  var pitch: Double
  var cameraDistance: Double

  init(yaw: Angle = .degrees(0), pitch: Angle = .degrees(0), cameraDistance: Double = 2.65) {
    self.yaw = yaw.radians
    self.pitch = pitch.radians
    self.cameraDistance = cameraDistance
    clamp()
  }

  mutating func rotate(deltaX: Double, deltaY: Double) {
    let sensitivity = 0.006
    yaw += deltaX * sensitivity
    pitch += deltaY * sensitivity
    clamp()
  }

  mutating func zoom(delta: Double) {
    cameraDistance -= delta * 0.018
    clamp()
  }

  private mutating func clamp() {
    pitch = min(max(pitch, Self.minimumPitch), Self.maximumPitch)
    cameraDistance = min(
      max(cameraDistance, Self.minimumCameraDistance), Self.maximumCameraDistance)
    yaw.formTruncatingRemainder(dividingBy: 2 * .pi)
  }
}

enum SunPosition {
  /// Returns the Earth-fixed unit vector pointing toward the sun.
  /// The approximation is deterministic and comfortably accurate for a visual terminator.
  static func direction(at date: Date) -> SIMD3<Double> {
    let julianDate = date.timeIntervalSince1970 / 86_400 + 2_440_587.5
    let daysSinceJ2000 = julianDate - 2_451_545.0

    let meanLongitude = normalizedDegrees(280.460 + 0.9856474 * daysSinceJ2000)
    let meanAnomaly = normalizedDegrees(357.528 + 0.9856003 * daysSinceJ2000)
    let anomalyRadians = meanAnomaly * .pi / 180
    let eclipticLongitude =
      (meanLongitude
        + 1.915 * sin(anomalyRadians)
        + 0.020 * sin(2 * anomalyRadians)) * .pi / 180
    let obliquity = (23.439 - 0.0000004 * daysSinceJ2000) * .pi / 180

    let rightAscension = atan2(cos(obliquity) * sin(eclipticLongitude), cos(eclipticLongitude))
    let declination = asin(sin(obliquity) * sin(eclipticLongitude))

    let centuriesSinceJ2000 = daysSinceJ2000 / 36_525
    let greenwichSiderealDegrees = normalizedDegrees(
      280.46061837
        + 360.98564736629 * daysSinceJ2000
        + 0.000387933 * centuriesSinceJ2000 * centuriesSinceJ2000
        - centuriesSinceJ2000 * centuriesSinceJ2000 * centuriesSinceJ2000 / 38_710_000
    )
    let subsolarLongitude = rightAscension - greenwichSiderealDegrees * .pi / 180

    return simd_normalize(
      SIMD3(
        cos(declination) * sin(subsolarLongitude),
        sin(declination),
        cos(declination) * cos(subsolarLongitude)
      ))
  }

  private static func normalizedDegrees(_ value: Double) -> Double {
    let remainder = value.truncatingRemainder(dividingBy: 360)
    return remainder >= 0 ? remainder : remainder + 360
  }
}

enum GlobeProjection {
  struct Result: Equatable, Sendable {
    let unitPoint: CGPoint
    let isVisible: Bool
  }

  static let verticalFieldOfView = Double.pi / 3.1

  static func globeVector(latitude: Double, longitude: Double) -> SIMD3<Double> {
    let latitudeRadians = latitude * .pi / 180
    let longitudeRadians = longitude * .pi / 180
    return SIMD3(
      cos(latitudeRadians) * sin(longitudeRadians),
      sin(latitudeRadians),
      cos(latitudeRadians) * cos(longitudeRadians)
    )
  }

  static func project(
    latitude: Double,
    longitude: Double,
    rotation: GlobeRotation,
    viewport: CGSize
  ) -> Result {
    guard viewport.width > 0, viewport.height > 0 else {
      return Result(unitPoint: CGPoint(x: 0.5, y: 0.5), isVisible: false)
    }

    let localPoint = globeVector(latitude: latitude, longitude: longitude)
    let viewPoint = rotate(localPoint, yaw: rotation.yaw, pitch: rotation.pitch)
    let depth = rotation.cameraDistance - viewPoint.z
    let tangent = tan(verticalFieldOfView / 2)
    let aspect = Double(viewport.width / viewport.height)
    let ndcX = viewPoint.x / (depth * tangent * aspect)
    let ndcY = viewPoint.y / (depth * tangent)
    let facingCamera = viewPoint.z > 1 / rotation.cameraDistance
    let insideVisibleDisk = isWithinVisibleDisk(
      ndcX: ndcX,
      ndcY: ndcY,
      cameraDistance: rotation.cameraDistance,
      aspect: aspect
    )

    return Result(
      unitPoint: CGPoint(x: (ndcX + 1) / 2, y: (1 - ndcY) / 2),
      isVisible: facingCamera && insideVisibleDisk
    )
  }

  static func isWithinVisibleDisk(
    ndcX: Double,
    ndcY: Double,
    cameraDistance: Double,
    aspect: Double
  ) -> Bool {
    guard cameraDistance > 1, aspect > 0 else { return false }
    let tangent = tan(verticalFieldOfView / 2)
    let verticalRadius = 1 / (sqrt(cameraDistance * cameraDistance - 1) * tangent)
    let horizontalRadius = verticalRadius / aspect
    let normalizedRadiusSquared =
      pow(ndcX / horizontalRadius, 2) + pow(ndcY / verticalRadius, 2)
    return normalizedRadiusSquared <= 0.96 * 0.96
  }

  static func rotate(_ vector: SIMD3<Double>, yaw: Double, pitch: Double) -> SIMD3<Double> {
    let yawed = SIMD3(
      cos(yaw) * vector.x + sin(yaw) * vector.z,
      vector.y,
      -sin(yaw) * vector.x + cos(yaw) * vector.z
    )
    return SIMD3(
      yawed.x,
      cos(pitch) * yawed.y - sin(pitch) * yawed.z,
      sin(pitch) * yawed.y + cos(pitch) * yawed.z
    )
  }
}

enum GlobeInteraction {
  /// Converts AppKit's bottom-up mouse coordinates to keyboard-aligned rotation deltas.
  static func dragDelta(from previous: CGPoint, to current: CGPoint) -> CGPoint {
    CGPoint(x: current.x - previous.x, y: previous.y - current.y)
  }
}
