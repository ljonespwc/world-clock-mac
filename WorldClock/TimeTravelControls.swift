import SwiftUI

struct SharedTimeTravelRuler: View {
  let selectedDate: Date
  let now: Date
  let isExploring: Bool
  let onSelect: (Date) -> Void
  let onIncrement: (Int, TimeTravelIncrement) -> Void
  let onReturnToNow: () -> Void

  @State private var dragReferenceNow: Date?
  @State private var dragReferenceSpan: TimeInterval?

  private var displayReferenceNow: Date {
    dragReferenceNow ?? now
  }
  private var selectedOffset: TimeInterval {
    selectedDate.timeIntervalSince(displayReferenceNow)
  }
  private var naturalSpan: TimeInterval {
    TimeTravel.rulerSpan(forSelectedOffset: selectedOffset)
  }
  private var displaySpan: TimeInterval {
    dragReferenceSpan ?? naturalSpan
  }
  private var distance: String {
    TimeTravel.distanceDescription(from: now, to: selectedDate)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 7) {
      HStack(alignment: .firstTextBaseline) {
        Text("Shared time travel")
          .font(.callout.weight(.semibold))

        Text(isExploring ? distance : "Now")
          .font(.callout)
          .foregroundStyle(
            isExploring ? MeridianVisualStyle.forecast : MeridianVisualStyle.live
          )
        Spacer()
      }
      .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
      .overlay(alignment: .center) {
        if isExploring {
          Button("Return to Now", action: onReturnToNow)
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .keyboardShortcut("r", modifiers: .command)
            .help("Return to the live instant (Command–R)")
            .accessibilityHint("Restores the live clock")
        }
      }

      GeometryReader { geometry in
        let width = max(geometry.size.width, 1)
        let selectedX = width * CGFloat(
          min(max((selectedOffset + displaySpan) / (2 * displaySpan), 0), 1)
        )

        ZStack(alignment: .topLeading) {
          Canvas { context, size in
            let y = size.height - 8
            var baseline = Path()
            baseline.move(to: CGPoint(x: 0, y: y))
            baseline.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(
              baseline,
              with: .color(MeridianVisualStyle.secondary.opacity(0.48)),
              lineWidth: 1
            )

            for tick in 0...12 {
              let x = size.width * CGFloat(tick) / 12
              let major = tick % 2 == 0
              var mark = Path()
              mark.move(to: CGPoint(x: x, y: y - (major ? 7 : 4)))
              mark.addLine(to: CGPoint(x: x, y: y + (major ? 7 : 4)))
              context.stroke(
                mark,
                with: .color(
                  MeridianVisualStyle.secondary.opacity(major ? 0.72 : 0.36)
                ),
                lineWidth: major ? 1.2 : 1
              )
            }

            var nowMark = Path()
            nowMark.move(to: CGPoint(x: size.width / 2, y: y - 11))
            nowMark.addLine(to: CGPoint(x: size.width / 2, y: y + 11))
            context.stroke(nowMark, with: .color(MeridianVisualStyle.live), lineWidth: 2)
          }

          HStack {
            Text("−\(spanLabel(for: displaySpan))")
            Spacer()
            Text("Now")
              .font(.caption.weight(.semibold).monospacedDigit())
            Spacer()
            Text("+\(spanLabel(for: displaySpan))")
          }
          .font(.caption2.monospacedDigit())
          .foregroundStyle(MeridianVisualStyle.secondary)
          .padding(.horizontal, 2)

          VStack(spacing: 1) {
            Circle()
              .fill(isExploring ? MeridianVisualStyle.solar : MeridianVisualStyle.live)
              .frame(width: 9, height: 9)
            Rectangle()
              .fill(isExploring ? MeridianVisualStyle.solar : MeridianVisualStyle.live)
              .frame(width: 2, height: 24)
          }
          .position(x: selectedX, y: geometry.size.height - 8)
        }
        .contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 0)
            .onChanged { value in
              select(at: value.location.x, width: width, ended: false)
            }
            .onEnded { value in
              select(at: value.location.x, width: width, ended: true)
            }
        )
      }
      .frame(height: 38)
    }
    .contentShape(Rectangle())
    .focusable()
    .focusEffectDisabled()
    .onKeyPress(keys: [.leftArrow, .rightArrow]) { keyPress in
      let direction = keyPress.key == .leftArrow ? -1 : 1
      let amount: TimeTravelIncrement
      if keyPress.modifiers.contains(.command) {
        amount = .oneDay
      } else if keyPress.modifiers.contains(.shift) {
        amount = .oneHour
      } else {
        amount = .thirtyMinutes
      }
      onIncrement(direction, amount)
      return .handled
    }
    .accessibilityElement(children: isExploring ? .contain : .ignore)
    .accessibilityLabel("Shared time-travel ruler")
    .accessibilityValue(isExploring ? distance : "Live at now")
    .accessibilityHint(
      "Drag to select one shared instant. Arrow keys move 30 minutes, Shift-arrow one hour, and Command-arrow one day."
    )
    .accessibilityAdjustableAction { direction in
      switch direction {
      case .increment: onIncrement(1, .thirtyMinutes)
      case .decrement: onIncrement(-1, .thirtyMinutes)
      @unknown default: break
      }
    }
  }

  private func spanLabel(for span: TimeInterval) -> String {
    let days = Int((span / 86_400).rounded())
    return days == 1 ? "1 day" : "\(days) days"
  }

  private func select(at x: CGFloat, width: CGFloat, ended: Bool) {
    let reference = dragReferenceNow ?? now
    let gestureSpan = dragReferenceSpan ?? naturalSpan
    dragReferenceNow = reference
    dragReferenceSpan = gestureSpan
    let fraction = min(max(x / width, 0), 1)
    onSelect(
      TimeTravel.rulerInstant(
        at: Double(fraction),
        referenceNow: reference,
        span: gestureSpan
      ))
    if ended {
      dragReferenceNow = nil
      dragReferenceSpan = nil
    }
  }
}

