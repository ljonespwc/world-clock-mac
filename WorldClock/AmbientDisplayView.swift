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
  @State private var isPointerInside = false
  @State private var remoteStartIndex = 0
  @State private var visibleRemoteCapacity = 5
  @State private var isForecastTrayVisible = false
  @State private var forecastTrayTargetIsVisible = false
  @State private var stripHeight = AmbientWindowPositioning.idealSize.height
  @State private var forecastTransitionGeneration = 0
  @State private var isForecastWindowTransitioning = false
  @FocusState private var controlsFocused: Bool
  @FocusState private var placeControlsFocused: Bool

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
    !isVisible
      || isPointerInside
      || placeControlsFocused
      || controlsFocused
      || forecastTrayTargetIsVisible
      || applicationState.selectedInstantMode == .exploring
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
          ZStack {
            if let featured {
              VStack(spacing: 12) {
                topBar(featured: featured, chrome: chrome, layout: layout)
                cardRail(
                  featuredEntryID: featured.id,
                  palette: palette,
                  chrome: chrome,
                  layout: layout,
                  availableWidth: proxy.size.width
                )
                .frame(height: layout.cardHeight)
              }
              .padding(.horizontal, layout.horizontalInset)
              .padding(.top, 10)
              .padding(.bottom, 16)
            }
          }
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
      .onContinuousHover { hoverPhase in
        switch hoverPhase {
        case .active: isPointerInside = true
        case .ended: isPointerInside = false
        }
      }
      .animation(
        effectiveReduceMotion ? nil : .easeInOut(duration: LivingClockRotation.transitionDuration),
        value: scene.identifier
      )
      .onChange(of: layout.visiblePlaces, initial: true) { _, visiblePlaces in
        visibleRemoteCapacity = max(1, visiblePlaces - (world.homeEntry == nil ? 0 : 1))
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
      remoteStartIndex = 0
    }
    .onChange(of: orderedEntryIDs) { _, ids in
      guard let featuredEntryID, ids.contains(featuredEntryID) else {
        self.featuredEntryID = ids.first
        remoteStartIndex = 0
        return
      }
      remoteStartIndex = min(remoteStartIndex, max(0, ids.count - 2))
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
      VStack(alignment: .leading, spacing: 1) {
        Text("LIVING CLOCK")
          .font(.system(size: 11, weight: .semibold))
          .tracking(1.5)
        Text(world.name)
          .font(.system(size: 12, weight: .regular))
          .foregroundStyle(chrome.secondary)
          .lineLimit(1)
      }
      .foregroundStyle(chrome.primary)
      .padding(.horizontal, 10)
      .padding(.vertical, 7)
      .background {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .fill(chrome.fill)
      }
      .overlay {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .stroke(chrome.stroke, lineWidth: 1)
      }
      .shadow(color: chrome.shadow, radius: 8, y: 2)
      .padding(.leading, hasOverflow ? 40 : 0)

      Spacer(minLength: 12)

      if applicationState.selectedInstantMode == .exploring {
        Button("Return to Now") { applicationState.returnToLive() }
          .keyboardShortcut("r", modifiers: .command)
          .buttonStyle(AmbientControlButtonStyle(chrome: chrome))
          .focused($controlsFocused)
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
      .focused($controlsFocused)
      .focusEffectDisabled()
      .help("\(forecastTrayTargetIsVisible ? "Hide" : "Show") the weather outlook for \(featured.city)")
      .accessibilityLabel("Forecast for \(featured.displayName)")
      .accessibilityValue(forecastTrayTargetIsVisible ? "Expanded" : "Collapsed")
    }
    .frame(height: 42)
  }

  @ViewBuilder
  private func cardRail(
    featuredEntryID: UUID,
    palette: AmbientPalette,
    chrome: AmbientChromePalette,
    layout: LivingClockStripLayout,
    availableWidth: CGFloat
  ) -> some View {
    let home = orderedEntries.first
    let remoteEntries = Array(orderedEntries.dropFirst())
    let visibleRemoteCount = min(
      remoteEntries.count,
      max(0, layout.visiblePlaces - (home == nil ? 0 : 1))
    )
    let safeStart = min(remoteStartIndex, max(0, remoteEntries.count - visibleRemoteCount))
    let visibleRemoteEntries = Array(
      remoteEntries.dropFirst(safeStart).prefix(visibleRemoteCount)
    )
    let displayedCount = (home == nil ? 0 : 1) + visibleRemoteEntries.count
    let chevronWidth: CGFloat = remoteEntries.count > visibleRemoteCount ? 34 : 0
    let totalChevronWidth = chevronWidth * 2
    let totalSpacing = LivingClockStripLayout.cardSpacing * CGFloat(max(0, displayedCount - 1))
    let cardWidth = max(
      150,
      (availableWidth - layout.horizontalInset * 2 - totalChevronWidth - totalSpacing - 12)
        / CGFloat(max(1, displayedCount))
    )

    HStack(spacing: 6) {
      if chevronWidth > 0 {
        railChevron(
          systemName: "chevron.left",
          label: "Show previous places",
          enabled: safeStart > 0,
          chrome: chrome
        ) {
          setRemoteStart(
            LivingClockRailPaging.targetStartIndex(
              from: safeStart,
              direction: .backward,
              entryCount: remoteEntries.count,
              visibleCardCount: visibleRemoteCount
            )
          )
        }
        .frame(width: chevronWidth)
      }

      HStack(spacing: LivingClockStripLayout.cardSpacing) {
        if let home {
          placeCard(
            home,
            isHome: true,
            isFeatured: home.id == featuredEntryID,
            palette: palette,
            chrome: chrome,
            height: layout.cardHeight
          )
          .frame(width: cardWidth)
        }

        ForEach(visibleRemoteEntries) { entry in
          placeCard(
            entry,
            isHome: false,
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
          label: "Show more places",
          enabled: safeStart + visibleRemoteCount < remoteEntries.count,
          chrome: chrome
        ) {
          setRemoteStart(
            LivingClockRailPaging.targetStartIndex(
              from: safeStart,
              direction: .forward,
              entryCount: remoteEntries.count,
              visibleCardCount: visibleRemoteCount
            )
          )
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

    return Group {
      if forecastTrayTargetIsVisible {
        Button {
          guard !isForecastWindowTransitioning else { return }
          selectFeatured(entry.id)
        } label: {
          card
        }
        .buttonStyle(.plain)
        .focused($placeControlsFocused)
      } else {
        card
      }
    }
    .animation(
      effectiveReduceMotion ? nil : .easeOut(duration: 0.16),
      value: isFeatured
    )
    .help(
      forecastTrayTargetIsVisible
        ? (isFeatured ? "\(entry.displayName) forecast is shown" : "Show \(entry.displayName) forecast")
        : "\(entry.displayName)"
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
        : "Open Forecast to choose this place"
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

  private func setRemoteStart(_ index: Int) {
    withAnimation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.28)) {
      remoteStartIndex = index
    }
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
    if selectedIndex > 0 {
      let remoteIndex = selectedIndex - 1
      withAnimation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.28)) {
        remoteStartIndex = LivingClockRailPaging.startIndexEnsuringVisible(
          featuredIndex: remoteIndex,
          currentStartIndex: remoteStartIndex,
          entryCount: max(0, orderedEntries.count - 1),
          visibleCardCount: visibleRemoteCapacity
        )
      }
    }
  }
}
