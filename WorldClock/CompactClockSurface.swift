import AppKit
import SwiftUI

struct CompactClockSurface: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @StateObject private var solarAlmanac = SolarAlmanacCache()
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false
  @FocusState private var focusedEntryID: UUID?

  let onDismiss: () -> Void
  let onOpenExpanded: () -> Void
  let onOpenAmbient: () -> Void
  let onOpenSettings: () -> Void
  let onSearch: () -> Void
  let onManageWorlds: () -> Void
  let onShareWorld: () -> Void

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
    Group {
      if dynamicTypeSize.isAccessibilitySize {
        ScrollView(.vertical) { surfaceContent }
      } else {
        surfaceContent
      }
    }
    .frame(width: 460)
    .onAppear {
      isVisible = true
      synchronizeWeatherActivity()
      focusCanonicalPlace()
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
    .onChange(of: applicationState.focusedPlace) { _, _ in focusCanonicalPlace() }
  }

  private var surfaceContent: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(spacing: 10) {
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
          Divider()
          Button("Manage Worlds…", action: onManageWorlds)
        } label: {
          Label(world.name, systemImage: "square.stack.3d.up")
            .font(.callout.weight(.medium))
        }
        .menuStyle(.borderlessButton)

        Spacer()

        Button(action: onShareWorld) {
          Label("Share", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.plain)
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 10)

      Divider().overlay(MeridianPalette.separator)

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
          weather: weather(for: homeEntry),
          units: world.viewPreferences.units,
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

      WeatherSurfaceFooter(
        presentations: weatherPresentations,
        hasFailedRefresh: weatherLocations.contains {
          weatherCoordinator.hasFailedRefresh(for: $0.coordinates)
        },
        retryState: weatherCoordinator.retryState,
        attribution: weatherCoordinator.attribution,
        now: applicationState.currentDate,
        onRetry: weatherCoordinator.retryActive
      )
      .padding(.horizontal, 16)
      .padding(.vertical, 8)

      Divider().overlay(MeridianPalette.separator)

      HStack(spacing: 0) {
        Button(action: onOpenExpanded) {
          Label("Open Meridian", systemImage: "macwindow")
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .leading)
            .contentShape(Rectangle())
            .fixedSize(horizontal: false, vertical: true)
        }
        .keyboardShortcut("o", modifiers: .command)
        .accessibilityHint("Opens the spacious standard window with this same World and instant")

        Button(action: onSearch) {
          Label("Search", systemImage: "magnifyingglass")
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .center)
            .contentShape(Rectangle())
            .fixedSize(horizontal: false, vertical: true)
        }
        .keyboardShortcut("f", modifiers: .command)
        .accessibilityHint("Opens place search in the standard Meridian window")

        Button(action: onOpenAmbient) {
          Label("Ambient", systemImage: "rectangle.inset.filled")
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .center)
            .contentShape(Rectangle())
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityHint("Opens the detachable full-screen-capable Ambient Display")

        Button(action: onOpenSettings) {
          Text("Settings…")
            .frame(maxWidth: .infinity, minHeight: 36, alignment: .trailing)
            .contentShape(Rectangle())
            .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityHint("Opens Meridian settings")
      }
      .buttonStyle(.plain)
      .padding(.horizontal, 16)
      .padding(.vertical, 4)
    }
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
      weather: weather(for: entry),
      units: world.viewPreferences.units,
      isSelected: applicationState.focusedPlace?.source == .saved(entry.id),
      focusBinding: $focusedEntryID,
      onSelect: { applicationState.focusSavedPlace(id: entry.id) },
      onMoveFocus: { direction in moveFocus(from: entry.id, direction: direction) },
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

  private func focusCanonicalPlace() {
    if
      case .saved(let id) = applicationState.focusedPlace?.source,
      compactEntries.contains(where: { $0.id == id })
    {
      focusedEntryID = id
    } else if focusedEntryID == nil {
      focusedEntryID = compactEntries.first?.id
    }
  }

  private func moveFocus(from id: UUID, direction: Int) {
    let ids = compactEntries.map(\.id)
    guard let next = KeyboardPlaceNavigation.adjacentID(in: ids, from: id, direction: direction) else {
      return
    }
    focusedEntryID = next
    applicationState.focusSavedPlace(id: next)
  }
}
