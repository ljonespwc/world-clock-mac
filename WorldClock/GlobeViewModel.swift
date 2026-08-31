import CoreGraphics
import Foundation
import simd

struct GlobeCity: Equatable, Sendable {
  let name: String
  let latitude: Double
  let longitude: Double
}

struct CityProjection: Equatable, Sendable {
  var unitPoint: CGPoint
  var isVisible: Bool
  var isDaylight: Bool

  static let hidden = CityProjection(
    unitPoint: CGPoint(x: 0.5, y: 0.5),
    isVisible: false,
    isDaylight: false
  )
}

@MainActor
final class GlobeViewModel: ObservableObject {
  private static let proofInstantFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(secondsFromGMT: 0)
    formatter.dateFormat = "MMMM d, yyyy · HH:mm 'UTC'"
    return formatter
  }()

  static let proofInstant = ISO8601DateFormatter().date(from: "2026-08-31T17:18:00Z")!
  static let proof = GlobeViewModel(
    proofInstant: proofInstant,
    city: GlobeCity(name: "Vancouver", latitude: 49.2827, longitude: -123.1207),
    rotation: GlobeRotation(yaw: .degrees(123), pitch: .degrees(25), cameraDistance: 2.65)
  )

  let proofInstant: Date
  let city: GlobeCity

  @Published private(set) var rotation: GlobeRotation
  @Published private(set) var cityProjection = CityProjection.hidden
  @Published private(set) var isInteracting = false

  var displayProofInstant: String {
    Self.proofInstantFormatter.string(from: proofInstant)
  }

  var accessibleProofInstant: String {
    displayProofInstant.replacingOccurrences(of: " · ", with: " at ")
  }

  init(proofInstant: Date, city: GlobeCity, rotation: GlobeRotation) {
    self.proofInstant = proofInstant
    self.city = city
    self.rotation = rotation
  }

  func beginInteraction() {
    isInteracting = true
  }

  func endInteraction() {
    isInteracting = false
  }

  func rotate(deltaX: Double, deltaY: Double) {
    rotation.rotate(deltaX: deltaX, deltaY: deltaY)
  }

  func zoom(delta: Double) {
    rotation.zoom(delta: delta)
  }

  func updateProjection(viewSize: CGSize) {
    let projected = GlobeProjection.project(
      latitude: city.latitude,
      longitude: city.longitude,
      rotation: rotation,
      viewport: viewSize
    )
    let sunDirection = SunPosition.direction(at: proofInstant)
    let cityDirection = GlobeProjection.globeVector(
      latitude: city.latitude,
      longitude: city.longitude
    )

    let nextProjection = CityProjection(
      unitPoint: projected.unitPoint,
      isVisible: projected.isVisible,
      isDaylight: simd_dot(cityDirection, sunDirection) > 0
    )
    if nextProjection != cityProjection {
      cityProjection = nextProjection
    }
  }
}
