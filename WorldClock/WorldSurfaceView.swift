import SwiftUI

struct ClockSurfaceReviewOverrides: Equatable, Sendable {
  var reduceMotion = false
  var increasedContrast = false
  var accessibilityText = false
}

private struct ClockSurfaceForcedIncreasedContrastKey: EnvironmentKey {
  static let defaultValue = false
}

extension EnvironmentValues {
  var clockSurfaceForcedIncreasedContrast: Bool {
    get { self[ClockSurfaceForcedIncreasedContrastKey.self] }
    set { self[ClockSurfaceForcedIncreasedContrastKey.self] = newValue }
  }
}

struct WorldSurfaceView: View {
  enum Presentation {
    case menuBar
    case window
  }

  @EnvironmentObject private var applicationState: ApplicationState
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @State private var isManagingPlaces = false
  @State private var isSearching = false
  @State private var isManagingWorlds = false
  @State private var isSharingWorld = false
  @State private var opensPlacesAfterWorlds = false

  let presentation: Presentation
  let onDismiss: () -> Void
  let onOpenExpanded: () -> Void
  let onOpenAmbient: () -> Void
  let onOpenSettings: () -> Void
  let onSearch: () -> Void
  let onOpenForecast: (WorldEntry) -> Void
  var compactVisibleRowLimit = CompactPanelStyle.preferredVisibleRows
  var reviewOverrides: ClockSurfaceReviewOverrides? = nil

  private var effectiveReduceMotion: Bool {
    reduceMotion || reviewOverrides?.reduceMotion == true
  }
  private var effectiveDynamicTypeSize: DynamicTypeSize {
    reviewOverrides?.accessibilityText == true ? .accessibility2 : dynamicTypeSize
  }
  private var usesAccessibilityText: Bool {
    effectiveDynamicTypeSize.isAccessibilitySize
  }

  var body: some View {
    Group {
      switch presentation {
      case .menuBar:
        CompactClockSurface(
          visibleRowLimit: compactVisibleRowLimit,
          onDismiss: onDismiss,
          onOpenExpanded: onOpenExpanded,
          onOpenAmbient: onOpenAmbient,
          onOpenSettings: onOpenSettings,
          onSearch: onSearch,
          onOpenForecast: onOpenForecast,
          onManageWorlds: { isManagingWorlds = true },
          onShareWorld: { isSharingWorld = true }
        )
      case .window:
        expandedSurface
      }
    }
    .background(surfaceBackground)
    .foregroundStyle(surfaceForeground)
    .tint(surfaceTint)
    .preferredColorScheme(.dark)
    .environment(
      \.clockSurfaceForcedIncreasedContrast,
      reviewOverrides?.increasedContrast == true
    )
    .environment(\.dynamicTypeSize, effectiveDynamicTypeSize)
    .onReceive(NotificationCenter.default.publisher(for: .meridianOpenSearch)) { _ in
      if presentation == .window {
        isSearching = true
      }
    }
    .onReceive(NotificationCenter.default.publisher(for: .meridianManagePlaces)) { _ in
      if presentation == .window { isManagingPlaces = true }
    }
    .onReceive(NotificationCenter.default.publisher(for: .meridianManageWorlds)) { _ in
      if presentation == .window { isManagingWorlds = true }
    }
    .onReceive(NotificationCenter.default.publisher(for: .meridianShareWorld)) { _ in
      if presentation == .window { isSharingWorld = true }
    }
    .sheet(isPresented: $isManagingWorlds, onDismiss: openPlacesAfterWorldsIfNeeded) {
      WorldManagementView {
        opensPlacesAfterWorlds = true
        isManagingWorlds = false
      }
        .environmentObject(applicationState)
    }
    .sheet(isPresented: $isSharingWorld) {
      WorldShareView()
        .environmentObject(applicationState)
    }
  }

  private func openPlacesAfterWorldsIfNeeded() {
    guard opensPlacesAfterWorlds else { return }
    opensPlacesAfterWorlds = false
    onOpenExpanded()
    Task { @MainActor in
      await Task.yield()
      NotificationCenter.default.post(name: .meridianManagePlaces, object: nil)
    }
  }

  private var expandedSurface: some View {
    VStack(spacing: 0) {
      expandedToolbar

      ZStack {
        if selectedView == .globe {
          IntegratedGlobeView(onOpenForecast: onOpenForecast)
          .transition(surfaceTransition(insertingFrom: .trailing, removingTo: .leading))
        } else {
          ExpandedClockSurface(onOpenForecast: onOpenForecast)
            .transition(surfaceTransition(insertingFrom: .leading, removingTo: .trailing))
        }
      }
      .animation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.38), value: selectedView)

