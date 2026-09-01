import AppKit
import SwiftUI

struct WorldSurfaceView: View {
  enum Presentation {
    case menuBar
    case window
  }

  @EnvironmentObject private var applicationState: ApplicationState
  @Environment(\.openWindow) private var openWindow
  @StateObject private var solarAlmanac = SolarAlmanacCache()

  let presentation: Presentation

  private var world: World { applicationState.activeWorld }
  private var homeEntry: WorldEntry? { world.homeEntry }
  private var homeTimeZone: TimeZone {
    homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var compactEntries: [WorldEntry] {
    world.orderedEntries.filter { $0.id != world.homeEntryID }
  }
  private var isExploring: Bool {
    applicationState.selectedInstantMode == .exploring
  }
  private var distanceFromNow: String {
    TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: applicationState.selectedDate
    )
  }

  var body: some View {
    Group {
      switch presentation {
      case .window:
        expandedSurface
      case .menuBar:
        compactSurface
      }
    }
    .background(MeridianPalette.paper)
    .foregroundStyle(MeridianPalette.ink)
    .tint(MeridianPalette.solar)
    .preferredColorScheme(.light)
  }

  private var expandedSurface: some View {
    VStack(alignment: .leading, spacing: 0) {
      expandedHeader

      Divider()
        .overlay(MeridianPalette.separator)

      if let homeEntry {
        HomeClockView(
          entry: homeEntry,
          selectedDate: applicationState.selectedDate,
          clockFormat: world.viewPreferences.clockFormat,
          presentation: .window,
          offsetModeBinding: offsetModeBinding,
          solarSnapshot: snapshot(for: homeEntry),
          instantMode: applicationState.selectedInstantMode,
          distanceFromNow: distanceFromNow,
          onReturnToNow: returnToNow
        )
      }

      Divider()
        .overlay(MeridianPalette.separator)
        .padding(.horizontal, 42)

      VStack(spacing: 0) {
        ForEach(world.orderedEntries) { entry in
          worldRow(entry, presentation: .window)

          if entry.id != world.orderedEntries.last?.id {
            Divider()
              .overlay(MeridianPalette.separator)
              .padding(.horizontal, 42)
          }
        }
      }

      Divider()
        .overlay(MeridianPalette.separator)
        .padding(.horizontal, 42)

      SharedTimeTravelRuler(
        selectedDate: applicationState.selectedDate,
        now: applicationState.currentDate,
        isExploring: isExploring,
        onSelect: applicationState.explore,
        onIncrement: incrementSelectedInstant
      )
      .frame(minHeight: 64)
      .padding(.horizontal, 42)
      .padding(.vertical, 10)

      Spacer(minLength: 12)
    }
    .frame(
      minWidth: 1_000,
      idealWidth: 1_120,
      minHeight: 780,
      idealHeight: 820,
      alignment: .top
    )
  }

  private var compactSurface: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let homeEntry {
        HomeClockView(
          entry: homeEntry,
          selectedDate: applicationState.selectedDate,
          clockFormat: world.viewPreferences.clockFormat,
          presentation: .menuBar,
          offsetModeBinding: offsetModeBinding,
          solarSnapshot: snapshot(for: homeEntry),
          instantMode: applicationState.selectedInstantMode,
          distanceFromNow: distanceFromNow,
          onReturnToNow: returnToNow
        )
      }

      Divider()
        .overlay(MeridianPalette.separator)

      VStack(spacing: 0) {
        ForEach(compactEntries) { entry in
          worldRow(entry, presentation: .menuBar)

          if entry.id != compactEntries.last?.id {
            Divider()
              .overlay(MeridianPalette.separator)
              .padding(.horizontal, 16)
          }
        }
      }

      Divider()
        .overlay(MeridianPalette.separator)

      if isExploring {
        HStack(spacing: 12) {
          Label("Exploring · \(distanceFromNow)", systemImage: "clock.arrow.2.circlepath")
            .font(.footnote.weight(.medium))
            .foregroundStyle(MeridianPalette.dusk)

          Spacer(minLength: 8)

          Button("Return to Now", action: returnToNow)
            .buttonStyle(.bordered)
            .keyboardShortcut("r", modifiers: .command)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)

        Divider()
          .overlay(MeridianPalette.separator)
      }

