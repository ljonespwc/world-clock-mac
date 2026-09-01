import CoreGraphics
import Foundation
import simd

struct GlobeCity: Equatable, Sendable {
  let name: String
  let latitude: Double
  let longitude: Double
}

struct GlobePlace: Equatable, Identifiable, Sendable {
  let id: String
  let name: String
  let city: String
  let coordinates: WorldCoordinates
  let source: FocusedPlace.Source
  let isHome: Bool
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

struct GlobeRenderInputs: Equatable, Sendable {
  let rotation: GlobeRotation
  let selectedDate: Date

  var sunDirection: SIMD3<Double> {
    SunPosition.direction(at: selectedDate)
  }
}

enum GlobeRenderPolicy {
  static func rendersContinuously(isInteracting: Bool, isAnimating: Bool) -> Bool {
    isInteracting || isAnimating
  }
}

struct GlobeLabelCandidate: Equatable, Sendable {
  let id: String
  let unitPoint: CGPoint
  let isSelected: Bool
  let isHome: Bool
}

enum GlobeLabelLayout {
  static func visibleIDs(
    candidates: [GlobeLabelCandidate],
    minimumDistance: CGFloat = 0.105
  ) -> Set<String> {
    let ordered = candidates.sorted {
      priority($0) == priority($1) ? $0.id < $1.id : priority($0) < priority($1)
    }
    var accepted = ordered.filter { $0.isSelected || $0.isHome }
    for candidate in ordered where !candidate.isSelected && !candidate.isHome {
      let collides = accepted.contains { existing in
        hypot(
          candidate.unitPoint.x - existing.unitPoint.x,
          candidate.unitPoint.y - existing.unitPoint.y
        ) < minimumDistance
      }
      if !collides { accepted.append(candidate) }
    }
    return Set(accepted.map(\.id))
  }

  private static func priority(_ candidate: GlobeLabelCandidate) -> Int {
    if candidate.isSelected { return 0 }
    if candidate.isHome { return 1 }
    return 2
  }
}

struct GlobeMarkerVisibility: Equatable, Sendable {
  let dotIDs: Set<String>
  let labelIDs: Set<String>
}

enum GlobeMarkerLayout {
  enum LabelSide: Equatable, Sendable {
    case left
    case right
  }

  static let targetSize: CGFloat = 26
  static let labelGap: CGFloat = 6

  static func visibility(
    candidates: [GlobeLabelCandidate],
    minimumLabelDistance: CGFloat = 0.105
  ) -> GlobeMarkerVisibility {
    GlobeMarkerVisibility(
      dotIDs: Set(candidates.map(\.id)),
      labelIDs: GlobeLabelLayout.visibleIDs(
        candidates: candidates,
        minimumDistance: minimumLabelDistance
      )
    )
  }

  static func anchor(unitPoint: CGPoint, viewport: CGSize) -> CGPoint {
    CGPoint(x: unitPoint.x * viewport.width, y: unitPoint.y * viewport.height)
  }

  static func labelSide(anchorX: CGFloat, viewportWidth: CGFloat) -> LabelSide {
    anchorX > viewportWidth / 2 ? .left : .right
  }

  static func labelEdgeOffset(for side: LabelSide) -> CGFloat {
    let distance = targetSize + labelGap
    return side == .left ? -distance : distance
  }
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
    selectedDate: proofInstant,
    places: [
      GlobePlace(
        id: "proof-vancouver",
        name: "Vancouver",
        city: "Vancouver",
        coordinates: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
        source: .saved(PersistedApplicationData.vancouverID),
        isHome: true
      )
    ],
    rotation: GlobeRotation(yaw: .degrees(123), pitch: .degrees(25), cameraDistance: 2.65)
  )

  @Published private(set) var rotation: GlobeRotation
  @Published private(set) var projections: [String: CityProjection] = [:]
  @Published private(set) var isInteracting = false
  @Published private(set) var isAnimating = false

  private(set) var selectedDate: Date
  private(set) var places: [GlobePlace]
  private var viewSize: CGSize = .zero
  private var focusTask: Task<Void, Never>?

  var renderInputs: GlobeRenderInputs {
    GlobeRenderInputs(rotation: rotation, selectedDate: selectedDate)
  }

