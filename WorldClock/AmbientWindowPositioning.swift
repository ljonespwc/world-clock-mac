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

  static func largestFrame(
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
    return screen.insetBy(dx: margin, dy: margin)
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