      HStack(spacing: 18) {
        Button(action: openExpandedWindow) {
          Label("Open Meridian", systemImage: "macwindow")
        }
        .keyboardShortcut("o", modifiers: .command)

        Spacer(minLength: 8)

        Button(isExploring ? "Continue exploring…" : "Travel through time…") {
          openExpandedWindow()
        }
      }
      .buttonStyle(.plain)
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .accessibilityHint("Opens the spacious standard window with this same World and instant")
    }
    .frame(width: 460)
  }

  private var expandedHeader: some View {
    HStack(alignment: .center, spacing: 20) {
      Text(world.name)
        .font(.title3.weight(.medium))

      Spacer(minLength: 12)

      if let homeEntry, let timeZone = homeEntry.timeZone {
        if isExploring {
          Label("Exploring · \(distanceFromNow)", systemImage: "clock.arrow.2.circlepath")
            .font(.callout.weight(.medium))
            .foregroundStyle(MeridianPalette.dusk)
        } else {
          Text(
            WorldTime.fullDateString(
              at: applicationState.selectedDate,
              in: timeZone
            )
          )
          .font(.callout)
          .foregroundStyle(MeridianPalette.muted)
        }
      }

      OffsetModePicker(selection: offsetModeBinding, expanded: true)
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 16)
  }

  private var offsetModeBinding: Binding<OffsetMode> {
    Binding(
      get: { world.viewPreferences.offsetMode },
      set: { applicationState.setOffsetMode($0) }
    )
  }

  private func snapshot(for entry: WorldEntry) -> SolarAlmanacSnapshot {
    solarAlmanac.snapshot(
      at: applicationState.selectedDate,
      entry: entry,
      timeZone: entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    )
  }

  private func worldRow(
    _ entry: WorldEntry,
    presentation: Presentation
  ) -> some View {
    WorldEntryRow(
      entry: entry,
      homeEntryID: world.homeEntryID,
      selectedDate: applicationState.selectedDate,
      homeTimeZone: homeTimeZone,
      clockFormat: world.viewPreferences.clockFormat,
      offsetMode: world.viewPreferences.offsetMode,
      presentation: presentation,
      solarSnapshot: snapshot(for: entry),
      onScrub: { fraction, anchor in
        applicationState.explore(
          TimeTravel.instant(
            atCivilDayFraction: fraction,
            onCivilDayContaining: anchor,
            in: entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
          ))
      },
      onIncrement: incrementSelectedInstant
    )
  }

  private func openExpandedWindow() {
    NSApplication.shared.activate(ignoringOtherApps: true)
    openWindow(id: "world")
  }

  private func returnToNow() {
    applicationState.returnToLive()
  }

  private func incrementSelectedInstant(_ direction: Int, _ amount: TimeTravelIncrement) {
    applicationState.incrementExploredInstant(direction: direction, amount: amount)
  }
}

private struct OffsetModePicker: View {
  @Binding var selection: OffsetMode
  let expanded: Bool

  var body: some View {
    NativeOffsetModeControl(selection: $selection)
    .frame(width: expanded ? 196 : 176)
  }
}

private struct NativeOffsetModeControl: NSViewRepresentable {
  @Binding var selection: OffsetMode

  func makeCoordinator() -> Coordinator {
    Coordinator(selection: $selection)
  }

  func makeNSView(context: Context) -> NSSegmentedControl {
    let control = NSSegmentedControl(
      labels: ["From home", "From UTC"],
      trackingMode: .selectOne,
      target: context.coordinator,
      action: #selector(Coordinator.selectionChanged(_:))
    )
    control.appearance = NSAppearance(named: .aqua)
    control.segmentStyle = .rounded
    control.selectedSegmentBezelColor = NSColor(
      srgbRed: 0.92,
      green: 0.59,
      blue: 0.04,
      alpha: 1
    )
    control.focusRingType = .default
    control.setAccessibilityLabel("Time offset style")
    control.setAccessibilityHelp(
      "Choose whether each place shows its difference from home or from UTC")
    update(control)
    return control
  }