struct DaylightLane: View {
  enum Style {
    case compact
    case expanded
  }

  let snapshot: SolarAlmanacSnapshot
  let selectedDate: Date
  let timeZone: TimeZone
  let clockFormat: ClockFormat
  let style: Style
  var onScrub: ((Double, Date) -> Void)? = nil
  var onIncrement: ((Int, TimeTravelIncrement) -> Void)? = nil

  @State private var scrubAnchorDate: Date?

  private var scaleFontSize: CGFloat { style == .expanded ? 11 : 10 }
  private var geometryHeight: CGFloat { style == .expanded ? 40 : 28 }
  private var laneY: CGFloat { style == .expanded ? 23 : 16 }
  private var laneHeight: CGFloat { style == .expanded ? 7 : 5 }
  private var horizontalInset: CGFloat { style == .expanded ? 12 : 8 }
  private var mutedColor: Color { MeridianVisualStyle.secondary }
  private var nightColor: Color { MeridianVisualStyle.night }
  private var daylightColor: Color { MeridianVisualStyle.daylight }

  var body: some View {
    VStack(spacing: 2) {
      HStack {
        ForEach(["0", "6", "12", "18", "24"], id: \.self) { hour in
          Text(hour)
          if hour != "24" {
            Spacer(minLength: 0)
          }
        }
      }
      .font(.system(size: scaleFontSize, weight: .medium).monospacedDigit())
      .foregroundStyle(mutedColor)
      .padding(.horizontal, horizontalInset / 2)

      GeometryReader { geometry in
        let laneWidth = max(geometry.size.width - horizontalInset * 2, 1)
        let laneMidY = laneY + laneHeight / 2

        ZStack {
          Canvas { context, _ in
            let lane = CGRect(
              x: horizontalInset,
              y: laneY,
              width: laneWidth,
              height: laneHeight
            )
            context.fill(
              Path(roundedRect: lane, cornerRadius: laneHeight / 2),
              with: .color(
                snapshot.day.condition == .unavailable
                  ? mutedColor.opacity(0.16)
                  : nightColor.opacity(0.88)
              )
            )

            for range in snapshot.daylightRanges {
              let start = min(max(range.start, 0), 1)
              let end = min(max(range.end, start), 1)
              let daylight = CGRect(
                x: lane.minX + lane.width * start,
                y: lane.minY,
                width: max(lane.width * (end - start), 1),
                height: lane.height
              )
              context.fill(
                Path(roundedRect: daylight, cornerRadius: laneHeight / 2),
                with: .color(daylightColor)
              )
            }

            if snapshot.day.condition != .unavailable {
              for hour in 1..<24 {
                let fraction = Double(hour) / 24
                let isDaylight = snapshot.daylightRanges.contains { range in
                  fraction >= range.start && fraction <= range.end
                }
                guard !isDaylight else { continue }
                let dotSize: CGFloat = hour.isMultiple(of: 3) ? 2.0 : 1.4
                let dot = CGRect(
                  x: lane.minX + lane.width * fraction - dotSize / 2,
                  y: laneMidY - dotSize / 2,
                  width: dotSize,
                  height: dotSize
                )
                context.fill(
                  Path(ellipseIn: dot),
                  with: .color(MeridianVisualStyle.lunar.opacity(0.72))
                )
              }
            }

            if snapshot.day.condition == .unavailable {
              var unavailable = Path()
              unavailable.move(to: CGPoint(x: lane.minX, y: laneMidY))
              unavailable.addLine(to: CGPoint(x: lane.maxX, y: laneMidY))
              context.stroke(
                unavailable,
                with: .color(mutedColor.opacity(0.5)),
                style: StrokeStyle(lineWidth: 1, dash: [4, 4])
              )
            }
          }

          ForEach(snapshot.day.events, id: \.date) { event in
            SolarBoundaryMarker(
              event: event,
              timeZone: timeZone,
              expanded: style == .expanded
            )
            .position(
              x: horizontalInset
                + laneWidth * SolarAlmanac.civilDayFraction(at: event.date, in: timeZone),
              y: laneMidY
            )
          }

          if snapshot.day.condition != .unavailable {
            Image(systemName: "moon.fill")
              .font(.system(size: style == .expanded ? 13 : 9, weight: .medium))
              .foregroundStyle(MeridianVisualStyle.lunar)
              .padding(2)
              .background(MeridianVisualStyle.surface, in: Circle())
              .position(x: horizontalInset - 1, y: laneMidY)
              .accessibilityHidden(true)

            Image(systemName: "moon.fill")
              .font(.system(size: style == .expanded ? 13 : 9, weight: .medium))
              .foregroundStyle(MeridianVisualStyle.lunar)
              .padding(2)
              .background(MeridianVisualStyle.surface, in: Circle())
              .scaleEffect(x: -1, y: 1)
              .position(x: horizontalInset + laneWidth + 1, y: laneMidY)
              .accessibilityHidden(true)
          }

          if let marker = snapshot.marker {
            CelestialMarkerView(marker: marker, expanded: style == .expanded)
              .position(
                x: horizontalInset + laneWidth * min(max(snapshot.markerPosition, 0), 1),
                y: geometryHeight / 2
              )
          }
        }
        .contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 0)
            .onChanged { value in
              scrub(
                at: value.location.x,
                laneWidth: laneWidth,
                ended: false
              )
            }
            .onEnded { value in
              scrub(
                at: value.location.x,
                laneWidth: laneWidth,
                ended: true
              )
            },
          including: style == .expanded && onScrub != nil ? .all : .none
        )
      }
      .frame(height: geometryHeight)
    }
    .help(SolarCopy.hoverSummary(for: snapshot, in: timeZone))
    .focusable(style == .expanded)
    .focusEffectDisabled()
    .onKeyPress(keys: [.leftArrow, .rightArrow]) { keyPress in
      guard style == .expanded, let onIncrement else { return .ignored }
      let direction = keyPress.key == .leftArrow ? -1 : 1
      let amount: TimeTravelIncrement
      if keyPress.modifiers.contains(.command) {
        amount = .oneDay
      } else if keyPress.modifiers.contains(.shift) {
        amount = .oneHour
      } else {
        amount = .thirtyMinutes
      }
      onIncrement(direction, amount)
      return .handled
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("24-hour daylight lane")
    .accessibilityValue(
      "Selected local time \(WorldTime.timeString(at: selectedDate, in: timeZone, clockFormat: clockFormat)); \(SolarCopy.accessibilitySummary(for: snapshot, in: timeZone))"
    )
    .accessibilityHint(
      style == .expanded
        ? "Drag to explore this place's civil day. Arrow keys move 30 minutes, Shift-arrow one hour, and Command-arrow one day."
        : "Shows daylight and the celestial marker at the shared selected instant."
    )
  }

  private func scrub(at x: CGFloat, laneWidth: CGFloat, ended: Bool) {
    guard let onScrub else { return }
    let anchor = scrubAnchorDate ?? selectedDate
    scrubAnchorDate = anchor
    let fraction = min(max((x - horizontalInset) / laneWidth, 0), 1)
    onScrub(fraction, anchor)
    if ended {
      scrubAnchorDate = nil
    }
  }
}

