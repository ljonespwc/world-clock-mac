import SwiftUI

struct IntegratedGlobeView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.scenePhase) private var scenePhase
  @StateObject private var model = GlobeViewModel()
  @State private var lastFocusedPlaceID: String?
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false

  let onSearch: () -> Void
  let onManagePlaces: () -> Void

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

      Divider()
        .overlay(MeridianPalette.separator)

      detailPanel
        .frame(width: 300)
    }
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
    .onChange(of: scenePhase) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      synchronizeModel()
      guard isVisible, scenePhase == .active else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
    .onChange(of: applicationState.activeWorld) { _, _ in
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
      Color(red: 0.035, green: 0.047, blue: 0.058)

      MetalGlobeView(model: model)
        .accessibilityLabel("Interactive globe at the shared selected instant")
        .accessibilityHint(
          "Drag to rotate. Scroll to zoom. Select a city marker to focus its details."
        )

      GeometryReader { geometry in
        let candidates = visibleMarkerCandidates
        let visibility = GlobeMarkerLayout.visibility(candidates: candidates)
        ForEach(model.places) { place in
          if
            let projection = model.projections[place.id],
            projection.isVisible,
            visibility.dotIDs.contains(place.id)
          {
            let anchor = GlobeMarkerLayout.anchor(
              unitPoint: projection.unitPoint,
              viewport: geometry.size
            )
            GlobePlaceMarker(
              place: place,
              isSelected: focusedPlace?.id == place.id,
              isDaylight: projection.isDaylight,
              showsLabelByDefault: visibility.labelIDs.contains(place.id),
              labelSide: GlobeMarkerLayout.labelSide(
                anchorX: anchor.x,
                viewportWidth: geometry.size.width
              ),
              onSelect: { select(place) }
            )
            .position(anchor)
          }
        }
      }

      VStack {
        Spacer()
        HStack {
          Label("Drag to turn · Scroll to zoom", systemImage: "hand.draw")
          Spacer()
          Label(
            model.isInteracting || model.isAnimating ? "Rendering movement" : "Idle at rest",
            systemImage: model.isInteracting || model.isAnimating ? "waveform.path" : "leaf"
          )
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.white.opacity(0.72))
        .padding(16)
      }
      .allowsHitTesting(false)
    }
    .clipped()
  }

  private var detailPanel: some View {
    VStack(alignment: .leading, spacing: 18) {
      if let focusedPlace, let timeZone = focusedPlace.timeZone {
        VStack(alignment: .leading, spacing: 5) {
          Text(focusedPlace.name)
            .font(.system(size: 31, weight: .regular, design: .serif))
          if focusedPlace.name != focusedPlace.city {
            Text(focusedPlace.city)
              .foregroundStyle(MeridianPalette.muted)
          }
          Text(
            WorldTime.fullDateString(
              at: applicationState.selectedDate,
              in: timeZone
            )
          )
          .font(.callout)
          .foregroundStyle(MeridianPalette.muted)
        }

        ClockTimeText(
          value: WorldTime.timeString(
            at: applicationState.selectedDate,
            in: timeZone,
            clockFormat: world.viewPreferences.clockFormat
          ),
          primarySize: 52,
          periodSize: 25
        )

        WeatherReadout(
          presentation: focusedWeather,
          units: world.viewPreferences.units,
          style: .detail
        )

        WeatherModeSummary(mode: applicationState.selectedInstantMode)

        if isExploring {
          VStack(alignment: .leading, spacing: 9) {
            Label(
              "Exploring · \(distanceFromNow)",
              systemImage: "clock.arrow.2.circlepath"
            )
            .font(.callout.weight(.medium))
            .foregroundStyle(MeridianPalette.dusk)

            Button("Return to Now") { applicationState.returnToLive() }
              .buttonStyle(.borderedProminent)
              .keyboardShortcut("r", modifiers: .command)
              .help("Return the entire World to the live instant (Command–R)")
          }
          .accessibilityElement(children: .contain)
        }

        HStack(spacing: 8) {
          Circle()
            .fill(isFocusedPlaceInDaylight ? MeridianPalette.solar : MeridianPalette.dusk)
            .frame(width: 9, height: 9)
          Text(isFocusedPlaceInDaylight ? "In daylight" : "Across the night")
          Text("·")
          Text(timeZone.abbreviation(for: applicationState.selectedDate) ?? focusedPlace.timeZoneIdentifier)
        }
        .font(.callout.weight(.medium))

        Text(coordinateDescription(focusedPlace.coordinates))
          .font(.caption.monospacedDigit())
          .foregroundStyle(MeridianPalette.muted)

        if case .search(let searchID) = focusedPlace.source {
          Divider().overlay(MeridianPalette.separator)
          Text("This place is focused but not yet saved.")
            .font(.callout)
            .foregroundStyle(MeridianPalette.muted)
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
            Label("Add to My places", systemImage: "plus")
          }
          .buttonStyle(.borderedProminent)
        }
      } else {
        Text("Your world")
          .font(.system(size: 31, design: .serif))
        Text("Select a saved marker or search for anywhere in the world.")
          .foregroundStyle(MeridianPalette.muted)
      }

      Spacer()

      WeatherSurfaceFooter(
        presentations: focusedPlace == nil ? [] : [focusedWeather],
        hasFailedRefresh: focusedPlace.map {
          weatherCoordinator.hasFailedRefresh(for: $0.coordinates)
        } ?? false,
        attribution: weatherCoordinator.attribution,
        now: applicationState.currentDate,
        onRetry: weatherCoordinator.retryActive
      )

      Button(action: onSearch) {
        Label("Jump anywhere", systemImage: "magnifyingglass")
      }
      .keyboardShortcut("f", modifiers: .command)

      Button(action: onManagePlaces) {
        Label("Manage My places", systemImage: "slider.horizontal.3")
      }
    }
    .padding(28)
    .background(MeridianPalette.paper)
  }

  private var visibleMarkerCandidates: [GlobeLabelCandidate] {
    model.places.compactMap { place -> GlobeLabelCandidate? in
      guard let projection = model.projections[place.id], projection.isVisible else { return nil }
      return GlobeLabelCandidate(
        id: place.id,
        unitPoint: projection.unitPoint,
        isSelected: focusedPlace?.id == place.id,
        isHome: place.isHome
      )
    }
  }

  private var isFocusedPlaceInDaylight: Bool {
    guard let id = focusedPlace?.id else { return false }
    return model.projections[id]?.isDaylight == true
  }

  private func synchronizeModel() {
    model.update(selectedDate: applicationState.selectedDate, places: globePlaces)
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
    guard isVisible, scenePhase == .active else {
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

private struct GlobePlaceMarker: View {
  @State private var isHovered = false
  @FocusState private var isKeyboardFocused: Bool

  let place: GlobePlace
  let isSelected: Bool
  let isDaylight: Bool
  let showsLabelByDefault: Bool
  let labelSide: GlobeMarkerLayout.LabelSide
  let onSelect: () -> Void

  var body: some View {
    Button(action: onSelect) {
      ZStack {
        Color.clear
          .contentShape(Circle())
        Circle()
          .fill(isDaylight ? MeridianPalette.solar : .white)
          .frame(width: isSelected ? 11 : 8, height: isSelected ? 11 : 8)
        if isSelected {
          Circle()
            .stroke(MeridianPalette.solar.opacity(0.7), lineWidth: 2)
            .frame(width: 22, height: 22)
        } else if isKeyboardFocused {
          Circle()
            .stroke(.white.opacity(0.9), lineWidth: 2)
            .frame(width: 22, height: 22)
        }
      }
      .frame(width: GlobeMarkerLayout.targetSize, height: GlobeMarkerLayout.targetSize)
    }
    .buttonStyle(.plain)
    .focused($isKeyboardFocused)
    .onHover { isHovered = $0 }
    .overlay(
      alignment: labelSide == .right ? .leading : .trailing
    ) {
      if showsLabelByDefault || isHovered || isKeyboardFocused {
        Text(place.name)
          .font(.system(size: 13, weight: isSelected ? .bold : .semibold))
          .foregroundStyle(.white)
          .fixedSize()
          .padding(.horizontal, 9)
          .padding(.vertical, 6)
          .background(.black.opacity(isSelected ? 0.62 : 0.42), in: Capsule())
          .shadow(color: .black.opacity(0.45), radius: 4, y: 2)
          .offset(x: GlobeMarkerLayout.labelEdgeOffset(for: labelSide))
          .allowsHitTesting(false)
          .transition(.opacity)
      }
    }
    .accessibilityLabel(
      "\(place.name), \(place.city), \(isDaylight ? "in daylight" : "in darkness")\(place.isHome ? ", home" : "")"
    )
    .accessibilityHint("Select to focus the globe and local details")
  }
}
