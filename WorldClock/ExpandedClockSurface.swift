import SwiftUI

struct ExpandedClockSurface: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @StateObject private var solarAlmanac = SolarAlmanacCache()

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

      Spacer(minLength: 12)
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

  private func incrementSelectedInstant(_ direction: Int, _ amount: TimeTravelIncrement) {
    applicationState.incrementExploredInstant(direction: direction, amount: amount)
  }
}