      SharedTimeTravelRuler(
        selectedDate: applicationState.selectedDate,
        now: applicationState.currentDate,
        isExploring: applicationState.selectedInstantMode == .exploring,
        onSelect: applicationState.explore,
        onIncrement: { direction, amount in
          applicationState.incrementExploredInstant(direction: direction, amount: amount)
        },
        onReturnToNow: { applicationState.returnToLive() }
      )
      .frame(minHeight: 90)
      .padding(.horizontal, ExpandedPlacesStyle.horizontalInset)
      .padding(.vertical, ExpandedPlacesStyle.rulerVerticalInset)
    }
    .frame(
      minWidth: 900,
      idealWidth: 1_120,
      minHeight: 600,
      idealHeight: 820,
      alignment: .top
    )
    .background(surfaceBackground)
    .sheet(isPresented: $isManagingPlaces) {
      PlaceManagementView()
        .environmentObject(applicationState)
    }
    .sheet(isPresented: $isSearching) {
      PlaceSearchView(onComplete: {})
        .environmentObject(applicationState)
    }
  }

  private var expandedToolbar: some View {
    Group {
      if usesAccessibilityText {
        VStack(spacing: 12) {
          HStack(spacing: 18) {
            worldMenu
            Spacer(minLength: 12)
            viewPicker
          }
          toolbarActions
        }
      } else {
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 0) {
            worldMenu
            Spacer(minLength: 24)
            HStack(spacing: 4) {
              viewPicker
              toolbarActions
            }
          }

          HStack(spacing: 12) {
            worldMenu
            Spacer(minLength: 8)
            viewPicker
            Spacer(minLength: 8)
            toolbarActions
          }
        }
      }
    }
    .padding(.horizontal, 32)
    .padding(.vertical, 10)
    .foregroundStyle(MeridianVisualStyle.primary)
    .environment(\.colorScheme, .dark)
    .background(MeridianVisualStyle.surface)
  }

  private var toolbarActions: some View {
    HStack(spacing: 4) {
      Button {
        isSearching = true
      } label: {
        Label("Find Place", systemImage: "magnifyingglass")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
      .keyboardShortcut("f", modifiers: .command)
      .help("Find a city, region, airport, or timezone abbreviation")

      Button {
        isManagingPlaces = true
      } label: {
        Label("Edit Places", systemImage: "square.and.pencil")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
      .help("Add, rename, reorder, or remove places")

      Button {
        isSharingWorld = true
      } label: {
        Label("Share", systemImage: "square.and.arrow.up")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
      .accessibilityLabel("Share World")
      .help("Share this World")

      Button(action: onOpenAmbient) {
        Label("Living Clock", systemImage: "display")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
      .help("Open Living Clock in its compact, detachable strip")
    }
    .fixedSize(horizontal: true, vertical: false)
  }

  private var viewPicker: some View {
    MeridianViewSelector(selection: viewBinding)
  }

  private var worldMenu: some View {
    Menu {
      ForEach(applicationState.worlds) { world in
        Button {
          _ = applicationState.switchWorld(to: world.id)
        } label: {
          if world.id == applicationState.activeWorldID {
            Label(world.name, systemImage: "checkmark")
          } else {
            Text(world.name)
          }
        }
      }
      Divider()
      Button("Manage Worlds…") { isManagingWorlds = true }
    } label: {
      MeridianWorldMenuLabel(
        worldName: applicationState.activeWorld.name,
        compact: false
      )
    }
    .menuStyle(.button)
    .buttonStyle(.plain)
    .meridianWorldMenuChrome(compact: false)
    .focusEffectDisabled()
    .fixedSize(horizontal: true, vertical: false)
    .help(applicationState.activeWorld.name)
    .accessibilityLabel("Active World, \(applicationState.activeWorld.name)")
    .accessibilityHint("Switch or manage Worlds")
  }

  private var selectedView: WorldView {
    applicationState.activeWorld.viewPreferences.lastUsedView == .globe ? .globe : .list
  }

  private var surfaceBackground: Color {
    MeridianVisualStyle.surface
  }

  private var surfaceForeground: Color {
    MeridianVisualStyle.primary
  }

  private var surfaceTint: Color {
    MeridianVisualStyle.accent
  }

  private var viewBinding: Binding<WorldView> {
    Binding(
      get: { selectedView },
      set: { newValue in
        withAnimation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.38)) {
          _ = applicationState.setWorldView(newValue)
        }
      }
    )
  }

  private func surfaceTransition(insertingFrom insertion: Edge, removingTo removal: Edge)
    -> AnyTransition
  {
    guard !effectiveReduceMotion else { return .opacity }
    return .asymmetric(
      insertion: .move(edge: insertion).combined(with: .opacity),
      removal: .move(edge: removal).combined(with: .opacity)
    )
  }

}