  func updateNSView(_ control: NSSegmentedControl, context: Context) {
    context.coordinator.selection = $selection
    update(control)
  }

  private func update(_ control: NSSegmentedControl) {
    control.selectedSegment = selection == .relativeToHome ? 0 : 1
    control.setAccessibilityValue(selection == .relativeToHome ? "From home" : "From UTC")
  }

  @MainActor
  final class Coordinator: NSObject {
    var selection: Binding<OffsetMode>

    init(selection: Binding<OffsetMode>) {
      self.selection = selection
    }

    @objc func selectionChanged(_ sender: NSSegmentedControl) {
      selection.wrappedValue = sender.selectedSegment == 0 ? .relativeToHome : .utc
    }
  }
}

private struct HomeClockView: View {
  let entry: WorldEntry
  let selectedDate: Date
  let clockFormat: ClockFormat
  let presentation: WorldSurfaceView.Presentation
  @Binding var offsetModeBinding: OffsetMode
  let solarSnapshot: SolarAlmanacSnapshot
  let instantMode: SelectedInstantMode
  let distanceFromNow: String
  let onReturnToNow: () -> Void

  private var timeZone: TimeZone {
    entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var time: String {
    WorldTime.timeString(at: selectedDate, in: timeZone, clockFormat: clockFormat)
  }
  private var fullDate: String {
    WorldTime.fullDateString(at: selectedDate, in: timeZone)
  }

  var body: some View {
    switch presentation {
    case .window:
      expandedBody
    case .menuBar:
      compactBody
    }
  }

  private var expandedBody: some View {
    HStack(alignment: .bottom, spacing: 48) {
      VStack(alignment: .leading, spacing: 4) {
        Text(
          instantMode == .live
            ? "Now in \(entry.displayName)"
            : fullDate
        )
        .font(
          .system(
            size: instantMode == .live ? 40 : 34,
            weight: .regular,
            design: .serif
          )
        )

        if entry.displayName != entry.city {
          Text(entry.city)
            .font(.callout)
            .foregroundStyle(MeridianPalette.muted)
        }

        ClockTimeText(value: time, primarySize: 84, periodSize: 42)

        if instantMode == .live {
          Text(fullDate)
            .font(.title3)
            .foregroundStyle(MeridianPalette.muted)
        } else {
          HStack(spacing: 10) {
            Text("in \(entry.displayName)")
              .font(.title3)
            Text("·")
              .foregroundStyle(MeridianPalette.muted)
            Text(distanceFromNow)
              .font(.title3.weight(.medium))
              .foregroundStyle(MeridianPalette.dusk)
          }
        }
      }

      Spacer(minLength: 20)

      VStack(alignment: .trailing, spacing: 18) {
        if instantMode == .exploring {
          Button("Return to Now", action: onReturnToNow)
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("r", modifiers: .command)
            .help("Return to the live instant (Command–R)")
        }

        HomeSolarSummary(snapshot: solarSnapshot, timeZone: timeZone)
          .frame(minWidth: 190, alignment: .leading)
      }
      .padding(.bottom, 8)
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 24)
    .focusable()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "Home, \(entry.displayName), \(entry.city), \(time), \(fullDate), \(instantAccessibilitySummary), \(solarAccessibilitySummary)"
    )
  }

  private var compactBody: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .center, spacing: 10) {
        Text(fullDate)
          .font(.callout)
          .foregroundStyle(MeridianPalette.muted)

        Spacer(minLength: 8)

        OffsetModePicker(selection: $offsetModeBinding, expanded: false)
      }

      if instantMode == .exploring {
        Label("Exploring · \(distanceFromNow)", systemImage: "clock.arrow.2.circlepath")
          .font(.footnote.weight(.medium))
          .foregroundStyle(MeridianPalette.dusk)
      }

      ClockTimeText(value: time, primarySize: 58, periodSize: 29)

      Text(entry.displayName)
        .font(.body)

      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .compact
      )
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
    .focusable()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "Home, \(entry.displayName), \(entry.city), \(time), \(fullDate), \(instantAccessibilitySummary), \(solarAccessibilitySummary)"
    )
  }

  private var solarAccessibilitySummary: String {
    SolarCopy.accessibilitySummary(for: solarSnapshot, in: timeZone)
  }

  private var instantAccessibilitySummary: String {
    instantMode == .live ? "live time" : "exploring, \(distanceFromNow)"
  }
}