struct SolarBoundaryMarker: View {
  let event: SolarEvent
  let timeZone: TimeZone
  let expanded: Bool

  var body: some View {
    Image(systemName: "sun.max.fill")
      .font(.system(size: expanded ? 13 : 9, weight: .semibold))
      .foregroundStyle(MeridianVisualStyle.solar)
      .padding(expanded ? 3 : 2)
      .background(MeridianVisualStyle.surface, in: Circle())
      .help("\(label) \(SolarCopy.time(event.date, in: timeZone))")
      .accessibilityHidden(true)
  }

  private var label: String {
    event.kind == .sunrise ? "Sunrise" : "Sunset"
  }
}

struct CelestialMarkerView: View {
  let marker: CelestialMarker
  let expanded: Bool

  var body: some View {
    VStack(spacing: 1) {
      Image(systemName: symbolName)
        .font(.system(size: expanded ? 10 : 8, weight: .bold))
        .foregroundStyle(
          marker == .sun
            ? MeridianVisualStyle.solar
            : MeridianVisualStyle.lunar
        )
        .frame(height: expanded ? 11 : 8)

      Rectangle()
        .fill(MeridianVisualStyle.primary.opacity(0.9))
        .frame(width: expanded ? 2 : 1.5, height: expanded ? 28 : 19)
    }
    .frame(width: expanded ? 16 : 13, height: expanded ? 40 : 28, alignment: .top)
    .accessibilityHidden(true)
  }

