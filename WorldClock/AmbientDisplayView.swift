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
  @State private var featuredEntryID: UUID?
  @State private var railStartIndex = 0
  @State private var visibleCardCapacity = LivingClockStripLayout.maximumVisiblePlaces
  @State private var isForecastTrayVisible = false
  @State private var forecastTrayTargetIsVisible = false
  @State private var stripHeight = AmbientWindowPositioning.idealSize.height
  @State private var forecastTransitionGeneration = 0
  @State private var isForecastWindowTransitioning = false
  @State private var isPointerInside = false

  let reviewOverrides: AmbientReviewOverrides?
  let onForecastTrayVisibilityChanged: (Bool) -> Void

  init(
    reviewOverrides: AmbientReviewOverrides? = nil,
    onForecastTrayVisibilityChanged: @escaping (Bool) -> Void = { _ in }
  ) {
    self.reviewOverrides = reviewOverrides
    self.onForecastTrayVisibilityChanged = onForecastTrayVisibilityChanged
  }

  private var world: World { applicationState.activeWorld }
  private var referenceTimeZone: TimeZone {
    world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var selectedDate: Date { applicationState.selectedDate }
  private var orderedEntries: [WorldEntry] { LivingClockRotation.navigationEntries(in: world) }
  private var orderedEntryIDs: [UUID] { orderedEntries.map(\.id) }
  private var effectiveReduceMotion: Bool {
    systemReduceMotion || reviewOverrides?.reduceMotion == true
  }
  private var effectiveIncreasedContrast: Bool {
    systemContrast == .increased || reviewOverrides?.increasedContrast == true
  }
  private var usesAccessibilityText: Bool {
    dynamicTypeSize.isAccessibilitySize || reviewOverrides?.accessibilityText == true
  }
  private var rotationIsPaused: Bool {
    LivingClockRotation.shouldPause(
      isVisible: isVisible,
      forecastTrayIsVisible: forecastTrayTargetIsVisible,
      pointerIsInside: isPointerInside,
      selectedInstantMode: applicationState.selectedInstantMode
    )
  }
  private var rotationTaskID: String {
    [
      world.id.uuidString,
      featuredEntryID?.uuidString ?? "home",
      rotationIsPaused ? "paused" : "running",
      orderedEntryIDs.map(\.uuidString).joined(separator: ","),
    ].joined(separator: "|")
  }

  var body: some View {
    GeometryReader { proxy in
      let layout = LivingClockStripLayout.resolve(
        width: proxy.size.width,
        usesAccessibilityTextSize: usesAccessibilityText
      )
      let featured = LivingClockRotation.featuredEntry(
        in: world,
        selectedEntryID: featuredEntryID
      )
      let featuredSolar = featured.map(snapshot(for:))
      let calculatedPhase = featuredSolar.map {
        AmbientDaylightClassifier.phase(at: selectedDate, snapshot: $0)
      } ?? .night
      let phase = reviewOverrides?.scene?.phase ?? calculatedPhase
      let featuredWeather = featured.map(weather(for:)) ?? .unavailable
      let scene = reviewOverrides?.scene
        ?? LivingClockSceneSelection.presentationScene(
          phase: phase,
          weather: featuredWeather
        )
      let palette = AmbientPalette.resolve(
        phase: phase,
        increasedContrast: effectiveIncreasedContrast
      )
      let chrome = AmbientChromePalette.resolve(
        phase: phase,
        increasedContrast: effectiveIncreasedContrast
      )
      let sceneCanvasHeight = max(
        stripHeight + AmbientWindowPositioning.forecastTrayHeight,
        proxy.size.height
      )

      ZStack(alignment: .top) {
        AmbientBackground(
          scene: scene,
          palette: palette
        )
        .frame(width: proxy.size.width, height: sceneCanvasHeight, alignment: .top)
        .id(scene.identifier)
        .transition(.opacity)

        VStack(spacing: 0) {
          ZStack(alignment: .top) {
            if let featured {
              topBar(featured: featured, chrome: chrome, layout: layout)
                .padding(.top, LivingClockStripLayout.topBarTopInset)
                .zIndex(1)

              cardRail(
                featuredEntryID: featured.id,
                palette: palette,
                chrome: chrome,
                layout: layout,
                availableWidth: proxy.size.width
              )
              .frame(height: layout.cardHeight)
              .padding(.top, layout.cardTopInset(in: min(stripHeight, proxy.size.height)))
            }
          }
          .padding(.horizontal, layout.horizontalInset)
          .frame(height: min(stripHeight, proxy.size.height), alignment: .top)
          .clipped()

          if isForecastTrayVisible, let featured {
            WeatherOutlookView(entry: featured, presentation: .tray)
              .environmentObject(applicationState)
              .environmentObject(weatherCoordinator)
              .transition(.opacity)
          }
        }
      }
      .frame(maxHeight: .infinity, alignment: .top)
      .clipped()
      .foregroundStyle(Color.white)
      .animation(
        effectiveReduceMotion ? nil : .easeInOut(duration: LivingClockRotation.transitionDuration),
        value: scene.identifier
      )
      .onHover { isPointerInside = $0 }
      .onChange(of: layout.visiblePlaces, initial: true) { _, visiblePlaces in
        let capacity = max(1, visiblePlaces)
        visibleCardCapacity = capacity
        guard let featuredIndex = orderedEntries.firstIndex(where: {
          $0.id == featuredEntryID
        }) else { return }
        railStartIndex = LivingClockRailNavigation.startIndexEnsuringVisible(
          featuredIndex: featuredIndex,
          currentStartIndex: railStartIndex,
          entryCount: orderedEntries.count,
          visibleCardCount: capacity
        )
      }
      .onChange(of: proxy.size.height, initial: true) { _, height in
        guard !isForecastTrayVisible, !isForecastWindowTransitioning else { return }
        stripHeight = height
      }
    }
    .frame(minWidth: 640, minHeight: 280)
    .onAppear {
      isVisible = true
      if featuredEntryID == nil {
        featuredEntryID = orderedEntries.first?.id
      }
      synchronizeWeatherActivity()
    }
    .onDisappear {
      isVisible = false
      if forecastTrayTargetIsVisible {
        onForecastTrayVisibilityChanged(false)
      }
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
    .onChange(of: weatherLocations) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: world.id) { _, _ in
      featuredEntryID = orderedEntries.first?.id
      railStartIndex = 0
    }
    .onChange(of: orderedEntryIDs) { _, ids in
      guard let featuredEntryID, ids.contains(featuredEntryID) else {
        self.featuredEntryID = ids.first
        railStartIndex = 0
        return
      }
      guard let featuredIndex = ids.firstIndex(of: featuredEntryID) else { return }
      railStartIndex = LivingClockRailNavigation.startIndexEnsuringVisible(
        featuredIndex: featuredIndex,
        currentStartIndex: railStartIndex,
        entryCount: ids.count,
        visibleCardCount: visibleCardCapacity
      )
    }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      guard isVisible else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
    .task(id: rotationTaskID) {
      guard !rotationIsPaused, orderedEntries.count > 1 else { return }
      do {
        try await Task.sleep(for: LivingClockRotation.interval)
      } catch {
        return
      }
      guard !Task.isCancelled, !rotationIsPaused else { return }
      guard let next = LivingClockRotation.nextEntryID(
        after: featuredEntryID,
        in: world
      ) else { return }
      selectFeatured(next)
    }
  }

  private func topBar(
    featured: WorldEntry,
    chrome: AmbientChromePalette,
    layout: LivingClockStripLayout
  ) -> some View {
    let hasOverflow = orderedEntries.count > layout.visiblePlaces
    return HStack(spacing: 12) {
      Menu {
        ForEach(applicationState.worlds) { candidate in
          Button {
            _ = applicationState.switchWorld(to: candidate.id)
          } label: {
            if candidate.id == applicationState.activeWorldID {
              Label(candidate.name, systemImage: "checkmark")
            } else {
              Text(candidate.name)
            }
          }
        }
      } label: {
        MeridianWorldMenuLabel(
          worldName: world.name,
          compact: false,
          accentColor: MeridianVisualStyle.accent,
          separatorColor: chrome.secondary.opacity(0.72),
          nameColor: chrome.primary
        )
      }
      .menuStyle(.button)
      .buttonStyle(.plain)
      .meridianWorldMenuChrome(
        compact: false,
        fill: chrome.fill,
        stroke: chrome.stroke
      )
      .focusEffectDisabled()
      .fixedSize(horizontal: true, vertical: false)
      .shadow(color: chrome.shadow, radius: 8, y: 2)
      .padding(.leading, hasOverflow ? 40 : 0)
      .help("Switch Worlds")
      .accessibilityLabel("Active World, \(world.name)")
      .accessibilityHint("Switch Worlds")

      Spacer(minLength: 12)

      if applicationState.selectedInstantMode == .exploring {
        Button("Return to Now") { applicationState.returnToLive() }
          .keyboardShortcut("r", modifiers: .command)
          .buttonStyle(AmbientControlButtonStyle(chrome: chrome))
          .focusEffectDisabled()
      }

      Button {
        toggleForecastTray()
      } label: {
        HStack(spacing: 7) {
          Label("Forecast", systemImage: "cloud.sun")
          Image(systemName: forecastTrayTargetIsVisible ? "chevron.up" : "chevron.down")
            .font(.system(size: 9, weight: .semibold))
            .accessibilityHidden(true)
        }
      }
      .buttonStyle(AmbientControlButtonStyle(chrome: chrome))
      .disabled(isForecastWindowTransitioning)
      .focusEffectDisabled()
      .help("\(forecastTrayTargetIsVisible ? "Hide" : "Show") the weather outlook for \(featured.city)")
      .accessibilityLabel("Forecast for \(featured.displayName)")
      .accessibilityValue(forecastTrayTargetIsVisible ? "Expanded" : "Collapsed")
    }
    .frame(height: LivingClockStripLayout.topBarHeight)
  }

  @ViewBuilder
  private func cardRail(
    featuredEntryID: UUID,
    palette: AmbientPalette,
    chrome: AmbientChromePalette,
    layout: LivingClockStripLayout,
    availableWidth: CGFloat
  ) -> some View {
    let visibleCardCount = min(orderedEntries.count, max(1, layout.visiblePlaces))
    let safeStart = min(
      railStartIndex,
      LivingClockRailNavigation.maximumStartIndex(
        entryCount: orderedEntries.count,
        visibleCardCount: visibleCardCount
      )
    )
    let visibleEntries = Array(orderedEntries.dropFirst(safeStart).prefix(visibleCardCount))
    let chevronWidth: CGFloat = orderedEntries.count > visibleCardCount ? 34 : 0
    let totalChevronWidth = chevronWidth * 2
    let totalSpacing = LivingClockStripLayout.cardSpacing * CGFloat(max(0, visibleEntries.count - 1))
    let cardWidth = max(
      150,
      (availableWidth - layout.horizontalInset * 2 - totalChevronWidth - totalSpacing - 12)
        / CGFloat(max(1, visibleEntries.count))
    )
    let previousEntryID = LivingClockRailNavigation.targetEntryID(
      from: featuredEntryID,
      direction: .backward,
      entryIDs: orderedEntryIDs
    )
    let nextEntryID = LivingClockRailNavigation.targetEntryID(
      from: featuredEntryID,
      direction: .forward,
      entryIDs: orderedEntryIDs
    )

    HStack(spacing: 6) {
      if chevronWidth > 0 {
        railChevron(
          systemName: "chevron.left",
          label: "Show previous place",
          enabled: previousEntryID != nil,
          chrome: chrome
        ) {
          guard let previousEntryID else { return }
          selectFeatured(previousEntryID)
        }
        .frame(width: chevronWidth)
      }

      HStack(spacing: LivingClockStripLayout.cardSpacing) {
        ForEach(visibleEntries) { entry in
          placeCard(
            entry,
            isHome: entry.id == world.homeEntry?.id,
            isFeatured: entry.id == featuredEntryID,
            palette: palette,
            chrome: chrome,
            height: layout.cardHeight
          )
          .frame(width: cardWidth)
        }
      }

      if chevronWidth > 0 {
        railChevron(
          systemName: "chevron.right",
          label: "Show next place",
          enabled: nextEntryID != nil,
          chrome: chrome
        ) {
          guard let nextEntryID else { return }
          selectFeatured(nextEntryID)
        }
        .frame(width: chevronWidth)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  private func railChevron(
    systemName: String,
    label: String,
    enabled: Bool,
    chrome: AmbientChromePalette,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: systemName)
        .font(.system(size: 17, weight: .semibold))
        .frame(width: 30, height: 46)
        .background(chrome.fill.opacity(enabled ? 1 : 0.36), in: Capsule())
        .overlay {
          Capsule().stroke(chrome.stroke.opacity(enabled ? 1 : 0.36), lineWidth: 1)
        }
    }
    .buttonStyle(.plain)
    .disabled(!enabled)
    .opacity(enabled ? 1 : 0.28)
    .help(label)
    .accessibilityLabel(label)
  }

  private func placeCard(
    _ entry: WorldEntry,
    isHome: Bool,
    isFeatured: Bool,
    palette: AmbientPalette,
    chrome: AmbientChromePalette,
    height: CGFloat
  ) -> some View {
    let timeZone = entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    let time = WorldTime.timeString(
      at: selectedDate,
      in: timeZone,
      clockFormat: world.viewPreferences.clockFormat
    )
    let dateLine = LivingClockCardCopy.dateLine(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: referenceTimeZone
    )
    let weatherPresentation = weather(for: entry)
    let weatherParts = AmbientWeatherCopy.components(
      for: weatherPresentation,
      units: world.viewPreferences.units,
      includesUnavailableContext: false
    )
    let solar = snapshot(for: entry)
    let phase = AmbientDaylightClassifier.phase(at: selectedDate, snapshot: solar)
    let solarLine = AmbientSolarCopy.visibleDescription(
      phase: phase,
      snapshot: solar,
      timeZone: timeZone,
      clockFormat: world.viewPreferences.clockFormat
    )
    let distance = TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: selectedDate
    )

    let card = VStack(alignment: .center, spacing: usesAccessibilityText ? 7 : 5) {
      VStack(spacing: 1) {
        HStack(spacing: 5) {
          if isHome {
            Image(systemName: "house.fill")
              .font(.system(size: 9, weight: .semibold))
              .foregroundStyle(palette.accent)
              .accessibilityHidden(true)
          }
          Text(entry.displayName.uppercased())
            .font(.system(size: usesAccessibilityText ? 17 : 14, weight: .semibold))
            .tracking(1.2)
            .lineLimit(1)
            .minimumScaleFactor(0.72)
        }

        if entry.displayName != entry.city {
          Text(entry.city.uppercased())
            .font(.system(size: usesAccessibilityText ? 12 : 10, weight: .medium))
            .tracking(0.8)
            .foregroundStyle(Color.white.opacity(0.72))
            .lineLimit(1)
            .minimumScaleFactor(0.75)
        }
      }

      ClockTimeText(
        value: time,
        primarySize: usesAccessibilityText ? 48 : 40,
        periodSize: usesAccessibilityText ? 17 : 14,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
        design: .default,
        weight: .light
      )
      .lineLimit(1)
      .minimumScaleFactor(0.68)

      Text(dateLine)
        .font(.system(size: usesAccessibilityText ? 12 : 10, weight: .semibold))
        .tracking(0.8)
        .foregroundStyle(Color.white.opacity(0.78))
        .lineLimit(1)

      weatherLine(weatherPresentation, parts: weatherParts)

      HStack(spacing: 5) {
        Image(systemName: phaseSymbol(phase))
          .symbolRenderingMode(.hierarchical)
          .foregroundStyle(palette.accent)
          .accessibilityHidden(true)
        Text(solarLine.uppercased())
          .lineLimit(1)
          .minimumScaleFactor(0.66)
      }
      .font(.system(size: usesAccessibilityText ? 11 : 9, weight: .medium))
      .tracking(0.35)
      .foregroundStyle(Color.white.opacity(0.78))
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 9)
    .frame(maxWidth: .infinity, minHeight: height, maxHeight: height, alignment: .center)
    .background(
      chrome.fill,
      in: RoundedRectangle(cornerRadius: 14, style: .continuous)
    )
    .overlay {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .stroke(
          isFeatured ? MeridianVisualStyle.livingClockSelection : chrome.stroke,
          lineWidth: isFeatured ? 2 : 1
        )
        .accessibilityHidden(true)
    }
    .shadow(
      color: isFeatured
        ? MeridianVisualStyle.livingClockSelection.opacity(0.30)
        : chrome.shadow.opacity(0.72),
      radius: isFeatured ? 10 : 8,
      y: 2
    )
    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

    return Button {
      guard !isForecastWindowTransitioning else { return }
      selectFeatured(entry.id)
    } label: {
      card
    }
    .buttonStyle(.plain)
    .animation(
      effectiveReduceMotion ? nil : .easeOut(duration: 0.16),
      value: isFeatured
    )
    .help(
      forecastTrayTargetIsVisible
        ? (isFeatured ? "\(entry.displayName) forecast is shown" : "Show \(entry.displayName) forecast")
        : (isFeatured ? "\(entry.displayName) is shown" : "Show \(entry.displayName)")
    )
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      [
        isHome ? "Home" : "Place",
        entry.displayName == entry.city ? entry.city : "\(entry.displayName), \(entry.city)",
        time,
        dateLine,
        WeatherCopy.accessibilityDescription(
          for: weatherPresentation,
          units: world.viewPreferences.units
        ),
        solarLine,
        applicationState.selectedInstantMode == .live ? "Live time" : "Exploring, \(distance)",
      ].joined(separator: ", ")
    )
    .accessibilityAddTraits(isFeatured ? .isSelected : [])
    .accessibilityHint(
      forecastTrayTargetIsVisible
        ? (isFeatured ? "Forecast currently shown" : "Shows this place's forecast")
        : (isFeatured ? "Currently shown" : "Shows this place in Living Clock")
    )
  }

  private func weatherLine(
    _ weather: WeatherPresentation,
    parts: AmbientWeatherCopy.Components
  ) -> some View {
    HStack(spacing: 5) {
      if let temperature = parts.temperature {
        Text(temperature)
          .font(.system(size: usesAccessibilityText ? 15 : 13, weight: .medium))
          .monospacedDigit()
      }

      Image(systemName: weather.reading?.symbolName ?? "cloud")
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .font(.system(size: usesAccessibilityText ? 15 : 13, weight: .regular))
        .accessibilityHidden(true)

      if parts.temperature != nil {
        Text("·")
          .foregroundStyle(Color.white.opacity(0.62))
      }

      Text(parts.detail)
        .lineLimit(1)
        .minimumScaleFactor(0.68)
    }
    .font(.system(size: usesAccessibilityText ? 13 : 11, weight: .regular))
    .foregroundStyle(Color.white.opacity(0.90))
  }

  private func phaseSymbol(_ phase: AmbientDaylightPhase) -> String {
    switch phase {
    case .day: "sun.max.fill"
    case .twilight: "sun.horizon.fill"
    case .night: "moon.fill"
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
    orderedEntries.map { WeatherLocation(coordinates: $0.coordinates) }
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

  private func toggleForecastTray() {
    guard !isForecastWindowTransitioning else { return }
    forecastTransitionGeneration &+= 1
    let generation = forecastTransitionGeneration
    let shouldOpen = !forecastTrayTargetIsVisible
    forecastTrayTargetIsVisible = shouldOpen
    isForecastWindowTransitioning = true

    if effectiveReduceMotion {
      onForecastTrayVisibilityChanged(shouldOpen)
      isForecastTrayVisible = shouldOpen
      isForecastWindowTransitioning = false
      return
    }

    if shouldOpen {
      onForecastTrayVisibilityChanged(true)
    } else {
      withAnimation(.easeOut(duration: 0.14)) {
        isForecastTrayVisible = false
      }
    }

    Task { @MainActor in
      if shouldOpen {
        try? await Task.sleep(for: .milliseconds(260))
        guard forecastTransitionGeneration == generation,
          forecastTrayTargetIsVisible
        else { return }
        withAnimation(.easeOut(duration: 0.16)) {
          isForecastTrayVisible = true
        }
        try? await Task.sleep(for: .milliseconds(170))
      } else {
        try? await Task.sleep(for: .milliseconds(150))
        guard forecastTransitionGeneration == generation,
          !forecastTrayTargetIsVisible
        else { return }
        onForecastTrayVisibilityChanged(false)
        try? await Task.sleep(for: .milliseconds(260))
      }
      guard forecastTransitionGeneration == generation else { return }
      isForecastWindowTransitioning = false
    }
  }

  private func selectFeatured(_ entryID: UUID) {
    guard let selectedIndex = orderedEntries.firstIndex(where: { $0.id == entryID }) else {
      return
    }
    featuredEntryID = entryID
    withAnimation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.28)) {
      railStartIndex = LivingClockRailNavigation.startIndexEnsuringVisible(
        featuredIndex: selectedIndex,
        currentStartIndex: railStartIndex,
        entryCount: orderedEntries.count,
        visibleCardCount: visibleCardCapacity
      )
    }
  }
}
