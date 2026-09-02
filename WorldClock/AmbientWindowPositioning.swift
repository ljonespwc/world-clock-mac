import AppKit

enum AmbientWindowPositioning {
  static let idealSize = NSSize(width: 1_440, height: 900)
  static let preferredMinimumSize = NSSize(width: 640, height: 420)

  static func minimumSize(visibleFrame: NSRect, margin: CGFloat = 12) -> NSSize {
    NSSize(
      width: min(preferredMinimumSize.width, max(1, visibleFrame.width - margin * 2)),
      height: min(preferredMinimumSize.height, max(1, visibleFrame.height - margin * 2))
    )
  }

  static func frame(
    restoredFrame: NSRect?,
    visibleFrames: [NSRect],
    preferredVisibleFrame: NSRect?,
    margin: CGFloat = 12
  ) -> NSRect {
    let screen = screenForRestoredFrame(
      restoredFrame,
      visibleFrames: visibleFrames,
      preferredVisibleFrame: preferredVisibleFrame
    ) ?? NSRect(origin: .zero, size: idealSize)
    let available = screen.insetBy(dx: margin, dy: margin)
    let candidate = restoredFrame ?? NSRect(
      x: available.midX - idealSize.width / 2,
      y: available.midY - idealSize.height / 2,
      width: idealSize.width,
      height: idealSize.height
    )
    let minimum = minimumSize(visibleFrame: screen, margin: margin)
    let width = min(max(candidate.width, minimum.width), max(available.width, 1))
    let height = min(max(candidate.height, minimum.height), max(available.height, 1))
    let x = min(max(candidate.minX, available.minX), available.maxX - width)
    let y = min(max(candidate.minY, available.minY), available.maxY - height)
    return NSRect(x: x, y: y, width: width, height: height)
  }

  static func screenForRestoredFrame(
    _ restoredFrame: NSRect?,
    visibleFrames: [NSRect],
    preferredVisibleFrame: NSRect?
  ) -> NSRect? {
    guard !visibleFrames.isEmpty else { return preferredVisibleFrame }
    if let restoredFrame {
      let overlaps = visibleFrames.map { ($0, $0.intersection(restoredFrame).area) }
      if let best = overlaps.max(by: { $0.1 < $1.1 }), best.1 > 0 {
        return best.0
      }
    }
    if let preferredVisibleFrame,
      let exact = visibleFrames.first(where: { $0 == preferredVisibleFrame })
    {
      return exact
    }
    return visibleFrames[0]
  }
}

private extension NSRect {
  var area: CGFloat { isNull || isEmpty ? 0 : width * height }
}
