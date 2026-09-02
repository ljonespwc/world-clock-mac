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
    let timeSize: CGFloat = switch layout.kind {
    case .panorama: usesAccessibilityText ? 220 : 280
    case .landscape: usesAccessibilityText ? 200 : 164
    case .compact: usesAccessibilityText ? 140 : 122
    }
    let distance = TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: selectedDate
    )

    return VStack(alignment: .leading, spacing: layout.kind == .compact ? 10 : 14) {
      if applicationState.selectedInstantMode == .exploring {
        Label("Exploring · \(distance)", systemImage: "clock.arrow.2.circlepath")
          .font(.headline.weight(.semibold))
          .foregroundStyle(palette.accent)
      }

      Text(WorldTime.timeString(
        at: selectedDate,
        in: homeTimeZone,
        clockFormat: world.viewPreferences.clockFormat
      ))
      .font(.system(size: timeSize, weight: .ultraLight, design: .serif))
      .monospacedDigit()
      .tracking(-3)
      .lineLimit(1)
      .minimumScaleFactor(0.56)
      .accessibilityHidden(true)

      Text(entry.displayName.uppercased())
        .font(.system(size: layout.kind == .panorama ? 52 : 32, weight: .regular, design: .serif))
        .tracking(layout.kind == .panorama ? 9 : 5)
        .lineLimit(1)
        .minimumScaleFactor(0.65)
        .accessibilityHidden(true)

      Text(WorldTime.fullDateString(at: selectedDate, in: homeTimeZone))
        .font(usesAccessibilityText ? .largeTitle : (layout.kind == .panorama ? .title : .title2))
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
              timeZone: homeTimeZone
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
              timeZone: homeTimeZone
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

    return VStack(alignment: .leading, spacing: compact ? 5 : 8) {
      HStack(spacing: 8) {
        Image(systemName: phase == .day ? "sun.max.fill" : (phase == .twilight ? "sun.horizon.fill" : "moon.fill"))
          .foregroundStyle(phase == .day ? palette.accent : palette.celestial)
          .accessibilityHidden(true)
        Text(entry.displayName.uppercased())
          .font((compact ? Font.headline : Font.title3).weight(.medium))
          .tracking(2.2)
          .lineLimit(1)
      }

      Text(time)
        .font(
          .system(
            size: compact ? (usesAccessibilityText ? 64 : 52) : 76,
            weight: .light,
            design: .serif
          )
        )
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)

      Text(relativeDay)
        .font((compact ? Font.subheadline : Font.body).weight(.medium))
        .foregroundStyle(palette.secondary)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("\(entry.displayName), \(time), \(relativeDay), \(phase.spokenName)")
    .accessibilitySortPriority(50 - Double(entry.order))
  }

  private func supportingLine(
    _ text: String,
    symbol: String,
    palette: AmbientPalette
  ) -> some View {
    Label(text, systemImage: symbol)
      .font(usesAccessibilityText ? .title2 : .title3)
      .foregroundStyle(palette.secondary)
      .symbolRenderingMode(.hierarchical)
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
            .buttonStyle(.borderedProminent)
            .tint(palette.accent)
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
