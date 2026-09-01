import SwiftUI

struct WorldSurfaceView: View {
  enum Presentation {
    case menuBar
    case window
  }

  @EnvironmentObject private var applicationState: ApplicationState
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isManagingPlaces = false
  @State private var isSearching = false

  let presentation: Presentation

  var body: some View {
    Group {
      switch presentation {
      case .menuBar:
        CompactClockSurface()
      case .window:
        expandedSurface
      }
    }
    .background(MeridianPalette.paper)
    .foregroundStyle(MeridianPalette.ink)
    .tint(MeridianPalette.solar)
    .preferredColorScheme(.light)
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
      .animation(reduceMotion ? nil : .easeInOut(duration: 0.38), value: selectedView)
    }
    .frame(
      minWidth: 1_000,
      idealWidth: 1_120,
      minHeight: 780,
      idealHeight: 820,
      alignment: .top
    )
    .sheet(isPresented: $isManagingPlaces) {
      PlaceManagementView()
        .environmentObject(applicationState)
    }
    .sheet(isPresented: $isSearching) {
      PlaceSearchView()
        .environmentObject(applicationState)
    }
  }

  private var expandedToolbar: some View {
    HStack(spacing: 18) {
      Text(applicationState.activeWorld.name)
        .font(.title3.weight(.medium))

      Spacer(minLength: 12)

      Picker("View", selection: viewBinding) {
        Label("Places", systemImage: "list.bullet").tag(WorldView.list)
        Label("Globe", systemImage: "globe.americas.fill").tag(WorldView.globe)
      }
      .pickerStyle(.segmented)
      .labelsHidden()
      .frame(width: 210)
      .accessibilityLabel("Meridian view")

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
    }
    .padding(.horizontal, 42)
    .padding(.vertical, 14)
  }

  private var selectedView: WorldView {
    applicationState.activeWorld.viewPreferences.lastUsedView == .globe ? .globe : .list
  }

  private var viewBinding: Binding<WorldView> {
    Binding(
      get: { selectedView },
      set: { newValue in
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.38)) {
          _ = applicationState.setWorldView(newValue)
        }
      }
    )
  }

  private func surfaceTransition(insertingFrom insertion: Edge, removingTo removal: Edge)
    -> AnyTransition
  {
    guard !reduceMotion else { return .opacity }
    return .asymmetric(
      insertion: .move(edge: insertion).combined(with: .opacity),
      removal: .move(edge: removal).combined(with: .opacity)
    )
  }

}
