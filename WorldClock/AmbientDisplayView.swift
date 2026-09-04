import SwiftUI

struct AmbientDisplayView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
  @Environment(\.colorSchemeContrast) private var systemContrast
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @StateObject private var solarAlmanac = SolarAlmanacCache()
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false
  @State private var controlsVisible = false
  @FocusState private var controlsFocused: Bool

  let reviewOverrides: AmbientReviewOverrides?

  init(reviewOverrides: AmbientReviewOverrides? = nil) {
    self.reviewOverrides = reviewOverrides
  }

  private var world: World { applicationState.activeWorld }
  private var home: WorldEntry? { world.homeEntry }
  private var homeTimeZone: TimeZone { home?.timeZone ?? TimeZone(secondsFromGMT: 0)! }
  private var selectedDate: Date { applicationState.selectedDate }
  private var effectiveReduceMotion: Bool {
    systemReduceMotion || reviewOverrides?.reduceMotion == true
  }
  private var effectiveIncreasedContrast: Bool {
    systemContrast == .increased || reviewOverrides?.increasedContrast == true
  }
  private var usesAccessibilityText: Bool {
    dynamicTypeSize.isAccessibilitySize || reviewOverrides?.accessibilityText == true
  }

  var body: some View {
    GeometryReader { proxy in
      let solar = home.map(snapshot(for:))
      let phase = solar.map { AmbientDaylightClassifier.phase(at: selectedDate, snapshot: $0) }
        ?? .night
      let palette = AmbientPalette.resolve(
        phase: phase,
        increasedContrast: effectiveIncreasedContrast
      )
      let layout = AmbientLayoutDecision.resolve(
        width: proxy.size.width,
        height: proxy.size.height,
        usesAccessibilityTextSize: usesAccessibilityText
      )

      ZStack {
        AmbientBackground(
          phase: phase,
          palette: palette,
          increasedContrast: effectiveIncreasedContrast
        )

        if let home, let solar {
          content(
            home: home,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout
          )
          .padding(contentInsets(for: layout))
          .modifier(AmbientDriftModifier(reduceMotion: effectiveReduceMotion))
        }

        controls(palette: palette)
      }
      .foregroundStyle(palette.primary)
      .onContinuousHover { phase in
        switch phase {
        case .active: controlsVisible = true
        case .ended: controlsVisible = false
        }
      }
      .animation(
        effectiveReduceMotion ? nil : .easeInOut(duration: 0.7),
        value: phase
      )
    }
    .frame(minWidth: 640, minHeight: 420)
    .onAppear {
      isVisible = true
      synchronizeWeatherActivity()
    }
    .onDisappear {
      isVisible = false
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
    .onChange(of: weatherLocations) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      guard isVisible else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
  }

  @ViewBuilder
  private func content(
    home: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision
  ) -> some View {
    let remoteEntries = Array(
      world.orderedEntries
        .filter { $0.id != world.homeEntryID }
        .prefix(layout.remotePlaceLimit)
    )

    switch layout.kind {
    case .panorama:
      VStack(alignment: .leading, spacing: 28) {
        Spacer(minLength: 8)
        if phase == .night {
          HStack {
            Spacer(minLength: 0)
            homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
              .frame(maxWidth: 1_420, alignment: .leading)
          }
        } else if phase == .twilight {
          HStack {
            Spacer(minLength: 0)
            homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
              .frame(maxWidth: 1_520, alignment: .leading)
            Spacer(minLength: 0)
          }
        } else {
          homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
        }
        Spacer(minLength: 24)
        HStack(alignment: .bottom, spacing: 0) {
          ForEach(remoteEntries) { entry in
            remoteReading(entry, palette: palette, compact: false)
              .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
      }

    case .landscape:
      ViewThatFits(in: .vertical) {
        HStack(alignment: .center, spacing: 48) {
          homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
            .frame(maxWidth: .infinity, alignment: .leading)
          VStack(alignment: .leading, spacing: 24) {
            ForEach(remoteEntries) { entry in
              remoteReading(entry, palette: palette, compact: usesAccessibilityText)
            }
          }
          .frame(maxWidth: 360, alignment: .leading)
        }

        ScrollView {
          compactStack(
            home: home,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout,
            remoteEntries: remoteEntries
          )
        }
      }

    case .compact:
      if layout.usesHorizontalRemotePlaces {
        wideCompactStack(
          home: home,
          solar: solar,
          phase: phase,
          palette: palette,
          layout: layout,
          remoteEntries: remoteEntries
        )
      } else {
        ScrollView {
          compactStack(
            home: home,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout,
            remoteEntries: remoteEntries
          )
        }
      }
    }
  }

  private func wideCompactStack(
    home: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision,
    remoteEntries: [WorldEntry]
  ) -> some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .center, spacing: 30) {
        homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
          .frame(minWidth: 340, maxWidth: 510, alignment: .leading)

        Divider()
          .overlay(palette.faint)

        ForEach(remoteEntries) { entry in
          remoteReading(entry, palette: palette, compact: true)
            .frame(minWidth: 160, maxWidth: .infinity, alignment: .leading)
        }
      }
      .frame(maxWidth: .infinity)

      ScrollView(.horizontal) {
        HStack(alignment: .center, spacing: 34) {
          homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
            .frame(width: 440, alignment: .leading)

          Divider()
            .overlay(palette.faint)

          ForEach(remoteEntries) { entry in
            remoteReading(entry, palette: palette, compact: true)
              .frame(width: 220, alignment: .leading)
          }
        }
      }
    }
  }

  private func compactStack(
    home: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision,
    remoteEntries: [WorldEntry]
  ) -> some View {
    VStack(alignment: .leading, spacing: usesAccessibilityText ? 34 : 26) {
      homeReading(home, solar: solar, phase: phase, palette: palette, layout: layout)
      Divider().overlay(palette.faint)
      ForEach(remoteEntries) { entry in
        remoteReading(entry, palette: palette, compact: true)
      }
    }
  }

  private func homeReading(
    _ entry: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision
  ) -> some View {
    let weather = weather(for: entry)
    let identity = AmbientHomeIdentity.resolve(
      entry: entry,
      date: WorldTime.fullDateString(at: selectedDate, in: homeTimeZone)
    )
    let timeSize: CGFloat = switch layout.kind {
    case .panorama: usesAccessibilityText ? 220 : 280
    case .landscape: usesAccessibilityText ? 200 : 164
    case .compact: usesAccessibilityText ? 140 : 122
    }
    let periodSize: CGFloat = switch layout.kind {
    case .panorama: usesAccessibilityText ? 74 : 88
    case .landscape: usesAccessibilityText ? 68 : 54
    case .compact: usesAccessibilityText ? 48 : 42
    }
    let distance = TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: selectedDate
    )

    return VStack(alignment: .leading, spacing: layout.kind == .compact ? 10 : 14) {
      if applicationState.selectedInstantMode == .exploring {
        Label("Exploring · \(distance)", systemImage: "clock.arrow.2.circlepath")
          .font(.system(size: 15, weight: .medium))
          .textCase(.uppercase)
          .tracking(1.2)
          .foregroundStyle(palette.accent)
      }

      ClockTimeText(
        value: WorldTime.timeString(
          at: selectedDate,
          in: homeTimeZone,
          clockFormat: world.viewPreferences.clockFormat
        ),
        primarySize: timeSize,
        periodSize: periodSize,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
        design: .default,
        weight: .light
      )
        .tracking(-1.2)
        .lineLimit(1)
        .minimumScaleFactor(0.56)
        .accessibilityHidden(true)

      Text(identity.primary.uppercased())
        .font(.system(size: layout.kind == .panorama ? 38 : 28, weight: .medium))
        .tracking(layout.kind == .panorama ? 4.6 : 3.2)
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .accessibilityHidden(true)

      Text(identity.secondary.uppercased())
        .font(
          .system(
            size: usesAccessibilityText ? 28 : (layout.kind == .panorama ? 22 : 18),
            weight: .regular
          )
        )
        .foregroundStyle(palette.secondary)
        .accessibilityHidden(true)

      ViewThatFits(in: .horizontal) {
        HStack(spacing: 18) {
          supportingLine(
            AmbientWeatherCopy.visibleDescription(
              for: weather,
              units: world.viewPreferences.units
            ),
            symbol: weather.reading?.symbolName ?? "wifi.slash",
            palette: palette
          )
          supportingLine(
            AmbientSolarCopy.visibleDescription(
              phase: phase,
              snapshot: solar,
              timeZone: homeTimeZone,
              clockFormat: world.viewPreferences.clockFormat
            ),
            symbol: phase == .day ? "sun.max" : (phase == .twilight ? "sun.horizon" : "moon.stars"),
            palette: palette
          )
        }

        VStack(alignment: .leading, spacing: 9) {
          supportingLine(
            AmbientWeatherCopy.visibleDescription(
              for: weather,
              units: world.viewPreferences.units
            ),
            symbol: weather.reading?.symbolName ?? "wifi.slash",
            palette: palette
          )
          supportingLine(
            AmbientSolarCopy.visibleDescription(
              phase: phase,
              snapshot: solar,
              timeZone: homeTimeZone,
              clockFormat: world.viewPreferences.clockFormat
            ),
            symbol: phase == .day ? "sun.max" : (phase == .twilight ? "sun.horizon" : "moon.stars"),
            palette: palette
          )
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      AmbientAccessibility.homeLabel(
        entry: entry,
        selectedDate: selectedDate,
        clockFormat: world.viewPreferences.clockFormat,
        phase: phase,
        solar: solar,
        weather: weather,
        units: world.viewPreferences.units,
        mode: applicationState.selectedInstantMode,
        distanceFromNow: distance
      )
    )
    .accessibilitySortPriority(100)
  }

  private func remoteReading(
    _ entry: WorldEntry,
    palette: AmbientPalette,
    compact: Bool
  ) -> some View {
    let timeZone = entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    let time = WorldTime.timeString(
      at: selectedDate,
      in: timeZone,
      clockFormat: world.viewPreferences.clockFormat
    )
    let relativeDay = WorldTime.relativeDay(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone
    ).label
    let solar = snapshot(for: entry)
    let phase = AmbientDaylightClassifier.phase(at: selectedDate, snapshot: solar)
    let weather = weather(for: entry)
    let periodSize: CGFloat = compact ? (usesAccessibilityText ? 22 : 18) : 25

    return VStack(alignment: .leading, spacing: compact ? 5 : 8) {
      HStack(spacing: 8) {
        Image(systemName: phase == .day ? "sun.max.fill" : (phase == .twilight ? "sun.horizon.fill" : "moon.fill"))
          .foregroundStyle(phase == .day ? palette.accent : palette.celestial)
          .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 1) {
          Text(entry.displayName.uppercased())
            .font(.system(size: compact ? 15 : 17, weight: .semibold))
            .tracking(1.5)
            .lineLimit(1)

          if entry.displayName != entry.city {
            Text(entry.city.uppercased())
              .font(.system(size: compact ? 10 : 11, weight: .medium))
              .tracking(1.0)
              .foregroundStyle(palette.secondary)
              .lineLimit(1)
          }
        }
      }

      ClockTimeText(
        value: time,
        primarySize: compact ? (usesAccessibilityText ? 64 : 54) : 80,
        periodSize: periodSize,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
        design: .default,
        weight: .light
      )
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)

      ViewThatFits(in: .horizontal) {
        HStack(spacing: 12) {
          remoteDayLabel(relativeDay, palette: palette, compact: compact)
          remoteWeatherLine(weather, palette: palette, compact: compact)
        }

        VStack(alignment: .leading, spacing: 5) {
          remoteDayLabel(relativeDay, palette: palette, compact: compact)
          remoteWeatherLine(weather, palette: palette, compact: compact)
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      AmbientAccessibility.remoteLabel(
        entry: entry,
        time: time,
        relativeDay: relativeDay,
        phase: phase,
        weather: weather,
        units: world.viewPreferences.units
      )
    )
    .accessibilitySortPriority(50 - Double(entry.order))
  }

  private func remoteDayLabel(
    _ relativeDay: String,
    palette: AmbientPalette,
    compact: Bool
  ) -> some View {
    Text(relativeDay.uppercased())
      .font(.system(size: compact ? 12 : 14, weight: .medium))
      .tracking(1.0)
      .foregroundStyle(palette.secondary)
      .lineLimit(1)
  }

  private func remoteWeatherLine(
    _ weather: WeatherPresentation,
    palette: AmbientPalette,
    compact: Bool
  ) -> some View {
    HStack(spacing: compact ? 5 : 6) {
      Image(systemName: weather.reading?.symbolName ?? "wifi.slash")
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .font(.system(size: compact ? 14 : 16, weight: .regular))
        .accessibilityHidden(true)

      Text(
        AmbientWeatherCopy.remoteDescription(
          for: weather,
          units: world.viewPreferences.units
        )
      )
      .font(.system(size: compact ? 12 : 14, weight: .regular))
      .foregroundStyle(palette.secondary)
      .lineLimit(1)
      .minimumScaleFactor(0.72)
    }
  }

  private func supportingLine(
    _ text: String,
    symbol: String,
    palette: AmbientPalette
  ) -> some View {
    Label(text, systemImage: symbol)
      .font(.system(size: usesAccessibilityText ? 28 : 22, weight: .regular))
      .symbolRenderingMode(.palette)
      .foregroundStyle(palette.accent, palette.secondary)
      .lineLimit(usesAccessibilityText ? 3 : 2)
  }

  @ViewBuilder
  private func controls(palette: AmbientPalette) -> some View {
    VStack {
      HStack {
        Spacer()
        if applicationState.selectedInstantMode == .exploring {
          Button("Return to Now") { applicationState.returnToLive() }
            .keyboardShortcut("r", modifiers: .command)
            .buttonStyle(AmbientControlButtonStyle(palette: palette))
            .focused($controlsFocused)
        }
      }
      Spacer()
    }
    .padding(24)
    .opacity(controlsVisible || controlsFocused || applicationState.selectedInstantMode == .exploring ? 1 : 0)
    .animation(effectiveReduceMotion ? nil : .easeOut(duration: 0.22), value: controlsVisible)
  }

  private func contentInsets(for layout: AmbientLayoutDecision) -> EdgeInsets {
    switch layout.kind {
    case .panorama: EdgeInsets(top: 62, leading: 76, bottom: 58, trailing: 76)
    case .landscape: EdgeInsets(top: 48, leading: 52, bottom: 42, trailing: 52)
    case .compact: EdgeInsets(top: 38, leading: 34, bottom: 34, trailing: 34)
    }
  }

  private func snapshot(for entry: WorldEntry) -> SolarAlmanacSnapshot {
    solarAlmanac.snapshot(
      at: selectedDate,
      entry: entry,
      timeZone: entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    )
  }

  private var weatherLocations: [WeatherLocation] {
    world.orderedEntries.map { WeatherLocation(coordinates: $0.coordinates) }
  }

  private func weather(for entry: WorldEntry) -> WeatherPresentation {
    weatherCoordinator.presentation(
      for: entry.coordinates,
      mode: applicationState.selectedInstantMode,
      selectedDate: selectedDate,
      now: applicationState.currentDate
    )
  }

  private func synchronizeWeatherActivity() {
    guard isVisible else {
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
      return
    }
    weatherCoordinator.activate(
      consumer: weatherConsumerID,
      locations: weatherLocations,
      mode: applicationState.selectedInstantMode
    )
  }
}
