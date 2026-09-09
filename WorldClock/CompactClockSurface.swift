import AppKit
import SwiftUI

enum CompactPanelStyle {
  static let width: CGFloat = 460
  static let horizontalInset: CGFloat = 16
  static let headerHeight: CGFloat = 52
  // The three compact information bands, including the daylight lane, fit at
  // this consistent default-text height.
  static let standardRowHeight: CGFloat = 128
  static let preferredVisibleRows = 5
  static let fallbackVisibleRows = 4
  static let actionHeight: CGFloat = 42
  static let placeColumnWidth: CGFloat = 160

  static func visibleRowLimit(
    preferredPanelHeight: CGFloat,
    availablePanelHeight: CGFloat
  ) -> Int {
    preferredPanelHeight <= availablePanelHeight
      ? preferredVisibleRows
      : fallbackVisibleRows
  }

  static func rowsHeight(entryCount: Int, visibleRowLimit: Int) -> CGFloat {
    let visibleRows = min(max(entryCount, 0), max(visibleRowLimit, 0))
    return CGFloat(visibleRows) * standardRowHeight + CGFloat(visibleRows)
  }
}

struct CompactClockSurface: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @StateObject private var solarAlmanac = SolarAlmanacCache()
  @State private var weatherConsumerID = UUID()
  @State private var isVisible = false
  @FocusState private var focusedEntryID: UUID?

  let visibleRowLimit: Int
  let onDismiss: () -> Void
  let onOpenExpanded: () -> Void
  let onOpenAmbient: () -> Void
  let onOpenSettings: () -> Void
  let onSearch: () -> Void
  let onOpenForecast: (WorldEntry) -> Void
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
    .frame(width: CompactPanelStyle.width)
    .background(MeridianVisualStyle.surface)
    .foregroundStyle(MeridianVisualStyle.primary)
    .onAppear {
      isVisible = true
      synchronizeWeatherActivity()
      restoreCanonicalPlaceFocus()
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
      HStack(spacing: 8) {
        Menu {
          ForEach(applicationState.worlds) { candidate in
            Button {
              if applicationState.switchWorld(to: candidate.id) {
                restoreCanonicalPlaceFocus()
              }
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
          MeridianWorldMenuLabel(worldName: world.name, compact: true)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .tint(MeridianVisualStyle.accent)
        .meridianWorldMenuChrome(compact: true)
        .focusEffectDisabled()
        .help("Switch or manage Worlds")
        .accessibilityLabel("Active World, \(world.name)")
        .accessibilityHint("Switch or manage Worlds")

        Spacer()

        Button(action: onShareWorld) {
          Label("Share", systemImage: "square.and.arrow.up")
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        .help("Share this World")
      }
      .padding(.horizontal, CompactPanelStyle.horizontalInset)
      .frame(height: CompactPanelStyle.headerHeight)

      if let homeEntry = world.homeEntry {
        HomeClockView(
          entry: homeEntry,
          selectedDate: applicationState.selectedDate,
          referenceDate: applicationState.currentDate,
          clockFormat: world.viewPreferences.clockFormat,
          presentation: .menuBar,
          solarSnapshot: snapshot(for: homeEntry),
          instantMode: applicationState.selectedInstantMode,
          distanceFromNow: distanceFromNow,
          weather: weather(for: homeEntry),
          units: world.viewPreferences.units,
          onOpenForecast: { onOpenForecast(homeEntry) }
        )
      }

      if !compactEntries.isEmpty {
        Divider()
          .overlay(MeridianVisualStyle.separator)
          .padding(.horizontal, CompactPanelStyle.horizontalInset)

        Group {
          if dynamicTypeSize.isAccessibilitySize {
            rowsContent
          } else {
            ScrollView(.vertical) {
              rowsContent
            }
            .scrollIndicators(compactEntries.count > visibleRowLimit ? .visible : .hidden)
            .frame(
              height: CompactPanelStyle.rowsHeight(
                entryCount: compactEntries.count,
                visibleRowLimit: visibleRowLimit
              )
            )
          }
        }
      }

      if isExploring {
        HStack(spacing: 12) {
          Label("Exploring · \(distanceFromNow)", systemImage: "clock.arrow.2.circlepath")
            .font(.footnote.weight(.medium))
            .foregroundStyle(MeridianVisualStyle.forecast)
          Spacer(minLength: 8)
          Button("Return to Now") { applicationState.returnToLive() }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .keyboardShortcut("r", modifiers: .command)
        }
        .padding(.horizontal, CompactPanelStyle.horizontalInset)
        .padding(.vertical, 10)
      }

      if weatherStatusMessage != nil {
        WeatherSurfaceFooter(
          presentations: weatherPresentations,
          hasFailedRefresh: hasFailedWeatherRefresh,
          retryState: weatherCoordinator.retryState,
          attribution: weatherCoordinator.attribution,
          now: applicationState.currentDate,
          showsAttribution: false,
          usesMeridianStyle: true,
          onRetry: weatherCoordinator.retryActive
        )
        .padding(.horizontal, CompactPanelStyle.horizontalInset)
        .padding(.vertical, 8)
      }

      HStack(spacing: 0) {
        compactAction("Open Mondo", symbol: "macwindow", action: onOpenExpanded)
        .keyboardShortcut("o", modifiers: .command)
        .accessibilityHint("Opens the spacious standard window with this same World and instant")

        compactAction("Find Place", symbol: "magnifyingglass", action: onSearch)
        .keyboardShortcut("f", modifiers: .command)
        .accessibilityHint("Opens Find Place in the standard Mondo window")

        compactAction("Living Clock", symbol: "display", action: onOpenAmbient)
        .accessibilityHint("Opens Living Clock in a compact, detachable strip")

        compactAction("Settings…", symbol: "gearshape", action: onOpenSettings)
        .accessibilityHint("Opens Mondo settings")
      }
      .padding(.horizontal, 8)
      .padding(.bottom, 6)
    }
  }

  private var rowsContent: some View {
    LazyVStack(spacing: 0) {
      ForEach(compactEntries) { entry in
        compactRow(entry)
          .frame(height: CompactPanelStyle.standardRowHeight)
        if entry.id != compactEntries.last?.id {
          Divider()
            .overlay(MeridianVisualStyle.separator)
            .padding(.horizontal, CompactPanelStyle.horizontalInset)
        }
      }

      Divider()
        .overlay(MeridianVisualStyle.separator)
        .padding(.horizontal, CompactPanelStyle.horizontalInset)
    }
  }

  private func compactAction(
    _ title: String,
    symbol: String,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      VStack(spacing: 4) {
        Image(systemName: symbol)
          .font(.system(size: 14, weight: .medium))
          .foregroundStyle(MeridianVisualStyle.accent)
        Text(title)
          .font(.system(size: 10, weight: .medium))
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
          .minimumScaleFactor(0.82)
      }
      .frame(maxWidth: .infinity, minHeight: CompactPanelStyle.actionHeight)
      .contentShape(Rectangle())
    }
    .buttonStyle(CompactPanelActionButtonStyle())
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
      onOpenForecast: { onOpenForecast(entry) },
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

  private var hasFailedWeatherRefresh: Bool {
    weatherLocations.contains {
      weatherCoordinator.hasFailedRefresh(for: $0.coordinates)
    }
  }

  private var weatherStatusMessage: String? {
    WeatherCopy.surfaceStatusMessage(
      presentations: weatherPresentations,
      hasFailedRefresh: hasFailedWeatherRefresh,
      retryState: weatherCoordinator.retryState,
      now: applicationState.currentDate
    )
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
    } else {
      focusedEntryID = compactEntries.first?.id
    }
  }

  private func restoreCanonicalPlaceFocus() {
    focusedEntryID = nil
    Task { @MainActor in
      await Task.yield()
      focusCanonicalPlace()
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

private struct CompactPanelActionButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> StyledBody {
    StyledBody(configuration: configuration)
  }

  struct StyledBody: View {
    let configuration: ButtonStyleConfiguration
    @State private var isHovered = false

    var body: some View {
      configuration.label
        .background {
          RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(fill)
        }
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .scaleEffect(configuration.isPressed ? 0.985 : 1)
        .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
        .animation(.easeOut(duration: 0.14), value: isHovered)
        .onHover { isHovered = $0 }
    }

    private var fill: Color {
      if configuration.isPressed { return MeridianNavigationStyle.pressedFill }
      if isHovered { return MeridianNavigationStyle.hoverFill }
      return .clear
    }
  }
}
