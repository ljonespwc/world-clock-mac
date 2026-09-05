import AppKit
import CoreGraphics
import QuartzCore
import SwiftUI

struct GlobeLabelCandidate: Equatable, Sendable {
  let id: String
  let unitPoint: CGPoint
  let labelSize: CGSize
  let isSelected: Bool
  let isHome: Bool

  init(
    id: String,
    unitPoint: CGPoint,
    labelSize: CGSize = CGSize(width: 80, height: 26),
    isSelected: Bool,
    isHome: Bool
  ) {
    self.id = id
    self.unitPoint = unitPoint
    self.labelSize = labelSize
    self.isSelected = isSelected
    self.isHome = isHome
  }
}

struct GlobeMarkerPlacement: Equatable, Sendable {
  let anchor: CGPoint
  let labelFrame: CGRect
  let dotTargetFrame: CGRect
  let combinedTargetFrame: CGRect
  let labelSide: GlobeMarkerLayout.LabelSide
  let showsLabelByDefault: Bool
}

struct GlobeMarkerLayoutDecision: Equatable, Sendable {
  let labelSide: GlobeMarkerLayout.LabelSide
  let showsLabelByDefault: Bool
}

enum GlobeMarkerLayout {
  enum LabelSide: Equatable, Sendable {
    case left
    case right
  }

  static let targetSize: CGFloat = 28
  static let dotDiameter: CGFloat = 10
  static let labelGap: CGFloat = 8
  static let viewportMargin: CGFloat = 8
  static let collisionPadding: CGFloat = 4
  static let sideSwitchThreshold: CGFloat = 64

  static func layout(
    candidates: [GlobeLabelCandidate],
    viewport: CGSize,
    previousDecisions: [String: GlobeMarkerLayoutDecision] = [:],
    allowsDecisionChanges: Bool = true
  ) -> [String: GlobeMarkerPlacement] {
    guard viewport.width > 0, viewport.height > 0 else { return [:] }

    let anchors = Dictionary(
      uniqueKeysWithValues: candidates.map { ($0.id, anchor(unitPoint: $0.unitPoint, viewport: viewport)) }
    )
    let safeBounds = CGRect(origin: .zero, size: viewport)
      .insetBy(dx: viewportMargin, dy: viewportMargin)
    let dotProtectionFrames = Dictionary(
      uniqueKeysWithValues: anchors.map { id, anchor in
        (
          id,
          CGRect(
            x: anchor.x - dotDiameter / 2 - collisionPadding,
            y: anchor.y - dotDiameter / 2 - collisionPadding,
            width: dotDiameter + collisionPadding * 2,
            height: dotDiameter + collisionPadding * 2
          )
        )
      }
    )

    var acceptedLabelFrames: [CGRect] = []
    var placements: [String: GlobeMarkerPlacement] = [:]

    for candidate in candidates.sorted(by: comesBefore) {
      guard let anchor = anchors[candidate.id] else { continue }
      let previousDecision = previousDecisions[candidate.id]
      let geometricSide: LabelSide = anchor.x > viewport.width / 2 ? .left : .right
      let preferredSide = previousDecision?.labelSide ?? geometricSide
      let sides: [LabelSide] = [preferredSide, opposite(preferredSide)]
      let options = sides.map { side in
        let frame = labelFrame(
          anchor: anchor,
          labelSize: candidate.labelSize,
          side: side
        )
        return (
          side: side,
          frame: frame,
          score: placementPenalty(
            frame: frame,
            safeBounds: safeBounds,
            acceptedLabelFrames: acceptedLabelFrames,
            dotProtectionFrames: dotProtectionFrames,
            excludingDotID: candidate.id
          )
        )
      }
      let cleanOption = options.first { $0.score == 0 }
      let bestOption: (side: LabelSide, frame: CGRect, score: CGFloat)
      if previousDecision != nil, !allowsDecisionChanges {
        bestOption = options[0]
      } else if previousDecision != nil {
        let retained = options[0]
        let alternative = options[1]
        bestOption = alternative.score + sideSwitchThreshold < retained.score
          ? alternative
          : retained
      } else {
        bestOption = cleanOption ?? options.min { $0.score < $1.score }!
      }
      let isPriorityLabel = candidate.isSelected || candidate.isHome
      let showsLabel = if let previousDecision, !allowsDecisionChanges {
        previousDecision.showsLabelByDefault
      } else if let previousDecision {
        // Once a front-facing label has earned a visible placement, keep it
        // visible until the marker leaves the visible hemisphere. Selection
        // can reveal a crowded label, but must never make a neighbour vanish.
        previousDecision.showsLabelByDefault || bestOption.score == 0 || isPriorityLabel
      } else {
        bestOption.score == 0 || isPriorityLabel
      }

      // A selected or Home label may remain visible even when space is tight,
      // but that forced label must not evict an already valid neighbour.
      if showsLabel, bestOption.score == 0 {
        acceptedLabelFrames.append(bestOption.frame)
      }

      let dotTargetFrame = CGRect(
        x: anchor.x - targetSize / 2,
        y: anchor.y - targetSize / 2,
        width: targetSize,
        height: targetSize
      )
      placements[candidate.id] = GlobeMarkerPlacement(
        anchor: anchor,
        labelFrame: bestOption.frame,
        dotTargetFrame: dotTargetFrame,
        combinedTargetFrame: dotTargetFrame.union(bestOption.frame),
        labelSide: bestOption.side,
        showsLabelByDefault: showsLabel
      )
    }

    return placements
  }

