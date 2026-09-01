import AppKit
import SwiftUI

struct CompactClockSurface: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @Environment(\.openWindow) private var openWindow
  @StateObject private var solarAlmanac = SolarAlmanacCache()

  private var world: World { applicationState.activeWorld }
  private var compactEntries: [WorldEntry] {
    world.orderedEntries.filter { $0.id != world.homeEntryID }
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
          presentation: .menuBar,
          offsetModeBinding: offsetModeBinding,
          solarSnapshot: snapshot(for: homeEntry),
          instantMode: applicationState.selectedInstantMode,
          distanceFromNow: distanceFromNow,
          onReturnToNow: { applicationState.returnToLive() }
        )
      }

      Divider().overlay(MeridianPalette.separator)

      VStack(spacing: 0) {
        ForEach(compactEntries) { entry in
          compactRow(entry)
          if entry.id != compactEntries.last?.id {
            Divider().overlay(MeridianPalette.separator).padding(.horizontal, 16)
          }
        }
      }

      Divider().overlay(MeridianPalette.separator)

      if isExploring {
        HStack(spacing: 12) {
          Label("Exploring · \(distanceFromNow)", systemImage: "clock.arrow.2.circlepath")
            .font(.footnote.weight(.medium))
            .foregroundStyle(MeridianPalette.dusk)
          Spacer(minLength: 8)
          Button("Return to Now") { applicationState.returnToLive() }
            .buttonStyle(.bordered)
            .keyboardShortcut("r", modifiers: .command)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        Divider().overlay(MeridianPalette.separator)
      }

      HStack(spacing: 18) {
        Button(action: openExpandedWindow) {
          Label("Open Meridian", systemImage: "macwindow")
        }
        .keyboardShortcut("o", modifiers: .command)
        Spacer(minLength: 8)
        Button(isExploring ? "Continue exploring…" : "Travel through time…", action: openExpandedWindow)
      }
      .buttonStyle(.plain)
      .padding(.horizontal, 16)
      .padding(.vertical, 12)
      .accessibilityHint("Opens the spacious standard window with this same World and instant")
    }
    .frame(width: 460)
  }

  private var offsetModeBinding: Binding<OffsetMode> {
    Binding(
      get: { world.viewPreferences.offsetMode },
      set: { applicationState.setOffsetMode($0) }
    )
  }

  private func compactRow(_ entry: WorldEntry) -> some View {
    WorldEntryRow(
      entry: entry,
      homeEntryID: world.homeEntryID,
      selectedDate: applicationState.selectedDate,
      homeTimeZone: world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!,
      clockFormat: world.viewPreferences.clockFormat,
      offsetMode: world.viewPreferences.offsetMode,
      presentation: .menuBar,
      solarSnapshot: snapshot(for: entry),
      isSelected: applicationState.focusedPlace?.source == .saved(entry.id),
      onSelect: { applicationState.focusSavedPlace(id: entry.id) },
      onScrub: { _, _ in },
      onIncrement: { _, _ in }
    )
  }

  private func snapshot(for entry: WorldEntry) -> SolarAlmanacSnapshot {
    solarAlmanac.snapshot(
      at: applicationState.selectedDate,
      entry: entry,
      timeZone: entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
    )
  }

  private func openExpandedWindow() {
    NSApplication.shared.activate(ignoringOtherApps: true)
    openWindow(id: "world")
  }
}
