import AppKit

enum AmbientWindowPositioning {
  static let idealSize = NSSize(width: 1_440, height: 370)
  static let preferredMinimumSize = NSSize(width: 760, height: 360)
  static let preferredMaximumHeight: CGFloat = 390
  static let forecastTrayHeight: CGFloat = 600

  static func minimumSize(visibleFrame: NSRect, margin: CGFloat = 12) -> NSSize {
    NSSize(
      width: min(preferredMinimumSize.width, max(1, visibleFrame.width - margin * 2)),
      height: min(preferredMinimumSize.height, max(1, visibleFrame.height - margin * 2))
    )
  }

  static func maximumSize(
    visibleFrame: NSRect,
    includesForecastTray: Bool = false,
    margin: CGFloat = 12
  ) -> NSSize {
    NSSize(
      width: max(1, visibleFrame.width - margin * 2),
      height: includesForecastTray
        ? max(1, visibleFrame.height - margin * 2)
        : min(preferredMaximumHeight, max(1, visibleFrame.height - margin * 2))
    )
  }

  static func forecastTrayFrame(
    collapsedFrame: NSRect,
    visibleFrame: NSRect,
    isVisible: Bool,
    margin: CGFloat = 12
  ) -> NSRect {
    let available = visibleFrame.insetBy(dx: margin, dy: margin)
    let collapsedHeight = min(collapsedFrame.height, preferredMaximumHeight)
    let targetHeight = isVisible
      ? min(collapsedHeight + forecastTrayHeight, available.height)
      : collapsedHeight
    let width = min(collapsedFrame.width, available.width)
    let maximumY = min(max(collapsedFrame.maxY, available.minY + targetHeight), available.maxY)
    let x = min(max(collapsedFrame.minX, available.minX), available.maxX - width)
    return NSRect(
      x: x,
      y: maximumY - targetHeight,
      width: width,
      height: targetHeight
    )
  }

  static func stripFrame(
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
    let minimum = minimumSize(visibleFrame: screen, margin: margin)
    let maximum = maximumSize(visibleFrame: screen, margin: margin)
    let legacyLargeFrame = restoredFrame.map { $0.height > preferredMaximumHeight + 40 } ?? false

    let requestedWidth = legacyLargeFrame ? idealSize.width : (restoredFrame?.width ?? idealSize.width)
    let requestedHeight = legacyLargeFrame ? idealSize.height : (restoredFrame?.height ?? idealSize.height)
    let width = min(max(requestedWidth, minimum.width), maximum.width)
    let height = min(max(requestedHeight, minimum.height), maximum.height)

    if let restoredFrame, !legacyLargeFrame, restoredFrame.intersects(screen) {
      return NSRect(
        x: min(max(restoredFrame.minX, available.minX), available.maxX - width),
        y: min(max(restoredFrame.minY, available.minY), available.maxY - height),
        width: width,
        height: height
      )
    }

    return NSRect(
      x: available.midX - width / 2,
      y: available.maxY - height,
      width: width,
      height: height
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