  static func anchor(unitPoint: CGPoint, viewport: CGSize) -> CGPoint {
    CGPoint(x: unitPoint.x * viewport.width, y: unitPoint.y * viewport.height)
  }

  static func labelFrame(
    anchor: CGPoint,
    labelSize: CGSize,
    side: LabelSide
  ) -> CGRect {
    let x = switch side {
    case .left:
      anchor.x - dotDiameter / 2 - labelGap - labelSize.width
    case .right:
      anchor.x + dotDiameter / 2 + labelGap
    }
    return CGRect(
      x: x,
      y: anchor.y - labelSize.height / 2,
      width: labelSize.width,
      height: labelSize.height
    )
  }

  private static func comesBefore(
    _ first: GlobeLabelCandidate,
    _ second: GlobeLabelCandidate
  ) -> Bool {
    let firstPriority = priority(first)
    let secondPriority = priority(second)
    return firstPriority == secondPriority ? first.id < second.id : firstPriority < secondPriority
  }

  private static func priority(_ candidate: GlobeLabelCandidate) -> Int {
    // Selection is a visual emphasis, not a new collision ordering. Keeping
    // saved markers in a stable order prevents nearby labels from vanishing
    // merely because another city became selected.
    candidate.isHome ? 0 : 1
  }

  private static func opposite(_ side: LabelSide) -> LabelSide {
    side == .left ? .right : .left
  }

  private static func placementPenalty(
    frame: CGRect,
    safeBounds: CGRect,
    acceptedLabelFrames: [CGRect],
    dotProtectionFrames: [String: CGRect],
    excludingDotID: String
  ) -> CGFloat {
    let visibleArea = frame.intersection(safeBounds).area
    var penalty = max(frame.area - visibleArea, 0) * 100

    for accepted in acceptedLabelFrames {
      penalty += frame.intersection(accepted.insetBy(dx: -collisionPadding, dy: -collisionPadding)).area
    }
    for (id, dotFrame) in dotProtectionFrames where id != excludingDotID {
      penalty += frame.intersection(dotFrame).area
    }
    return penalty
  }
}

private extension CGRect {
  var area: CGFloat {
    guard !isNull, !isInfinite, width > 0, height > 0 else { return 0 }
    return width * height
  }
}

enum GlobeHomeHaloMode: Equatable, Sendable {
  case hidden
  case quietStatic
  case breathing
}

enum GlobeHomeHalo {
  static let duration: TimeInterval = 4
  static let minimumOpacity: Float = 0.18
  static let maximumOpacity: Float = 0.36
  static let minimumScale: CGFloat = 1
  static let maximumScale: CGFloat = 1.14

  static func mode(isHome: Bool, globeIsVisible: Bool, reduceMotion: Bool)
    -> GlobeHomeHaloMode
  {
    guard isHome, globeIsVisible else { return .hidden }
    return reduceMotion ? .quietStatic : .breathing
  }

}

enum GlobeMarkerMetrics {
  static let labelFontSize: CGFloat = 13
  static let labelHorizontalPadding: CGFloat = 9
  static let labelVerticalPadding: CGFloat = 6

  static func labelSize(for name: String) -> CGSize {
    // Reserve the emphasized width for every marker. Selecting a city then
    // changes only its rendering, never the geometry used by collision layout.
    let font = NSFont.systemFont(
      ofSize: labelFontSize,
      weight: .bold
    )
    let textSize = (name as NSString).size(withAttributes: [.font: font])
    return CGSize(
      width: ceil(textSize.width) + labelHorizontalPadding * 2,
      height: ceil(textSize.height) + labelVerticalPadding * 2
    )
  }
}

struct GlobePlaceMarker: View {
  @State private var isHovered = false
  @FocusState private var isKeyboardFocused: Bool

  let place: GlobePlace
  let placement: GlobeMarkerPlacement
  let isSelected: Bool
  let isDaylight: Bool
  let globeIsVisible: Bool
  let reduceMotion: Bool
  let onSelect: () -> Void

  private var showsLabel: Bool {
    placement.showsLabelByDefault || isHovered || isKeyboardFocused
  }

  private var targetFrame: CGRect {
    showsLabel ? placement.combinedTargetFrame : placement.dotTargetFrame
  }

