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
  @State private var featuredEntryID: UUID?
  @State private var isPointerInside = false
  @State private var panoramaRailAnchorID: UUID?
  @FocusState private var controlsFocused: Bool
  @FocusState private var placeControlsFocused: Bool

  let reviewOverrides: AmbientReviewOverrides?

  init(reviewOverrides: AmbientReviewOverrides? = nil) {
    self.reviewOverrides = reviewOverrides
  }

  private var world: World { applicationState.activeWorld }
  private var referenceTimeZone: TimeZone {
    world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var selectedDate: Date { applicationState.selectedDate }
  private var orderedEntryIDs: [UUID] { world.orderedEntries.map(\.id) }
  private var rotationIsPaused: Bool {
    !isVisible
      || isPointerInside
      || placeControlsFocused
      || controlsFocused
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
      let featured = LivingClockRotation.featuredEntry(
        in: world,
        selectedEntryID: featuredEntryID
      )
      let solar = featured.map(snapshot(for:))
      let calculatedPhase = solar.map {
        AmbientDaylightClassifier.phase(at: selectedDate, snapshot: $0)
      }
        ?? .night
      let phase = reviewOverrides?.scene?.phase ?? calculatedPhase
      let featuredWeather = featured.map(weather(for:)) ?? .unavailable
      let scene = reviewOverrides?.scene
        ?? LivingClockSceneSelection.resolve(phase: phase, weather: featuredWeather)
      let palette = AmbientPalette.resolve(
        phase: phase,
        increasedContrast: effectiveIncreasedContrast
      )
      let layout = AmbientLayoutDecision.resolve(
        width: proxy.size.width,
        height: proxy.size.height,
        usesAccessibilityTextSize: usesAccessibilityText
      )
      let insets = contentInsets(for: layout)

      ZStack {
        AmbientBackground(
          phase: phase,
          scene: scene,
          palette: palette,
          increasedContrast: effectiveIncreasedContrast
        )
        .id(scene?.identifier ?? "neutral-\(phase.rawValue)")
        .transition(.opacity)

        if let featured, let solar {
          content(
            featured: featured,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout,
            usesEnvironmentalScene: scene != nil,
            availableWidth: max(1, proxy.size.width - insets.leading - insets.trailing)
          )
          .padding(insets)
          .modifier(AmbientDriftModifier(reduceMotion: effectiveReduceMotion))
          .shadow(
            color: scene?.foregroundTone == .light ? Color.black.opacity(0.52) : .clear,
            radius: 2,
            x: 0,
            y: 1
          )
        }

        controls(palette: palette)
      }
      .foregroundStyle(palette.primary)
      .onContinuousHover { phase in
        switch phase {
        case .active:
          controlsVisible = true
          isPointerInside = true
        case .ended:
          controlsVisible = false
          isPointerInside = false
        }
      }
      .animation(
        effectiveReduceMotion ? nil : .easeInOut(duration: 0.7),
        value: phase
      )
      .animation(
        effectiveReduceMotion
          ? nil
          : .easeInOut(duration: LivingClockRotation.transitionDuration),
        value: featured?.id
      )
      .animation(
        effectiveReduceMotion
          ? nil
          : .easeInOut(duration: LivingClockRotation.transitionDuration),
        value: scene?.identifier
      )
    }
    .frame(minWidth: 640, minHeight: 420)
    .onAppear {
      isVisible = true
      if featuredEntryID == nil {
        featuredEntryID = world.homeEntry?.id ?? world.orderedEntries.first?.id
      }
      synchronizeWeatherActivity()
    }
    .onDisappear {
      isVisible = false
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
    .onChange(of: weatherLocations) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: world.id) { _, _ in
      featuredEntryID = world.homeEntry?.id ?? world.orderedEntries.first?.id
      panoramaRailAnchorID = nil
    }
    .onChange(of: orderedEntryIDs) { _, ids in
      if let panoramaRailAnchorID, !ids.contains(panoramaRailAnchorID) {
        self.panoramaRailAnchorID = nil
      }
      guard let featuredEntryID, ids.contains(featuredEntryID) else {
        self.featuredEntryID = world.homeEntry?.id ?? ids.first
        return
      }
    }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      guard isVisible else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
    .task(id: rotationTaskID) {
      guard !rotationIsPaused, world.orderedEntries.count > 1 else { return }
      do {
        try await Task.sleep(for: LivingClockRotation.interval)
      } catch {
        return
      }
      guard !Task.isCancelled, !rotationIsPaused else { return }
      guard let next = LivingClockRotation.nextEntryID(
        after: featuredEntryID,
        in: world
      ) else {
        return
      }
      selectFeatured(next)
    }
  }

  @ViewBuilder
  private func content(
    featured: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision,
    usesEnvironmentalScene: Bool,
    availableWidth: CGFloat
  ) -> some View {
    let navigationEntries = LivingClockRotation.navigationEntries(in: world)

    switch layout.kind {
    case .panorama:
      VStack(alignment: .leading, spacing: 28) {
        Spacer(minLength: 8)
        switch AmbientHeroPlacement.resolve(
          phase: phase,
          usesEnvironmentalScene: usesEnvironmentalScene
        ) {
        case .trailing:
          HStack {
            Spacer(minLength: 0)
            featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
              .frame(maxWidth: 1_420, alignment: .leading)
          }
        case .centered:
          HStack {
            Spacer(minLength: 0)
            featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
              .frame(maxWidth: 1_520, alignment: .leading)
            Spacer(minLength: 0)
          }
        case .leading:
          featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
            .frame(maxWidth: 1_520, alignment: .leading)
        }
        Spacer(minLength: 24)
        panoramaPlaceRail(
          entries: navigationEntries,
          featuredEntryID: featured.id,
          palette: palette,
          visibleLimit: layout.remotePlaceLimit + 1,
          availableWidth: availableWidth
        )
      }

    case .landscape:
      ViewThatFits(in: .vertical) {
        HStack(alignment: .center, spacing: 48) {
          featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
            .frame(maxWidth: .infinity, alignment: .leading)
          VStack(alignment: .leading, spacing: 24) {
            ForEach(navigationEntries) { entry in
              selectablePlaceReading(
                entry,
                isFeatured: entry.id == featured.id,
                palette: palette,
                compact: usesAccessibilityText
              )
            }
          }
          .frame(maxWidth: 360, alignment: .leading)
        }

        ScrollView {
          compactStack(
            featured: featured,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout,
            navigationEntries: navigationEntries
          )
        }
      }

    case .compact:
      if layout.usesHorizontalRemotePlaces {
        wideCompactStack(
          featured: featured,
          solar: solar,
          phase: phase,
          palette: palette,
          layout: layout,
          navigationEntries: navigationEntries
        )
      } else {
        ScrollView {
          compactStack(
            featured: featured,
            solar: solar,
            phase: phase,
            palette: palette,
            layout: layout,
            navigationEntries: navigationEntries
          )
        }
      }
    }
  }

  private func wideCompactStack(
    featured: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision,
    navigationEntries: [WorldEntry]
  ) -> some View {
    ViewThatFits(in: .horizontal) {
      HStack(alignment: .center, spacing: 30) {
        featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
          .frame(minWidth: 340, maxWidth: 510, alignment: .leading)

        Divider()
          .overlay(palette.faint)

        ForEach(navigationEntries) { entry in
          selectablePlaceReading(
            entry,
            isFeatured: entry.id == featured.id,
            palette: palette,
            compact: true
          )
            .frame(minWidth: 160, maxWidth: .infinity, alignment: .center)
        }
      }
      .frame(maxWidth: .infinity)

      ScrollView(.horizontal) {
        HStack(alignment: .center, spacing: 34) {
          featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
            .frame(width: 440, alignment: .leading)

          Divider()
            .overlay(palette.faint)

          ForEach(navigationEntries) { entry in
            selectablePlaceReading(
              entry,
              isFeatured: entry.id == featured.id,
              palette: palette,
              compact: true
            )
              .frame(width: 220, alignment: .center)
          }
        }
      }
    }
  }

  private func compactStack(
    featured: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision,
    navigationEntries: [WorldEntry]
  ) -> some View {
    VStack(alignment: .leading, spacing: usesAccessibilityText ? 34 : 26) {
      featuredReading(featured, solar: solar, phase: phase, palette: palette, layout: layout)
      Divider().overlay(palette.faint)
      ForEach(navigationEntries) { entry in
        selectablePlaceReading(
          entry,
          isFeatured: entry.id == featured.id,
          palette: palette,
          compact: true
        )
      }
    }
  }

  private func featuredReading(
    _ entry: WorldEntry,
    solar: SolarAlmanacSnapshot,
    phase: AmbientDaylightPhase,
    palette: AmbientPalette,
    layout: AmbientLayoutDecision
  ) -> some View {
    let weather = weather(for: entry)
    let featuredTimeZone = entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    let identity = AmbientHomeIdentity.resolve(
      entry: entry,
      date: WorldTime.fullDateString(at: selectedDate, in: featuredTimeZone)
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

    return VStack(alignment: .leading, spacing: layout.kind == .compact ? 10 : 12) {
      if applicationState.selectedInstantMode == .exploring {
        Label("Exploring · \(distance)", systemImage: "clock.arrow.2.circlepath")
          .font(.system(size: 15, weight: .medium))
          .textCase(.uppercase)
          .tracking(1.2)
          .foregroundStyle(palette.accent)
      }

      VStack(alignment: .leading, spacing: layout.kind == .compact ? 3 : 5) {
        ClockTimeText(
          value: WorldTime.timeString(
            at: selectedDate,
            in: featuredTimeZone,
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
          .padding(.bottom, layout.kind == .panorama ? -18 : -6)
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
      }

      ViewThatFits(in: .horizontal) {
        HStack(spacing: 18) {
          featuredWeatherLine(weather, palette: palette)
          supportingLine(
            AmbientSolarCopy.visibleDescription(
              phase: phase,
              snapshot: solar,
              timeZone: featuredTimeZone,
              clockFormat: world.viewPreferences.clockFormat
            ),
            symbol: phase == .day ? "sun.max" : (phase == .twilight ? "sun.horizon" : "moon.stars"),
            palette: palette
          )
        }

        VStack(alignment: .leading, spacing: 9) {
          featuredWeatherLine(weather, palette: palette)
          supportingLine(
            AmbientSolarCopy.visibleDescription(
              phase: phase,
              snapshot: solar,
              timeZone: featuredTimeZone,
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
      AmbientAccessibility.featuredLabel(
        entry: entry,
        isHome: entry.id == world.homeEntryID,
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
    .id(entry.id)
    .transition(.opacity)
  }

  @ViewBuilder
  private func panoramaPlaceRail(
    entries: [WorldEntry],
    featuredEntryID: UUID,
    palette: AmbientPalette,
    visibleLimit: Int,
    availableWidth: CGFloat
  ) -> some View {
    if entries.count <= visibleLimit {
      HStack(alignment: .bottom, spacing: 0) {
        ForEach(entries) { entry in
          selectablePlaceReading(
            entry,
            isFeatured: entry.id == featuredEntryID,
            palette: palette,
            compact: false
          )
          .frame(maxWidth: .infinity, alignment: .center)
        }
      }
    } else {
      let visibleCardCount = LivingClockRailPaging.visibleCardCount(
        availableWidth: availableWidth,
        maximumVisibleCount: visibleLimit
      )
      let cardWidth = LivingClockRailPaging.cardWidth(
        availableWidth: availableWidth,
        visibleCardCount: visibleCardCount
      )
      let currentStartIndex = panoramaRailAnchorID.flatMap { anchorID in
        entries.firstIndex(where: { $0.id == anchorID })
      } ?? 0
      let maximumStartIndex = LivingClockRailPaging.maximumStartIndex(
        entryCount: entries.count,
        visibleCardCount: visibleCardCount
      )

      ScrollView(.horizontal) {
        HStack(alignment: .bottom, spacing: LivingClockRailPaging.cardSpacing) {
          ForEach(entries) { entry in
            selectablePlaceReading(
              entry,
              isFeatured: entry.id == featuredEntryID,
              palette: palette,
              compact: false
            )
            .frame(width: cardWidth, alignment: .center)
          }
        }
        .scrollTargetLayout()
      }
      .scrollIndicators(.hidden)
      .scrollTargetBehavior(.viewAligned)
      .scrollPosition(id: $panoramaRailAnchorID, anchor: .leading)
      .overlay(alignment: .leading) {
        if currentStartIndex > 0 {
          panoramaRailChevron(
            direction: .backward,
            entries: entries,
            currentStartIndex: currentStartIndex,
            visibleCardCount: visibleCardCount
          )
          .offset(x: -52)
        }
      }
      .overlay(alignment: .trailing) {
        if currentStartIndex < maximumStartIndex {
          panoramaRailChevron(
            direction: .forward,
            entries: entries,
            currentStartIndex: currentStartIndex,
            visibleCardCount: visibleCardCount
          )
          .offset(x: 52)
        }
      }
      .onChange(of: featuredEntryID) { _, newFeaturedID in
        guard let featuredIndex = entries.firstIndex(where: { $0.id == newFeaturedID }) else {
          return
        }
        let targetIndex = LivingClockRailPaging.startIndexEnsuringVisible(
          featuredIndex: featuredIndex,
          currentStartIndex: currentStartIndex,
          entryCount: entries.count,
          visibleCardCount: visibleCardCount
        )
        guard targetIndex != currentStartIndex else { return }
        setPanoramaRailAnchor(entries[targetIndex].id)
      }
    }
  }

  private func panoramaRailChevron(
    direction: LivingClockRailPaging.Direction,
    entries: [WorldEntry],
    currentStartIndex: Int,
    visibleCardCount: Int
  ) -> some View {
    let targetIndex = LivingClockRailPaging.targetStartIndex(
      from: currentStartIndex,
      direction: direction,
      entryCount: entries.count,
      visibleCardCount: visibleCardCount
    )
    let movesBackward = direction == .backward

    return Button {
      setPanoramaRailAnchor(entries[targetIndex].id)
    } label: {
      Image(systemName: movesBackward ? "chevron.left" : "chevron.right")
        .font(.system(size: 18, weight: .semibold))
        .foregroundStyle(Color.white.opacity(0.96))
        .frame(width: 42, height: 42)
        .background(Color.black.opacity(0.44), in: Circle())
        .overlay {
          Circle()
            .stroke(Color.white.opacity(0.22), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.34), radius: 8, y: 2)
        .contentShape(Circle())
    }
    .buttonStyle(.plain)
    .help(movesBackward ? "Show previous places" : "Show more places")
    .accessibilityLabel(movesBackward ? "Show previous places" : "Show more places")
  }

  private func setPanoramaRailAnchor(_ id: UUID) {
    withAnimation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.34)) {
      panoramaRailAnchorID = id
    }
  }

  private func selectablePlaceReading(
    _ entry: WorldEntry,
    isFeatured: Bool,
    palette: AmbientPalette,
    compact: Bool
  ) -> some View {
    Button {
      selectFeatured(entry.id)
    } label: {
      remoteReading(
        entry,
        isFeatured: isFeatured,
        palette: palette,
        compact: compact
      )
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .focused($placeControlsFocused)
    .help(
      isFeatured
        ? "\(entry.displayName) is featured"
        : "Show \(entry.displayName) in Living Clock"
    )
    .accessibilityAddTraits(isFeatured ? .isSelected : [])
    .accessibilityHint(
      isFeatured
        ? "Currently featured"
        : "Makes this place the featured Living Clock scene"
    )
  }

  private func remoteReading(
    _ entry: WorldEntry,
    isFeatured: Bool,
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
      homeTimeZone: referenceTimeZone
    ).label
    let solar = snapshot(for: entry)
    let phase = AmbientDaylightClassifier.phase(at: selectedDate, snapshot: solar)
    let weather = weather(for: entry)
    let periodSize: CGFloat = compact ? (usesAccessibilityText ? 22 : 18) : 25

    return VStack(alignment: .center, spacing: compact ? 5 : 8) {
      VStack(alignment: .center, spacing: 1) {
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
      .overlay(alignment: .leading) {
        Image(systemName: phase == .day ? "sun.max.fill" : (phase == .twilight ? "sun.horizon.fill" : "moon.fill"))
          .symbolRenderingMode(.hierarchical)
          .foregroundStyle(palette.secondary)
          .offset(x: compact ? -20 : -23)
          .accessibilityHidden(true)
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

        VStack(alignment: .center, spacing: 5) {
          remoteDayLabel(relativeDay, palette: palette, compact: compact)
          remoteWeatherLine(weather, palette: palette, compact: compact)
        }
      }

      RoundedRectangle(cornerRadius: 2, style: .continuous)
        .fill(palette.accent)
        .frame(width: compact ? 108 : 136, height: compact ? 3 : 4)
        .padding(.top, compact ? 4 : 6)
        .opacity(isFeatured ? 1 : 0)
        .accessibilityHidden(true)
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
    let parts = AmbientWeatherCopy.components(
      for: weather,
      units: world.viewPreferences.units,
      includesUnavailableContext: false
    )

    return HStack(spacing: compact ? 5 : 6) {
      if let temperature = parts.temperature {
        Text(temperature)
          .foregroundStyle(palette.secondary)
      }

      Image(systemName: weather.reading?.symbolName ?? "wifi.slash")
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .font(.system(size: compact ? 14 : 16, weight: .regular))
        .accessibilityHidden(true)

      if parts.temperature != nil {
        Text("·")
          .foregroundStyle(palette.secondary)
      }

      Text(parts.detail)
        .foregroundStyle(palette.secondary)
    }
    .font(.system(size: compact ? 12 : 14, weight: .regular))
    .lineLimit(1)
    .minimumScaleFactor(0.72)
  }

  private func featuredWeatherLine(
    _ weather: WeatherPresentation,
    palette: AmbientPalette
  ) -> some View {
    let parts = AmbientWeatherCopy.components(
      for: weather,
      units: world.viewPreferences.units,
      includesUnavailableContext: true
    )

    return HStack(spacing: 7) {
      if let temperature = parts.temperature {
        Text(temperature)
          .foregroundStyle(palette.secondary)
      }

      Image(systemName: weather.reading?.symbolName ?? "wifi.slash")
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .accessibilityHidden(true)

      if parts.temperature != nil {
        Text("·")
          .foregroundStyle(palette.secondary)
      }

      Text(parts.detail)
        .foregroundStyle(palette.secondary)
    }
    .font(.system(size: usesAccessibilityText ? 28 : 22, weight: .regular))
    .lineLimit(usesAccessibilityText ? 3 : 2)
  }

  private func supportingLine(
    _ text: String,
    symbol: String,
    palette: AmbientPalette
  ) -> some View {
    HStack(spacing: 7) {
      Image(systemName: symbol)
        .symbolRenderingMode(.hierarchical)
        .foregroundStyle(palette.secondary)
        .accessibilityHidden(true)

      Text(text)
        .foregroundStyle(palette.secondary)
    }
    .font(.system(size: usesAccessibilityText ? 28 : 22, weight: .regular))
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

  private func selectFeatured(_ entryID: UUID) {
    guard world.entries.contains(where: { $0.id == entryID }) else { return }
    guard featuredEntryID != entryID else { return }
    withAnimation(
      effectiveReduceMotion
        ? nil
        : .easeInOut(duration: LivingClockRotation.transitionDuration)
    ) {
      featuredEntryID = entryID
    }
  }
}