  private var symbolName: String {
    switch marker {
    case .sun: "sun.max.fill"
    case .moon(let phase): phase.symbolName
    }
  }
}

enum SolarCopy {
  static func time(_ date: Date?, in timeZone: TimeZone) -> String {
    guard let date else { return "—" }
    let formatter = DateFormatter()
    formatter.locale = .autoupdatingCurrent
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("Hm")
    return formatter.string(from: date)
  }

  static func hoverSummary(
    for snapshot: SolarAlmanacSnapshot,
    in timeZone: TimeZone
  ) -> String {
    switch snapshot.day.condition {
    case .regular:
      return "Sunrise \(time(snapshot.day.sunrise, in: timeZone)) · Sunset \(time(snapshot.day.sunset, in: timeZone))"
    case .polarDay:
      return "Sun above the horizon all day"
    case .polarNight:
      return "Sun below the horizon all day"
    case .unavailable:
      return "Daylight information unavailable"
    }
  }

  static func accessibilitySummary(
    for snapshot: SolarAlmanacSnapshot,
    in timeZone: TimeZone
  ) -> String {
    let marker = snapshot.marker?.accessibilityLabel ?? "celestial position unavailable"
    switch snapshot.day.condition {
    case .regular:
      return "sunrise \(time(snapshot.day.sunrise, in: timeZone)), sunset \(time(snapshot.day.sunset, in: timeZone)), current marker \(marker)"
    case .polarDay:
      return "polar day, current marker \(marker)"
    case .polarNight:
      return "polar night, current marker \(marker)"
    case .unavailable:
      return "daylight information unavailable"
    }
  }
}