private struct HomeSolarSummary: View {
  let snapshot: SolarAlmanacSnapshot
  let timeZone: TimeZone

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      switch snapshot.day.condition {
      case .regular:
        solarLine(
          symbol: "sun.max",
          color: MeridianPalette.solar,
          label: "Sunrise \(SolarCopy.time(snapshot.day.sunrise, in: timeZone))"
        )
        solarLine(
          symbol: "moon.fill",
          color: MeridianPalette.night,
          label: "Sunset \(SolarCopy.time(snapshot.day.sunset, in: timeZone))"
        )
      case .polarDay:
        solarLine(
          symbol: "sun.max.fill",
          color: MeridianPalette.solar,
          label: "Sun above the horizon all day"
        )
      case .polarNight:
        solarLine(
          symbol: "moon.fill",
          color: MeridianPalette.night,
          label: "Sun below the horizon all day"
        )
      case .unavailable:
        solarLine(
          symbol: "questionmark.circle",
          color: MeridianPalette.muted,
          label: "Daylight information unavailable"
        )
      }
    }
    .font(.callout)
    .accessibilityHidden(true)
  }

  private func solarLine(symbol: String, color: Color, label: String) -> some View {
    HStack(spacing: 9) {
      Image(systemName: symbol)
        .font(.system(size: 17, weight: .medium))
        .foregroundStyle(color)
        .frame(width: 22)
      Text(label)
        .foregroundStyle(MeridianPalette.muted)
    }
  }
}

private struct WorldEntryRow: View {
  let entry: WorldEntry
  let homeEntryID: UUID
  let selectedDate: Date
  let homeTimeZone: TimeZone
  let clockFormat: ClockFormat
  let offsetMode: OffsetMode
  let presentation: WorldSurfaceView.Presentation
  let solarSnapshot: SolarAlmanacSnapshot
  let onScrub: (Double, Date) -> Void
  let onIncrement: (Int, TimeTravelIncrement) -> Void

  private var timeZone: TimeZone {
    entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var time: String {
    WorldTime.timeString(at: selectedDate, in: timeZone, clockFormat: clockFormat)
  }
  private var date: String {
    WorldTime.dateString(at: selectedDate, in: timeZone)
  }
  private var relativeDay: RelativeDay {
    WorldTime.relativeDay(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone
    )
  }
  private var offset: String {
    WorldTime.offsetLabel(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone,
      mode: offsetMode
    )
  }

  var body: some View {
    switch presentation {
    case .window:
      expandedBody
    case .menuBar:
      compactBody
    }
  }

  private var expandedBody: some View {
    HStack(alignment: .center, spacing: 18) {
      placeColumn(expanded: true)
        .frame(width: 170, alignment: .leading)

      VStack(alignment: .leading, spacing: 2) {
        ClockTimeText(value: time, primarySize: 34, periodSize: 18)
        Text(date)
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }
      .frame(width: 170, alignment: .leading)

      Text(relativeDay.label)
        .font(.body.weight(.medium))
        .foregroundStyle(relativeDayColor)
        .frame(width: 95, alignment: .leading)

      Text(offset)
        .font(.callout.monospacedDigit().weight(.medium))
        .foregroundStyle(MeridianPalette.muted)
        .frame(width: 95, alignment: .leading)

      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .expanded,
        onScrub: onScrub,
        onIncrement: onIncrement
      )
        .frame(maxWidth: .infinity)
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 13)
    .contentShape(Rectangle())
    .focusable()
    .accessibilityElement(children: .contain)
    .accessibilityLabel(accessibilityLabel)
  }

  private var compactBody: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(alignment: .firstTextBaseline, spacing: 9) {
        placeColumn(expanded: false)

        Spacer(minLength: 5)

        ClockTimeText(value: time, primarySize: 25, periodSize: 13)

        Text(relativeDay.label)
          .font(.footnote.weight(.medium))
          .foregroundStyle(relativeDayColor)

        Text(offset)
          .font(.footnote.monospacedDigit().weight(.medium))
          .foregroundStyle(MeridianPalette.muted)
          .frame(minWidth: 38, alignment: .trailing)
      }

