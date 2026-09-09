import SwiftUI

struct HomeClockView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let entry: WorldEntry
  let selectedDate: Date
  let referenceDate: Date
  let clockFormat: ClockFormat
  let presentation: WorldSurfaceView.Presentation
  let solarSnapshot: SolarAlmanacSnapshot
  let instantMode: SelectedInstantMode
  let distanceFromNow: String
  let weather: WeatherPresentation
  let units: MeasurementUnits
  let onOpenForecast: () -> Void

  private var timeZone: TimeZone {
    entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var time: String {
    WorldTime.timeString(at: selectedDate, in: timeZone, clockFormat: clockFormat)
  }
  private var fullDate: String {
    WorldTime.fullDateString(at: selectedDate, in: timeZone)
  }
  private var heroDate: String {
    WorldTime.fullDateWithYearString(at: selectedDate, in: timeZone)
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
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 24) {
          homeIdentity
          homeSupportingDetails
            .frame(maxWidth: .infinity, alignment: .leading)
        }
      } else {
        HStack(alignment: .bottom, spacing: 48) {
          homeIdentity
          Spacer(minLength: 20)
          homeSupportingDetails
        }
      }
    }
    .padding(.leading, ExpandedPlacesStyle.horizontalInset)
    .padding(.trailing, 24)
    .padding(.vertical, 28)
    .foregroundStyle(MeridianVisualStyle.primary)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(
      "Home, \(expandedIdentityAccessibility), \(time), \(heroDate), \(instantAccessibilitySummary), \(solarAccessibilitySummary)"
    )
  }

  private var homeIdentity: some View {
    VStack(alignment: .leading, spacing: 3) {
        Text(
          Self.contextLabel(
            mode: instantMode,
            selectedDate: selectedDate,
            referenceDate: referenceDate
          )
        )
          .font(.system(size: 13, weight: .medium, design: .default))
          .tracking(1.8)
          .foregroundStyle(MeridianVisualStyle.secondary)

        Text(expandedDisplayTitle.uppercased())
          .font(.system(size: 27, weight: .medium, design: .default))
          .tracking(2.0)
          .foregroundStyle(MeridianVisualStyle.primary)
          .lineLimit(1)
          .minimumScaleFactor(0.72)

        ClockTimeText(
          value: time,
          primarySize: dynamicTypeSize.isAccessibilitySize ? 114 : 104,
          periodSize: dynamicTypeSize.isAccessibilitySize ? 40 : 36,
          customFontName: MeridianVisualStyle.clockFontName,
          periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
          design: .default,
          weight: .light
        )
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? -4 : -8)

        if instantMode == .live {
          Text(heroDate)
            .font(.system(size: 17, weight: .regular, design: .default))
            .foregroundStyle(MeridianVisualStyle.secondary)
            .offset(y: -3)
        } else {
          HStack(spacing: 10) {
            Text("\(fullDate) in \(entry.city)")
              .font(.title3)
            Text("·")
              .foregroundStyle(MeridianVisualStyle.tertiary)
            Text(distanceFromNow)
              .font(.title3.weight(.medium))
              .foregroundStyle(MeridianVisualStyle.forecast)
          }
          .offset(y: -3)
        }
    }
  }

  private var homeSupportingDetails: some View {
    VStack(alignment: .leading, spacing: 18) {
        HomeSolarSummary(
          snapshot: solarSnapshot,
          timeZone: timeZone,
          clockFormat: clockFormat
        )
        .frame(minWidth: 205, alignment: .leading)
    }
  }

  private var compactBody: some View {
    VStack(alignment: .leading, spacing: 6) {
      VStack(alignment: .leading, spacing: 2) {
        Text(
          Self.contextLabel(
            mode: instantMode,
            selectedDate: selectedDate,
            referenceDate: referenceDate
          )
        )
        .font(.system(size: 10, weight: .medium))
        .tracking(1.4)
        .foregroundStyle(MeridianVisualStyle.secondary)

        Text(expandedDisplayTitle.uppercased())
          .font(.system(size: 18, weight: .semibold))
          .tracking(1.0)
          .foregroundStyle(MeridianVisualStyle.primary)
          .lineLimit(1)
          .minimumScaleFactor(0.72)
      }
      .frame(maxWidth: .infinity, alignment: .leading)

      ClockTimeText(
        value: time,
        primarySize: dynamicTypeSize.isAccessibilitySize ? 76 : 66,
        periodSize: dynamicTypeSize.isAccessibilitySize ? 28 : 23,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
        design: .default,
        weight: .light
      )
      .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? -3 : -5)

      HStack(alignment: .center, spacing: 10) {
        Text(fullDate)
          .font(.system(size: 13, weight: .regular))
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)

        if instantMode == .exploring {
          Text("· \(distanceFromNow)")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(MeridianVisualStyle.forecast)
            .lineLimit(1)
        }

        Spacer(minLength: 4)

        weatherButton(style: .homeCompact)
      }

      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .compact
      )
    }
    .padding(.horizontal, CompactPanelStyle.horizontalInset)
    .padding(.top, 8)
    .padding(.bottom, 12)
    .accessibilityElement(children: .contain)
    .accessibilityLabel(
      "Home, \(entry.displayName), \(entry.city), \(time), \(fullDate), \(instantAccessibilitySummary), \(WeatherCopy.accessibilityDescription(for: weather, units: units)), \(solarAccessibilitySummary)"
    )
  }

  private var solarAccessibilitySummary: String {
    SolarCopy.accessibilitySummary(for: solarSnapshot, in: timeZone)
  }

  private func weatherButton(style: WeatherReadout.Style) -> some View {
    Button(action: onOpenForecast) {
      WeatherReadout(presentation: weather, units: units, style: style)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .help("Open the weather outlook for \(entry.city)")
    .accessibilityLabel("Open weather outlook for \(entry.city)")
  }

  private var instantAccessibilitySummary: String {
    instantMode == .live ? "live time" : "exploring, \(distanceFromNow)"
  }

  private var expandedIdentityAccessibility: String {
    entry.displayName == entry.city
      ? entry.city
      : "\(entry.city), labeled \(entry.displayName)"
  }

  private var expandedDisplayTitle: String {
    entry.displayName == entry.city
      ? entry.city
      : "\(entry.city) (\(entry.displayName))"
  }

  nonisolated static func contextLabel(
    mode: SelectedInstantMode,
    selectedDate: Date,
    referenceDate: Date
  ) -> String {
    guard mode == .exploring else { return "NOW IN" }

    let offset = selectedDate.timeIntervalSince(referenceDate)
    if offset < -30 { return "EARLIER IN" }
    if offset > 30 { return "LATER IN" }
    return "AT THIS TIME IN"
  }
}

