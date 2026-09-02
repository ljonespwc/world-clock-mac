import SwiftUI

struct HomeClockView: View {
  let entry: WorldEntry
  let selectedDate: Date
  let clockFormat: ClockFormat
  let presentation: WorldSurfaceView.Presentation
  @Binding var offsetModeBinding: OffsetMode
  let solarSnapshot: SolarAlmanacSnapshot
  let instantMode: SelectedInstantMode
  let distanceFromNow: String
  let weather: WeatherPresentation
  let units: MeasurementUnits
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
          instantMode == .live ? "Now in \(entry.displayName)" : "Forecast at a shared moment"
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
            Text("\(fullDate) in \(entry.displayName)")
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

        WeatherReadout(presentation: weather, units: units, style: .homeExpanded)
          .frame(minWidth: 190, alignment: .leading)

        WeatherModeSummary(mode: instantMode)
          .frame(minWidth: 190, alignment: .leading)

        HomeSolarSummary(snapshot: solarSnapshot, timeZone: timeZone)
          .frame(minWidth: 190, alignment: .leading)
      }
      .padding(.bottom, 8)
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 24)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "Home, \(entry.displayName), \(entry.city), \(time), \(fullDate), \(instantAccessibilitySummary), \(WeatherCopy.accessibilityDescription(for: weather, units: units)), \(solarAccessibilitySummary)"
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

      HStack(spacing: 5) {
        Text(entry.displayName)
          .font(.body)
        Text("·")
          .foregroundStyle(MeridianPalette.muted)
        WeatherReadout(presentation: weather, units: units, style: .homeCompact)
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
    .padding(.vertical, 14)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "Home, \(entry.displayName), \(entry.city), \(time), \(fullDate), \(instantAccessibilitySummary), \(WeatherCopy.accessibilityDescription(for: weather, units: units)), \(solarAccessibilitySummary)"
    )
  }

  private var solarAccessibilitySummary: String {
    SolarCopy.accessibilitySummary(for: solarSnapshot, in: timeZone)
  }

  private var instantAccessibilitySummary: String {
    instantMode == .live ? "live time" : "exploring, \(distanceFromNow)"
  }
}

struct HomeSolarSummary: View {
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

struct WorldEntryRow: View {
  let entry: WorldEntry
  let homeEntryID: UUID
  let selectedDate: Date
  let homeTimeZone: TimeZone
  let clockFormat: ClockFormat
  let offsetMode: OffsetMode
  let presentation: WorldSurfaceView.Presentation
  let solarSnapshot: SolarAlmanacSnapshot
  let weather: WeatherPresentation
  let units: MeasurementUnits
  let isSelected: Bool
  let focusBinding: FocusState<UUID?>.Binding
  let onSelect: () -> Void
  let onMoveFocus: (Int) -> Void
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
        .frame(width: 180, alignment: .leading)

      VStack(alignment: .leading, spacing: 2) {
        ClockTimeText(value: time, primarySize: 34, periodSize: 18)
        Text(date)
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }
      .frame(width: 145, alignment: .leading)

      Text(relativeDay.label)
        .font(.body.weight(.medium))
        .foregroundStyle(relativeDayColor)
        .frame(width: 72, alignment: .leading)

      Text(offset)
        .font(.callout.monospacedDigit().weight(.medium))
        .foregroundStyle(MeridianPalette.muted)
        .frame(width: 72, alignment: .leading)

      WeatherReadout(presentation: weather, units: units, style: .expanded)
        .frame(width: 140, alignment: .leading)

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
    .background { WeatherAtmosphericWash(presentation: weather) }
    .overlay {
      if isSelected {
        MeridianPalette.solar.opacity(0.09).allowsHitTesting(false)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture(perform: onSelect)
    .focusable()
    .focused(focusBinding, equals: entry.id)
    .onKeyPress(keys: [.upArrow, .downArrow, .return, .space]) { keyPress in
      switch keyPress.key {
      case .upArrow: onMoveFocus(-1)
      case .downArrow: onMoveFocus(1)
      default: onSelect()
      }
      return .handled
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel(accessibilityLabel)
    .accessibilityAddTraits(.isButton)
    .accessibilityAction { onSelect() }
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

      HStack(spacing: 8) {
        WeatherReadout(presentation: weather, units: units, style: .compact)
        Spacer(minLength: 8)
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
    .background {
      if isSelected {
        MeridianPalette.solar.opacity(0.13)
      }
    }
    .overlay(alignment: .leading) {
      if isSelected {
        Rectangle()
          .fill(MeridianPalette.solar)
          .frame(width: 3)
          .accessibilityHidden(true)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture(perform: onSelect)
    .focusable()
    .focused(focusBinding, equals: entry.id)
    .onKeyPress(keys: [.upArrow, .downArrow, .return, .space]) { keyPress in
      switch keyPress.key {
      case .upArrow: onMoveFocus(-1)
      case .downArrow: onMoveFocus(1)
      default: onSelect()
      }
      return .handled
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilityLabel)
    .accessibilityAddTraits(.isButton)
    .accessibilityAction { onSelect() }
  }

  private func placeColumn(expanded: Bool) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack(alignment: .center, spacing: 6) {
        Text(entry.displayName)
          .font(
            .system(
              size: expanded ? 27 : 19,
              weight: .regular,
              design: .serif
            )
          )
          .lineLimit(1)
          .truncationMode(.tail)

        if entry.id == homeEntryID {
          Image(systemName: "house.fill")
            .font(.system(size: expanded ? 11 : 9, weight: .medium))
            .foregroundStyle(MeridianPalette.solar)
            .frame(width: expanded ? 14 : 12, height: expanded ? 14 : 12)
            .accessibilityHidden(true)
        }
      }

      if entry.displayName != entry.city {
        Text(entry.city)
          .font(expanded ? .caption : .footnote)
          .foregroundStyle(MeridianPalette.muted)
          .lineLimit(1)
          .truncationMode(.tail)
      }
    }
  }

  private var relativeDayColor: Color {
    relativeDay == .today ? MeridianPalette.today : MeridianPalette.dusk
  }

  private var accessibilityLabel: String {
    let customCity = entry.displayName == entry.city ? "" : ", \(entry.city)"
    let home = entry.id == homeEntryID ? ", home" : ""
    return "\(entry.displayName)\(customCity)\(home), \(time), \(relativeDay.label), \(date), \(offset), \(WeatherCopy.accessibilityDescription(for: weather, units: units)), \(SolarCopy.accessibilitySummary(for: solarSnapshot, in: timeZone))"
  }
}

struct ClockTimeText: View {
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