      HStack {
        Spacer()
        Text(date)
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }

      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .compact
      )
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 11)
    .contentShape(Rectangle())
    .focusable()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilityLabel)
  }

  private func placeColumn(expanded: Bool) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(spacing: 6) {
        Text(entry.displayName)
          .font(
            .system(
              size: expanded ? 27 : 19,
              weight: .regular,
              design: .serif
            )
          )

        if entry.id == homeEntryID {
          Image(systemName: "house.fill")
            .font(.system(size: expanded ? 10 : 8))
            .foregroundStyle(MeridianPalette.solar)
            .accessibilityHidden(true)
        }
      }

      if entry.displayName != entry.city {
        Text(entry.city)
          .font(expanded ? .caption : .footnote)
          .foregroundStyle(MeridianPalette.muted)
      }
    }
  }

  private var relativeDayColor: Color {
    relativeDay == .today ? MeridianPalette.today : MeridianPalette.dusk
  }

  private var accessibilityLabel: String {
    let customCity = entry.displayName == entry.city ? "" : ", \(entry.city)"
    let home = entry.id == homeEntryID ? ", home" : ""
    return "\(entry.displayName)\(customCity)\(home), \(time), \(relativeDay.label), \(date), \(offset), \(SolarCopy.accessibilitySummary(for: solarSnapshot, in: timeZone))"
  }
}

private struct SharedTimeTravelRuler: View {
  let selectedDate: Date
  let now: Date
  let isExploring: Bool
  let onSelect: (Date) -> Void
  let onIncrement: (Int, TimeTravelIncrement) -> Void

  @State private var dragReferenceNow: Date?