struct HomeSolarSummary: View {
  let snapshot: SolarAlmanacSnapshot
  let timeZone: TimeZone
  let clockFormat: ClockFormat

  var body: some View {
    VStack(alignment: .leading, spacing: 15) {
      switch snapshot.day.condition {
      case .regular:
        solarLine(
          symbol: "sun.max",
          color: MeridianVisualStyle.solar,
          label: "Sunrise",
          detail: solarTime(snapshot.day.sunrise)
        )
        solarLine(
          symbol: "moon.fill",
          color: MeridianVisualStyle.lunar,
          label: "Sunset",
          detail: solarTime(snapshot.day.sunset)
        )
      case .polarDay:
        solarLine(
          symbol: "sun.max.fill",
          color: MeridianVisualStyle.solar,
          label: "Sun above the horizon",
          detail: "All day"
        )
      case .polarNight:
        solarLine(
          symbol: "moon.fill",
          color: MeridianVisualStyle.lunar,
          label: "Sun below the horizon",
          detail: "All day"
        )
      case .unavailable:
        solarLine(
          symbol: "questionmark.circle",
          color: MeridianVisualStyle.secondary,
          label: "Daylight information",
          detail: "Unavailable"
        )
      }
    }
    .accessibilityHidden(true)
  }

  private func solarLine(symbol: String, color: Color, label: String, detail: String) -> some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: symbol)
        .font(.system(size: 23, weight: .regular))
        .foregroundStyle(color)
        .frame(width: 28, height: 30)

      VStack(alignment: .leading, spacing: 1) {
        Text(label)
          .font(.system(size: 16, weight: .medium, design: .default))
        Text(detail)
          .font(.system(size: 16, weight: .regular, design: .default).monospacedDigit())
      }
      .foregroundStyle(MeridianVisualStyle.secondary)
    }
  }

  private func solarTime(_ date: Date?) -> String {
    guard let date else { return "—" }
    return WorldTime.timeString(at: date, in: timeZone, clockFormat: clockFormat)
  }
}

