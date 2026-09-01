import SwiftUI

struct ExpandedClockSurface: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.scenePhase) private var scenePhase
  @StateObject private var solarAlmanac = SolarAlmanacCache()
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false

  private var world: World { applicationState.activeWorld }
  private var homeTimeZone: TimeZone {
    world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var isExploring: Bool { applicationState.selectedInstantMode == .exploring }
  private var distanceFromNow: String {
    TimeTravel.distanceDescription(
      from: applicationState.currentDate,
      to: applicationState.selectedDate
    )
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let homeEntry = world.homeEntry {
        HomeClockView(
          entry: homeEntry,
          selectedDate: applicationState.selectedDate,
          clockFormat: world.viewPreferences.clockFormat,
          presentation: .window,
          offsetModeBinding: offsetModeBinding,
          solarSnapshot: snapshot(for: homeEntry),
          instantMode: applicationState.selectedInstantMode,
          distanceFromNow: distanceFromNow,
          weather: weather(for: homeEntry),
          units: world.viewPreferences.units,
          onReturnToNow: { applicationState.returnToLive() }
        )
      }

      Divider().overlay(MeridianPalette.separator).padding(.horizontal, 42)

      VStack(spacing: 0) {
        ForEach(world.orderedEntries) { entry in
          expandedRow(entry)
          if entry.id != world.orderedEntries.last?.id {
            Divider().overlay(MeridianPalette.separator).padding(.horizontal, 42)
          }
        }
      }

      Divider().overlay(MeridianPalette.separator).padding(.horizontal, 42)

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

      WeatherSurfaceFooter(
        presentations: weatherPresentations,
        hasFailedRefresh: weatherLocations.contains {
          weatherCoordinator.hasFailedRefresh(for: $0.coordinates)
        },
        attribution: weatherCoordinator.attribution,
        now: applicationState.currentDate,
        onRetry: weatherCoordinator.retryActive
      )
      .padding(.horizontal, 42)
      .padding(.bottom, 10)

      Spacer(minLength: 12)
    }
    .onAppear {
      isVisible = true
      synchronizeWeatherActivity()
    }
    .onDisappear {
      isVisible = false
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
    .onChange(of: scenePhase) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: weatherLocations) { _, _ in synchronizeWeatherActivity() }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      synchronizeWeatherActivity()
    }
    .onChange(of: applicationState.selectedDate) { _, _ in
      guard isVisible, scenePhase == .active else { return }
      weatherCoordinator.refreshIfNeeded(locations: weatherLocations)
    }
  }

  private var offsetModeBinding: Binding<OffsetMode> {
    Binding(
      get: { world.viewPreferences.offsetMode },
      set: { applicationState.setOffsetMode($0) }
    )
  }

  private func expandedRow(_ entry: WorldEntry) -> some View {
    WorldEntryRow(
      entry: entry,
      homeEntryID: world.homeEntryID,
      selectedDate: applicationState.selectedDate,
      homeTimeZone: homeTimeZone,
      clockFormat: world.viewPreferences.clockFormat,
      offsetMode: world.viewPreferences.offsetMode,
      presentation: .window,
      solarSnapshot: snapshot(for: entry),
      weather: weather(for: entry),
      units: world.viewPreferences.units,
      isSelected: applicationState.focusedPlace?.source == .saved(entry.id),
      onSelect: { applicationState.focusSavedPlace(id: entry.id) },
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

  private func snapshot(for entry: WorldEntry) -> SolarAlmanacSnapshot {
    solarAlmanac.snapshot(
      at: applicationState.selectedDate,
      entry: entry,
      timeZone: entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    )
  }

  private var weatherLocations: [WeatherLocation] {
    world.orderedEntries.map { WeatherLocation(coordinates: $0.coordinates) }
  }

  private var weatherPresentations: [WeatherPresentation] {
    world.orderedEntries.map { weather(for: $0) }
  }

  private func weather(for entry: WorldEntry) -> WeatherPresentation {
    weatherCoordinator.presentation(
      for: entry.coordinates,
      mode: applicationState.selectedInstantMode,
      selectedDate: applicationState.selectedDate,
      now: applicationState.currentDate
    )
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

  private func incrementSelectedInstant(_ direction: Int, _ amount: TimeTravelIncrement) {
    applicationState.incrementExploredInstant(direction: direction, amount: amount)
  }
}
