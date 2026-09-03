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

  let presentation: Presentation
  let onDismiss: () -> Void
  let onOpenExpanded: () -> Void
  let onOpenAmbient: () -> Void
  let onOpenSettings: () -> Void
  let onSearch: () -> Void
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
          onDismiss: onDismiss,
          onOpenExpanded: onOpenExpanded,
          onOpenAmbient: onOpenAmbient,
          onOpenSettings: onOpenSettings,
          onSearch: onSearch,
          onManageWorlds: { isManagingWorlds = true },
          onShareWorld: { isSharingWorld = true }
        )
      case .window:
        expandedSurface
      }
    }
    .background(MeridianPalette.paper)
    .foregroundStyle(MeridianPalette.ink)
    .tint(MeridianPalette.solar)
    .preferredColorScheme(.light)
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
    .onReceive(NotificationCenter.default.publisher(for: .meridianManageWorlds)) { _ in
      if presentation == .window { isManagingWorlds = true }
    }
    .onReceive(NotificationCenter.default.publisher(for: .meridianShareWorld)) { _ in
      if presentation == .window { isSharingWorld = true }
    }
    .sheet(isPresented: $isManagingWorlds) {
      WorldManagementView()
        .environmentObject(applicationState)
    }
    .sheet(isPresented: $isSharingWorld) {
      WorldShareView()
        .environmentObject(applicationState)
    }
  }

  private var expandedSurface: some View {
    VStack(spacing: 0) {
      expandedToolbar

      Divider()
        .overlay(MeridianPalette.separator)

      ZStack {
        if selectedView == .globe {
          IntegratedGlobeView(
            onSearch: { isSearching = true },
            onManagePlaces: { isManagingPlaces = true }
          )
          .transition(surfaceTransition(insertingFrom: .trailing, removingTo: .leading))
        } else {
          ExpandedClockSurface()
            .transition(surfaceTransition(insertingFrom: .leading, removingTo: .trailing))
        }
      }
      .animation(effectiveReduceMotion ? nil : .easeInOut(duration: 0.38), value: selectedView)
    }
    .frame(
      minWidth: 900,
      idealWidth: 1_120,
      minHeight: 600,
      idealHeight: 820,
      alignment: .top
    )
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
        HStack(spacing: 18) {
          worldMenu
          Spacer(minLength: 12)
          viewPicker
          toolbarActions
        }
      }
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 14)
  }

  private var toolbarActions: some View {
    HStack(spacing: 18) {
      Button {
        isSearching = true
      } label: {
        Label("Search", systemImage: "magnifyingglass")
      }
      .keyboardShortcut("f", modifiers: .command)
      .help("Search cities, regions, airports, or timezone abbreviations")

      Button {
        isManagingPlaces = true
      } label: {
        Label("My places", systemImage: "slider.horizontal.3")
      }

      Button {
        isSharingWorld = true
      } label: {
        Label("Share", systemImage: "square.and.arrow.up")
      }
      .help("Share a World Card and independent .meridianworld snapshot")

      Button(action: onOpenAmbient) {
        Label("Ambient", systemImage: "rectangle.inset.filled")
      }
      .help("Open the detachable Ambient Display")
    }
  }

  private var viewPicker: some View {
    Picker("View", selection: viewBinding) {
      Label("Places", systemImage: "list.bullet").tag(WorldView.list)
      Label("Globe", systemImage: "globe.americas.fill").tag(WorldView.globe)
    }
    .pickerStyle(.segmented)
    .labelsHidden()
    .frame(width: 210)
    .accessibilityLabel("Meridian view")
    .background {
      HStack(spacing: 0) {
        Button("Places") { _ = applicationState.setWorldView(.list) }
          .keyboardShortcut("1", modifiers: .command)
        Button("Globe") { _ = applicationState.setWorldView(.globe) }
          .keyboardShortcut("2", modifiers: .command)
      }
      .frame(width: 0, height: 0)
      .opacity(0)
      .accessibilityHidden(true)
    }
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
      HStack(spacing: 6) {
        Text(applicationState.activeWorld.name)
          .font(.title3.weight(.medium))
        Image(systemName: "chevron.down")
          .font(.caption2.weight(.semibold))
      }
    }
    .menuStyle(.borderlessButton)
    .fixedSize()
    .accessibilityLabel("Active World, \(applicationState.activeWorld.name)")
    .accessibilityHint("Switch or manage Worlds")
  }

  private var selectedView: WorldView {
    applicationState.activeWorld.viewPreferences.lastUsedView == .globe ? .globe : .list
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