  private var selectedOffset: TimeInterval {
    selectedDate.timeIntervalSince(now)
  }
  private var span: TimeInterval {
    max(3 * 86_400, ceil(abs(selectedOffset) / 86_400) * 86_400)
  }
  private var distance: String {
    TimeTravel.distanceDescription(from: now, to: selectedDate)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 7) {
      HStack(alignment: .firstTextBaseline) {
        Text("Shared time travel")
          .font(.callout.weight(.semibold))

        Text(isExploring ? distance : "Live · Now")
          .font(.callout)
          .foregroundStyle(isExploring ? MeridianPalette.dusk : MeridianPalette.today)

        Spacer(minLength: 12)

        Text("Drag · ←/→ 30m · ⇧ 1h · ⌘ 1d · Now ⌘R")
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }

      GeometryReader { geometry in
        let width = max(geometry.size.width, 1)
        let selectedX = width * CGFloat(
          min(max((selectedOffset + span) / (2 * span), 0), 1)
        )

        ZStack(alignment: .topLeading) {
          Canvas { context, size in
            let y = size.height - 8
            var baseline = Path()
            baseline.move(to: CGPoint(x: 0, y: y))
            baseline.addLine(to: CGPoint(x: size.width, y: y))
            context.stroke(
              baseline,
              with: .color(MeridianPalette.muted.opacity(0.48)),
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
                with: .color(MeridianPalette.muted.opacity(major ? 0.72 : 0.36)),
                lineWidth: major ? 1.2 : 1
              )
            }

            var nowMark = Path()
            nowMark.move(to: CGPoint(x: size.width / 2, y: y - 11))
            nowMark.addLine(to: CGPoint(x: size.width / 2, y: y + 11))
            context.stroke(nowMark, with: .color(MeridianPalette.today), lineWidth: 2)
          }

          HStack {
            Text("−\(spanLabel)")
            Spacer()
            Text("Now")
              .fontWeight(.semibold)
            Spacer()
            Text("+\(spanLabel)")
          }
          .font(.caption2.monospacedDigit())
          .foregroundStyle(MeridianPalette.muted)
          .padding(.horizontal, 2)

          VStack(spacing: 1) {
            Circle()
              .fill(isExploring ? MeridianPalette.solar : MeridianPalette.today)
              .frame(width: 9, height: 9)
            Rectangle()
              .fill(isExploring ? MeridianPalette.solar : MeridianPalette.today)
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
    .accessibilityElement(children: .ignore)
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

  private var spanLabel: String {
    let days = Int((span / 86_400).rounded())
    return days == 1 ? "1 day" : "\(days) days"
  }

  private func select(at x: CGFloat, width: CGFloat, ended: Bool) {
    let reference = dragReferenceNow ?? now
    dragReferenceNow = reference
    let fraction = min(max(x / width, 0), 1)
    let offset = (Double(fraction) * 2 - 1) * span
    onSelect(reference.addingTimeInterval(offset))
    if ended {
      dragReferenceNow = nil
    }
  }
}

private struct ClockTimeText: View {
  let value: String
  let primarySize: CGFloat
  let periodSize: CGFloat

  private var pieces: (clock: String, period: String?) {
    let parts = value.split(separator: " ")
    guard let last = parts.last else { return (value, nil) }
    let period = String(last).uppercased()
    guard period == "AM" || period == "PM" else { return (value, nil) }
    return (parts.dropLast().joined(separator: " "), period)
  }

  var body: some View {
    HStack(alignment: .lastTextBaseline, spacing: primarySize > 40 ? 8 : 4) {
      Text(pieces.clock)
        .font(.system(size: primarySize, weight: .regular, design: .serif).monospacedDigit())

      if let period = pieces.period {
        Text(period)
          .font(.system(size: periodSize, weight: .regular, design: .serif))
      }
    }
    .lineLimit(1)
  }
}

private struct DaylightLane: View {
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
      .foregroundStyle(MeridianPalette.muted)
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
                  ? MeridianPalette.muted.opacity(0.16)
                  : MeridianPalette.night.opacity(0.78)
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
                with: .color(MeridianPalette.solar)
              )
            }

            if snapshot.day.condition == .unavailable {
              var unavailable = Path()
              unavailable.move(to: CGPoint(x: lane.minX, y: laneMidY))
              unavailable.addLine(to: CGPoint(x: lane.maxX, y: laneMidY))
              context.stroke(
                unavailable,
                with: .color(MeridianPalette.muted.opacity(0.5)),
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

private struct SolarBoundaryMarker: View {
  let event: SolarEvent
  let timeZone: TimeZone
  let expanded: Bool

  var body: some View {
    Image(systemName: "sun.max.fill")
      .font(.system(size: expanded ? 13 : 9, weight: .semibold))
      .foregroundStyle(MeridianPalette.solar)
      .padding(expanded ? 3 : 2)
      .background(MeridianPalette.paper, in: Circle())
      .help("\(label) \(SolarCopy.time(event.date, in: timeZone))")
      .accessibilityHidden(true)
  }

  private var label: String {
    event.kind == .sunrise ? "Sunrise" : "Sunset"
  }
}

private struct CelestialMarkerView: View {
  let marker: CelestialMarker
  let expanded: Bool

  var body: some View {
    VStack(spacing: 1) {
      Image(systemName: symbolName)
        .font(.system(size: expanded ? 10 : 8, weight: .bold))
        .foregroundStyle(marker == .sun ? MeridianPalette.solar : MeridianPalette.dusk)
        .frame(height: expanded ? 11 : 8)

      Rectangle()
        .fill(MeridianPalette.ink.opacity(0.9))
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

private enum SolarCopy {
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

private enum MeridianPalette {
  static let paper = Color(red: 0.965, green: 0.953, blue: 0.918)
  static let ink = Color(red: 0.10, green: 0.095, blue: 0.08)
  static let muted = Color(red: 0.37, green: 0.35, blue: 0.31)
  static let separator = Color(red: 0.18, green: 0.17, blue: 0.14).opacity(0.16)
  static let solar = Color(red: 0.92, green: 0.59, blue: 0.04)
  static let dusk = Color(red: 0.39, green: 0.31, blue: 0.50)
  static let night = Color(red: 0.34, green: 0.27, blue: 0.43)
  static let today = Color(red: 0.31, green: 0.39, blue: 0.25)
}