struct WorldEntryRow: View {
  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.clockSurfaceForcedIncreasedContrast) private var forcedIncreasedContrast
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
  let onOpenForecast: () -> Void
  let onMoveFocus: (Int) -> Void
  let onScrub: (Double, Date) -> Void
  let onIncrement: (Int, TimeTravelIncrement) -> Void

  private var usesIncreasedContrast: Bool {
    colorSchemeContrast == .increased || forcedIncreasedContrast
  }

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
    if entry.id == homeEntryID, offsetMode == .relativeToHome {
      return "Home"
    }
    return WorldTime.offsetLabel(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone,
      mode: offsetMode
    )
  }
  private var timeZoneAbbreviation: String {
    WorldTime.timeZoneAbbreviation(at: selectedDate, in: timeZone)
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
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 14) {
          HStack(alignment: .firstTextBaseline, spacing: 16) {
            placeColumn(expanded: true)
            Spacer(minLength: 12)
            ClockTimeText(
              value: time,
              primarySize: 40,
              periodSize: 16,
              customFontName: MeridianVisualStyle.clockFontName,
              periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
              design: .default,
              weight: .light
            )
          }
          Text("\(date) · \(relativeDay.label) · \(offset)")
            .font(.title3.weight(.medium))
          weatherButton(style: .expanded)
          DaylightLane(
            snapshot: solarSnapshot,
            selectedDate: selectedDate,
            timeZone: timeZone,
            clockFormat: clockFormat,
            style: .expanded,
            onScrub: onScrub,
            onIncrement: onIncrement
          )
        }
      } else {
        standardExpandedBody
      }
    }
    .padding(.horizontal, ExpandedPlacesStyle.horizontalInset)
    .padding(.vertical, ExpandedPlacesStyle.rowVerticalInset)
    .foregroundStyle(MeridianVisualStyle.primary)
    .background {
      if isSelected {
        MeridianVisualStyle.accent.opacity(usesIncreasedContrast ? 0.20 : 0.10)
      }
    }
    .overlay(alignment: .leading) {
      if isSelected {
        Rectangle()
          .fill(MeridianVisualStyle.accent.opacity(usesIncreasedContrast ? 1 : 0.72))
          .frame(width: usesIncreasedContrast ? 4 : 3)
          .accessibilityHidden(true)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture(perform: onSelect)
    .focusable()
    .focusEffectDisabled()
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
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { onSelect() }
  }

  private var standardExpandedBody: some View {
    HStack(alignment: .center, spacing: 18) {
      placeColumn(expanded: true)
        .frame(width: 220, alignment: .leading)

      ClockTimeText(
        value: time,
        primarySize: 42,
        periodSize: 16,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
        design: .default,
        weight: .light
      )
      .frame(width: 145, alignment: .leading)

      VStack(alignment: .leading, spacing: 2) {
        Text(relativeDay.label.uppercased())
          .font(.system(size: 14, weight: .medium, design: .default))
          .foregroundStyle(relativeDayColor)

        HStack(spacing: 6) {
          Text(timeZoneAbbreviation.uppercased())
          Text(offset)
            .monospacedDigit()
        }
          .font(.system(size: 12, weight: .medium, design: .default))
          .foregroundStyle(MeridianVisualStyle.secondary)
          .tracking(0.8)
      }
      .frame(width: 120, alignment: .leading)

      weatherButton(style: .expanded)
        .frame(width: 160, alignment: .leading)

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
  }

  private var compactBody: some View {
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        accessibilityCompactBody
      } else {
        standardCompactBody
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 8)
    .background {
      if isSelected {
        MeridianVisualStyle.accent.opacity(usesIncreasedContrast ? 0.20 : 0.10)
      }
    }
    .overlay(alignment: .leading) {
      if isSelected {
        Rectangle()
          .fill(MeridianVisualStyle.accent.opacity(usesIncreasedContrast ? 1 : 0.72))
          .frame(width: usesIncreasedContrast ? 4 : 3)
          .accessibilityHidden(true)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture(perform: onSelect)
    .focusable()
    .focusEffectDisabled()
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
    .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    .accessibilityAction { onSelect() }
  }

  private var standardCompactBody: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .center, spacing: 10) {
        placeColumn(expanded: false)
          .frame(width: CompactPanelStyle.placeColumnWidth, alignment: .leading)

        ClockTimeText(
          value: time,
          primarySize: 30,
          periodSize: 11,
          customFontName: MeridianVisualStyle.clockFontName,
          periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
          design: .default,
          weight: .light
        )
        .frame(width: 104, alignment: .leading)

        Spacer(minLength: 2)

        VStack(alignment: .trailing, spacing: 1) {
          Text(relativeDay.label.uppercased())
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(relativeDayColor)

          HStack(spacing: 4) {
            Text(timeZoneAbbreviation.uppercased())
            Text(offset).monospacedDigit()
          }
          .font(.system(size: 9, weight: .medium))
          .tracking(0.45)
          .foregroundStyle(MeridianVisualStyle.secondary)
        }
        .frame(width: 104, alignment: .trailing)
      }

      weatherButton(style: .compact)
        .frame(maxWidth: .infinity, alignment: .trailing)

      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .compact
      )
    }
  }

  private var accessibilityCompactBody: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .firstTextBaseline, spacing: 12) {
        placeColumn(expanded: false)
        Spacer(minLength: 8)
        ClockTimeText(
          value: time,
          primarySize: 36,
          periodSize: 15,
          customFontName: MeridianVisualStyle.clockFontName,
          periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
          design: .default,
          weight: .light
        )
      }
      Text("\(relativeDay.label) · \(timeZoneAbbreviation) \(offset)")
        .font(.headline.weight(.medium))
        .foregroundStyle(relativeDayColor)
      weatherButton(style: .compact)
      DaylightLane(
        snapshot: solarSnapshot,
        selectedDate: selectedDate,
        timeZone: timeZone,
        clockFormat: clockFormat,
        style: .compact
      )
    }
  }

  @ViewBuilder
  private func placeColumn(expanded: Bool) -> some View {
    if expanded {
      VStack(alignment: .leading, spacing: 2) {
        Text(entry.displayName)
          .font(.system(size: 25, weight: .medium, design: .default))
          .textCase(.uppercase)
          .tracking(0.45)
          .lineLimit(1)
          .truncationMode(.tail)

        if entry.displayName != entry.city {
          Text(entry.city)
            .font(.caption)
            .foregroundStyle(MeridianVisualStyle.secondary)
            .lineLimit(1)
            .truncationMode(.tail)
        }
      }
      .overlay(alignment: .leading) {
        if entry.id == homeEntryID {
          Image(systemName: "house")
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(MeridianVisualStyle.accent)
            .frame(width: 15, height: 15)
            .offset(x: -22)
            .accessibilityHidden(true)
        }
      }
    } else {
      VStack(alignment: .leading, spacing: 2) {
        Text(entry.displayName)
          .font(.system(size: 16, weight: .semibold, design: .default))
          .textCase(.uppercase)
          .tracking(0.45)
          .lineLimit(1)
          .minimumScaleFactor(0.88)
          .truncationMode(.tail)
          .help(entry.displayName)

        if entry.displayName != entry.city {
          Text(entry.city)
            .font(.system(size: 10, weight: .regular))
            .foregroundStyle(MeridianVisualStyle.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.88)
            .truncationMode(.tail)
            .help(entry.city)
        }
      }
    }
  }

  private var relativeDayColor: Color {
    if presentation == .window {
      return relativeDay == .today
        ? MeridianVisualStyle.live
        : MeridianVisualStyle.forecast
    }
    return relativeDay == .today ? MeridianVisualStyle.live : MeridianVisualStyle.forecast
  }

  private func weatherButton(style: WeatherReadout.Style) -> some View {
    Button(action: onOpenForecast) {
      WeatherReadout(presentation: weather, units: units, style: style)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .help("Open the weather outlook for \(entry.city)")
    .accessibilityLabel("Open weather outlook for \(entry.city)")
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
  var customFontName: String?
  var periodSpacing: CGFloat?
  var design: Font.Design = .serif
  var weight: Font.Weight = .regular

  init(
    value: String,
    primarySize: CGFloat,
    periodSize: CGFloat,
    customFontName: String? = nil,
    periodSpacing: CGFloat? = nil,
    design: Font.Design = .serif,
    weight: Font.Weight = .regular
  ) {
    self.value = value
    self.primarySize = primarySize
    self.periodSize = periodSize
    self.customFontName = customFontName
    self.periodSpacing = periodSpacing
    self.design = design
    self.weight = weight
  }

  private var pieces: (clock: String, period: String?) {
    Self.pieces(for: value)
  }

  nonisolated static func pieces(for value: String) -> (clock: String, period: String?) {
    let parts = value.split(whereSeparator: { $0.isWhitespace })
    guard let last = parts.last else { return (value, nil) }
    let period = String(last)
    guard parts.count > 1,
      !period.unicodeScalars.contains(where: CharacterSet.decimalDigits.contains)
    else { return (value, nil) }
    return (parts.dropLast().joined(separator: " "), period)
  }

  var body: some View {
    HStack(alignment: .lastTextBaseline, spacing: resolvedPeriodSpacing) {
      Text(pieces.clock)
        .font(primaryFont.monospacedDigit())

      if let period = pieces.period {
        Text(period)
          .font(periodFont)
          .textCase(.uppercase)
      }
    }
    .lineLimit(1)
  }

  private var resolvedPeriodSpacing: CGFloat {
    periodSpacing ?? (primarySize > 40 ? 8 : 4)
  }

  private var primaryFont: Font {
    if let customFontName {
      return .custom(customFontName, fixedSize: primarySize)
    }
    return .system(size: primarySize, weight: weight, design: design)
  }

  private var periodFont: Font {
    if customFontName != nil {
      return .system(size: periodSize, weight: .light, design: .default)
    }
    return .system(size: periodSize, weight: .medium, design: design)
  }
}