  var city: GlobeCity {
    let place = places.first ?? GlobePlace(
      id: "fallback",
      name: "Vancouver",
      city: "Vancouver",
      coordinates: WorldCoordinates(latitude: 49.2827, longitude: -123.1207),
      source: .saved(PersistedApplicationData.vancouverID),
      isHome: true
    )
    return GlobeCity(
      name: place.name,
      latitude: place.coordinates.latitude,
      longitude: place.coordinates.longitude
    )
  }

  var cityProjection: CityProjection {
    projections[places.first?.id ?? ""] ?? .hidden
  }

  var displayProofInstant: String {
    Self.proofInstantFormatter.string(from: selectedDate)
  }

  var accessibleProofInstant: String {
    displayProofInstant.replacingOccurrences(of: " · ", with: " at ")
  }

  init(
    selectedDate: Date = GlobeViewModel.proofInstant,
    places: [GlobePlace] = [],
    rotation: GlobeRotation = GlobeRotation(cameraDistance: 2.65)
  ) {
    self.selectedDate = selectedDate
    self.places = places
    self.rotation = rotation
  }

  deinit {
    focusTask?.cancel()
  }

  func update(selectedDate: Date, places: [GlobePlace]) {
    self.selectedDate = selectedDate
    self.places = places
    updateProjection(viewSize: viewSize)
  }

  func beginInteraction() {
    focusTask?.cancel()
    focusTask = nil
    isAnimating = false
    isInteracting = true
  }

  func endInteraction() {
    isInteracting = false
  }

  func rotate(deltaX: Double, deltaY: Double) {
    rotation.rotate(deltaX: deltaX, deltaY: deltaY)
    updateProjection(viewSize: viewSize)
  }

  func zoom(delta: Double) {
    rotation.zoom(delta: delta)
    updateProjection(viewSize: viewSize)
  }

  func focus(on coordinates: WorldCoordinates, animated: Bool) {
    focusTask?.cancel()
    let target = GlobeRotation(
      yaw: Angle(radians: -coordinates.longitude * .pi / 180),
      pitch: Angle(radians: coordinates.latitude * .pi / 180),
      cameraDistance: rotation.cameraDistance
    )

    guard animated else {
      rotation = target
      isAnimating = false
      updateProjection(viewSize: viewSize)
      return
    }

    let start = rotation
    let yawDelta = shortestAngle(from: start.yaw, to: target.yaw)
    isAnimating = true
    focusTask = Task { [weak self] in
      guard let self else { return }
      for step in 1...30 {
        if Task.isCancelled { return }
        let fraction = Double(step) / 30
        let eased = fraction * fraction * (3 - 2 * fraction)
        self.rotation = GlobeRotation(
          yaw: Angle(radians: start.yaw + yawDelta * eased),
          pitch: Angle(radians: start.pitch + (target.pitch - start.pitch) * eased),
          cameraDistance: start.cameraDistance
            + (target.cameraDistance - start.cameraDistance) * eased
        )
        self.updateProjection(viewSize: self.viewSize)
        do {
          try await Task.sleep(for: .milliseconds(16))
        } catch {
          return
        }
      }
      self.isAnimating = false
      self.focusTask = nil
    }
  }

  func updateProjection(viewSize: CGSize) {
    self.viewSize = viewSize
    let sunDirection = SunPosition.direction(at: selectedDate)
    var next: [String: CityProjection] = [:]
    for place in places {
      let projected = GlobeProjection.project(
        latitude: place.coordinates.latitude,
        longitude: place.coordinates.longitude,
        rotation: rotation,
        viewport: viewSize
      )
      let cityDirection = GlobeProjection.globeVector(
        latitude: place.coordinates.latitude,
        longitude: place.coordinates.longitude
      )
      next[place.id] = CityProjection(
        unitPoint: projected.unitPoint,
        isVisible: projected.isVisible,
        isDaylight: simd_dot(cityDirection, sunDirection) > 0
      )
    }
    if next != projections {
      projections = next
    }
  }

  private func shortestAngle(from start: Double, to end: Double) -> Double {
    var difference = (end - start).truncatingRemainder(dividingBy: 2 * .pi)
    if difference > .pi { difference -= 2 * .pi }
    if difference < -.pi { difference += 2 * .pi }
    return difference
  }
}
