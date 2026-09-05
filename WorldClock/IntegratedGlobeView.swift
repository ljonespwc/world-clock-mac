import SwiftUI

enum GlobeDetailLayout {
  static let contentInset: CGFloat = 30

  static func minimumContentHeight(for viewportHeight: CGFloat) -> CGFloat {
    max(0, viewportHeight - contentInset * 2)
  }
}

struct IntegratedGlobeView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @StateObject private var model = GlobeViewModel()
  @StateObject private var solarAlmanac = SolarAlmanacCache()
  @State private var lastFocusedPlaceID: String?
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false
  @State private var markerLayoutDecisions: [String: GlobeMarkerLayoutDecision] = [:]

  private var world: World { applicationState.activeWorld }
  private var focusedPlace: FocusedPlace? { applicationState.focusedPlace }
  private var isExploring: Bool { applicationState.selectedInstantMode == .exploring }
  private var distanceFromNow: String {
    TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: applicationState.selectedDate
    )
  }

  var body: some View {
    HStack(spacing: 0) {
      globe
      detailPanel
        .frame(width: 330)
    }
    .background(MeridianVisualStyle.surface)
    .foregroundStyle(MeridianVisualStyle.primary)
    .onAppear {
      isVisible = true
      synchronizeWeatherActivity()
      synchronizeModel()
      let initial = focusedPlace ?? world.homeEntry.map(FocusedPlace.init(entry:))
      if let initial {
        lastFocusedPlaceID = initial.id
        model.focus(on: initial.coordinates, animated: false)
      }
    }
    .onDisappear {
      isVisible = false
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      synchronizeModel()
      guard isVisible else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
    .onChange(of: applicationState.activeWorld) { _, _ in
      markerLayoutDecisions = [:]
      synchronizeModel()
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.focusedPlace) { _, newFocus in
      synchronizeModel()
      synchronizeWeatherActivity()
      guard let newFocus, newFocus.id != lastFocusedPlaceID else { return }
      lastFocusedPlaceID = newFocus.id
      model.focus(on: newFocus.coordinates, animated: !reduceMotion)
    }
  }

  private var globe: some View {
    ZStack {
      MetalGlobeView(model: model)
        .accessibilityLabel("Interactive globe at the shared selected instant")
        .accessibilityHint(
          "Drag to rotate. Scroll to zoom. Select a city marker to focus its details."
        )

      GeometryReader { geometry in
        let candidates = visibleMarkerCandidates
        let placements = GlobeMarkerLayout.layout(
          candidates: candidates,
          viewport: geometry.size,
          previousDecisions: markerLayoutDecisions,
          allowsDecisionChanges: !model.isInteracting && !model.isAnimating
        )
        let decisions = placements.mapValues {
          GlobeMarkerLayoutDecision(
            labelSide: $0.labelSide,
            showsLabelByDefault: $0.showsLabelByDefault
          )
        }

        ZStack {
          ForEach(model.places) { place in
            if
              let projection = model.projections[place.id],
              projection.isVisible,
              let placement = placements[place.id]
            {
              GlobePlaceMarker(
                place: place,
                placement: placement,
                isSelected: focusedPlace?.id == place.id,
                isDaylight: projection.isDaylight,
                globeIsVisible: isVisible,
                reduceMotion: reduceMotion,
                onSelect: { select(place) }
              )
            }
          }
        }
        .onAppear { rememberMarkerLayout(decisions) }
        .onChange(of: decisions) { _, newDecisions in
          rememberMarkerLayout(newDecisions)
        }
      }

      VStack {
        Spacer()
        HStack {
          Label("Drag to turn · Scroll to zoom", systemImage: "hand.draw")
          Spacer()
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.white.opacity(0.72))
        .padding(16)
        .accessibilityHidden(true)
      }
      .allowsHitTesting(false)
    }
    .clipped()
  }

  private var detailPanel: some View {
    GeometryReader { geometry in
      ScrollView {
        VStack(alignment: .leading, spacing: 30) {
          if let focusedPlace, let timeZone = focusedPlace.timeZone {
            globeIdentity(focusedPlace, timeZone: timeZone)

            GlobeDetailSection(title: "Weather") {
              WeatherReadout(
                presentation: focusedWeather,
                units: world.viewPreferences.units,
                style: .expanded
              )

              if isExploring {
                WeatherModeSummary(
                  mode: applicationState.selectedInstantMode,
                  style: .expandedPlaces
                )
              }

              WeatherSurfaceFooter(
                presentations: [focusedWeather],
                hasFailedRefresh: weatherCoordinator.hasFailedRefresh(
                  for: focusedPlace.coordinates
                ),
                retryState: weatherCoordinator.retryState,
                attribution: weatherCoordinator.attribution,
                now: applicationState.currentDate,
                showsAttribution: false,
                usesMeridianStyle: true,
                onRetry: weatherCoordinator.retryActive
              )
            }

            GlobeDetailSection(title: "Daylight") {
              if let snapshot = focusedSolarSnapshot {
                daylightStatus(
                  snapshot: snapshot,
                  coordinates: focusedPlace.coordinates,
                  timeZone: timeZone
                )
                HomeSolarSummary(
                  snapshot: snapshot,
                  timeZone: timeZone,
                  clockFormat: world.viewPreferences.clockFormat
                )
              }
            }

            if isExploring {
              VStack(alignment: .leading, spacing: 10) {
                Label(
                  "Exploring · \(distanceFromNow)",
                  systemImage: "clock.arrow.2.circlepath"
                )
                .font(.callout.weight(.medium))
                .foregroundStyle(MeridianVisualStyle.forecast)

                Button("Return to Now") { applicationState.returnToLive() }
                  .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
                  .keyboardShortcut("r", modifiers: .command)
                  .help("Return the entire World to the live instant (Command–R)")
              }
              .accessibilityElement(children: .contain)
            }

            if case .search(let searchID) = focusedPlace.source {
              VStack(alignment: .leading, spacing: 10) {
                Text("This place is focused but not yet saved.")
                  .font(.callout)
                  .foregroundStyle(MeridianVisualStyle.secondary)
                Button {
                  let result = PlaceSearchResult(
                    id: searchID,
                    name: focusedPlace.name,
                    city: focusedPlace.city,
                    context: "",
                    timeZoneIdentifier: focusedPlace.timeZoneIdentifier,
                    coordinates: focusedPlace.coordinates
                  )
                  _ = applicationState.addPlace(result)
                } label: {
                  Label("Add Place", systemImage: "plus")
                }
                .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
              }
            }
          } else {
            Text("Your world")
              .font(.system(size: 27, weight: .medium, design: .default))
              .textCase(.uppercase)
              .tracking(1.2)
            Text("Select a saved marker or find anywhere in the world.")
              .foregroundStyle(MeridianVisualStyle.secondary)
          }
        }
        .frame(
          maxWidth: .infinity,
          minHeight: GlobeDetailLayout.minimumContentHeight(
            for: geometry.size.height
          ),
          alignment: Alignment(horizontal: .leading, vertical: .center)
        )
        .padding(GlobeDetailLayout.contentInset)
      }
      .scrollIndicators(.hidden)
    }
    .background(MeridianVisualStyle.surface)
  }

  private func globeIdentity(_ place: FocusedPlace, timeZone: TimeZone) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(isExploring ? "SHARED MOMENT IN" : "NOW IN")
        .font(.system(size: 11, weight: .semibold))
        .tracking(1.5)
        .foregroundStyle(isExploring ? MeridianVisualStyle.forecast : MeridianVisualStyle.secondary)

      Text(place.displayTitle)
        .font(.system(size: 29, weight: .medium, design: .default))
        .textCase(.uppercase)
        .tracking(1.2)
        .lineLimit(1)
        .minimumScaleFactor(0.72)
        .padding(.top, 5)

      HStack(alignment: .firstTextBaseline, spacing: 9) {
        ClockTimeText(
          value: WorldTime.timeString(
            at: applicationState.selectedDate,
            in: timeZone,
            clockFormat: world.viewPreferences.clockFormat
          ),
          primarySize: 60,
          periodSize: 20,
          customFontName: MeridianVisualStyle.clockFontName,
          periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
          design: .default,
          weight: .light
        )

        Text(WorldTime.timeZoneAbbreviation(at: applicationState.selectedDate, in: timeZone))
          .font(.system(size: 12, weight: .semibold))
          .tracking(0.6)
          .foregroundStyle(MeridianVisualStyle.secondary)
      }
      .padding(.top, 14)

      Text(
        WorldTime.fullDateWithYearString(
          at: applicationState.selectedDate,
          in: timeZone
        )
      )
      .font(.callout)
      .foregroundStyle(MeridianVisualStyle.secondary)
      .padding(.top, 3)

      HStack(spacing: 8) {
        Text(relativeDayLabel(for: timeZone))
          .foregroundStyle(isExploring ? MeridianVisualStyle.forecast : MeridianVisualStyle.live)
        Text(offsetContext(for: timeZone))
          .foregroundStyle(MeridianVisualStyle.secondary)
      }
      .font(.caption.weight(.semibold))
      .textCase(.uppercase)
      .tracking(0.5)
      .padding(.top, 12)

      Label(
        coordinateDescription(place.coordinates),
        systemImage: "location"
      )
      .font(.caption.monospacedDigit())
      .foregroundStyle(MeridianVisualStyle.secondary)
      .padding(.top, 11)
    }
  }

  private func daylightStatus(
    snapshot: SolarAlmanacSnapshot,
    coordinates: WorldCoordinates,
    timeZone: TimeZone
  ) -> some View {
    HStack(alignment: .top, spacing: 9) {
      Circle()
        .fill(isFocusedPlaceInDaylight ? MeridianVisualStyle.solar : MeridianVisualStyle.lunar)
        .frame(width: 10, height: 10)
        .padding(.top, 5)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 3) {
        Text(isFocusedPlaceInDaylight ? "In daylight" : "In darkness")
          .font(.callout.weight(.medium))
          .foregroundStyle(MeridianVisualStyle.primary)
        Text(
          SolarTransitionCopy.description(
            at: applicationState.selectedDate,
            snapshot: snapshot,
            coordinates: coordinates,
            timeZone: timeZone
          )
        )
        .font(.caption)
        .foregroundStyle(MeridianVisualStyle.secondary)
      }
    }
    .accessibilityElement(children: .combine)
  }

  private var visibleMarkerCandidates: [GlobeLabelCandidate] {
    model.places.compactMap { place -> GlobeLabelCandidate? in
      guard let projection = model.projections[place.id], projection.isVisible else { return nil }
      return GlobeLabelCandidate(
        id: place.id,
        unitPoint: projection.unitPoint,
        labelSize: GlobeMarkerMetrics.labelSize(for: place.name),
        isSelected: focusedPlace?.id == place.id,
        isHome: place.isHome
      )
    }
  }

  private var isFocusedPlaceInDaylight: Bool {
    guard let id = focusedPlace?.id else { return false }
    return model.projections[id]?.isDaylight == true
  }

  private var focusedSolarSnapshot: SolarAlmanacSnapshot? {
    guard let focusedPlace, let timeZone = focusedPlace.timeZone else { return nil }
    return solarAlmanac.snapshot(
      at: applicationState.selectedDate,
      coordinates: focusedPlace.coordinates,
      timeZone: timeZone
    )
  }

  private func relativeDayLabel(for timeZone: TimeZone) -> String {
    guard let homeTimeZone = world.homeEntry?.timeZone else { return "Today" }
    return WorldTime.relativeDay(
      at: applicationState.selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone
    ).label
  }

  private func offsetContext(for timeZone: TimeZone) -> String {
    guard let home = world.homeEntry, let homeTimeZone = home.timeZone else {
      return ""
    }
    let offset = WorldTime.offsetLabel(
      at: applicationState.selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone,
      mode: world.viewPreferences.offsetMode
    )
    switch world.viewPreferences.offsetMode {
    case .relativeToHome:
      if focusedPlace?.source == .saved(home.id) {
        return "Home"
      }
      return "\(offset) from \(home.city)"
    case .utc:
      return offset
    }
  }

  private func synchronizeModel() {
    model.update(selectedDate: applicationState.selectedDate, places: globePlaces)
  }

  private func rememberMarkerLayout(
    _ decisions: [String: GlobeMarkerLayoutDecision]
  ) {
    guard decisions != markerLayoutDecisions else { return }
    markerLayoutDecisions = decisions
  }

  private var focusedWeather: WeatherPresentation {
    guard let focusedPlace else { return .unavailable }
    return weatherCoordinator.presentation(
      for: focusedPlace.coordinates,
      mode: applicationState.selectedInstantMode,
      selectedDate: applicationState.selectedDate,
      now: applicationState.currentDate
    )
  }

  private var weatherLocations: [WeatherLocation] {
    var locations = world.orderedEntries.map { WeatherLocation(coordinates: $0.coordinates) }
    if let focusedPlace {
      let focused = WeatherLocation(coordinates: focusedPlace.coordinates)
      if !locations.contains(focused) {
        locations.append(focused)
      }
    }
    return locations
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

  private var globePlaces: [GlobePlace] {
    var places = world.orderedEntries.map { entry in
      let focus = FocusedPlace(entry: entry)
      return GlobePlace(
        id: focus.id,
        name: entry.displayName,
        city: entry.city,
        coordinates: entry.coordinates,
        source: .saved(entry.id),
        isHome: entry.id == world.homeEntryID
      )
    }
    if let focusedPlace, case .search = focusedPlace.source {
      places.append(
        GlobePlace(
          id: focusedPlace.id,
          name: focusedPlace.name,
          city: focusedPlace.city,
          coordinates: focusedPlace.coordinates,
          source: focusedPlace.source,
          isHome: false
        ))
    }
    return places
  }

  private func select(_ place: GlobePlace) {
    switch place.source {
    case .saved(let id):
      applicationState.focusSavedPlace(id: id)
    case .search:
      break
    }
  }

  private func coordinateDescription(_ coordinates: WorldCoordinates) -> String {
    let latitude = abs(coordinates.latitude)
    let longitude = abs(coordinates.longitude)
    return String(
      format: "%.2f° %@ · %.2f° %@",
      latitude,
      coordinates.latitude >= 0 ? "N" : "S",
      longitude,
      coordinates.longitude >= 0 ? "E" : "W"
    )
  }
}

private struct GlobeDetailSection<Content: View>: View {
  let title: String
  let content: Content

  init(title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title)
        .font(.system(size: 11, weight: .semibold))
        .textCase(.uppercase)
        .tracking(1.4)
        .foregroundStyle(MeridianVisualStyle.tertiary)

      content
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .accessibilityElement(children: .contain)
  }
}