  var body: some View {
    Button(action: onSelect) {
      ZStack(alignment: .topLeading) {
        markerDot
          .position(
            x: placement.anchor.x - targetFrame.minX,
            y: placement.anchor.y - targetFrame.minY
          )

        if showsLabel {
          markerLabel
            .position(
              x: placement.labelFrame.midX - targetFrame.minX,
              y: placement.labelFrame.midY - targetFrame.minY
            )
            .transition(.opacity)
        }
      }
      .frame(width: targetFrame.width, height: targetFrame.height)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .position(x: targetFrame.midX, y: targetFrame.midY)
    .focused($isKeyboardFocused)
    .onHover { isHovered = $0 }
    .accessibilityLabel(
      "\(place.name), \(place.city), \(isDaylight ? "in daylight" : "in darkness")\(place.isHome ? ", home" : "")"
    )
    .accessibilityHint("Select to focus the globe and local details")
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private var markerDot: some View {
    ZStack {
      homeHalo

      if isSelected {
        Circle()
          .stroke(MeridianVisualStyle.accent.opacity(0.88), lineWidth: 2)
          .frame(width: 22, height: 22)
      } else if isKeyboardFocused {
        Circle()
          .stroke(.white.opacity(0.9), lineWidth: 2)
          .frame(width: 22, height: 22)
      }

      Circle()
        .fill(isDaylight ? MeridianVisualStyle.solar : MeridianVisualStyle.lunar)
        .frame(width: isSelected ? 11 : 8, height: isSelected ? 11 : 8)
    }
    .frame(width: GlobeMarkerLayout.targetSize, height: GlobeMarkerLayout.targetSize)
  }

  @ViewBuilder
  private var homeHalo: some View {
    switch GlobeHomeHalo.mode(
      isHome: place.isHome,
      globeIsVisible: globeIsVisible,
      reduceMotion: reduceMotion
    ) {
    case .hidden:
      EmptyView()
    case .quietStatic:
      GlobeHomeHaloView(animated: false)
        .frame(width: 34, height: 34)
    case .breathing:
      GlobeHomeHaloView(animated: true)
        .frame(width: 34, height: 34)
    }
  }

  private var markerLabel: some View {
    Text(place.name)
      .font(.system(size: GlobeMarkerMetrics.labelFontSize, weight: isSelected ? .bold : .semibold))
      .foregroundStyle(.white)
      .fixedSize()
      .padding(.horizontal, GlobeMarkerMetrics.labelHorizontalPadding)
      .padding(.vertical, GlobeMarkerMetrics.labelVerticalPadding)
      .background(.black.opacity(isSelected ? 0.66 : 0.46), in: Capsule())
      .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
  }
}

private struct GlobeHomeHaloView: NSViewRepresentable {
  let animated: Bool

  func makeNSView(context: Context) -> GlobeHomeHaloNSView {
    let view = GlobeHomeHaloNSView()
    view.update(animated: animated)
    return view
  }

  func updateNSView(_ view: GlobeHomeHaloNSView, context: Context) {
    view.update(animated: animated)
  }

  static func dismantleNSView(_ view: GlobeHomeHaloNSView, coordinator: ()) {
    view.stop()
  }
}

private final class GlobeHomeHaloNSView: NSView {
  private let haloLayer = CAShapeLayer()
  private static let animationKey = "meridian.home-halo.breathing"

  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    wantsLayer = true
    layer?.addSublayer(haloLayer)
    haloLayer.fillColor = NSColor.clear.cgColor
    haloLayer.strokeColor = NSColor.white.cgColor
    haloLayer.lineWidth = 1.5
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layout() {
    super.layout()
    haloLayer.frame = bounds
    haloLayer.path = CGPath(ellipseIn: bounds.insetBy(dx: 2, dy: 2), transform: nil)
  }

  func update(animated: Bool) {
    if animated {
      startIfNeeded()
    } else {
      stop()
      haloLayer.opacity = (GlobeHomeHalo.minimumOpacity + GlobeHomeHalo.maximumOpacity) / 2
      haloLayer.setAffineTransform(CGAffineTransform(scaleX: 1.07, y: 1.07))
    }
  }

  func stop() {
    haloLayer.removeAnimation(forKey: Self.animationKey)
  }

  private func startIfNeeded() {
    guard haloLayer.animation(forKey: Self.animationKey) == nil else { return }
    haloLayer.opacity = GlobeHomeHalo.minimumOpacity
    haloLayer.setAffineTransform(.identity)

    let opacity = CABasicAnimation(keyPath: "opacity")
    opacity.fromValue = GlobeHomeHalo.minimumOpacity
    opacity.toValue = GlobeHomeHalo.maximumOpacity

    let scale = CABasicAnimation(keyPath: "transform.scale")
    scale.fromValue = GlobeHomeHalo.minimumScale
    scale.toValue = GlobeHomeHalo.maximumScale

    let group = CAAnimationGroup()
    group.animations = [opacity, scale]
    group.duration = GlobeHomeHalo.duration / 2
    group.autoreverses = true
    group.repeatCount = .infinity
    group.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
    haloLayer.add(group, forKey: Self.animationKey)
  }
}
