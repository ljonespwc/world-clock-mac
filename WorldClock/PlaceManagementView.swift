import SwiftUI

enum PlaceManagementStyle {
  static let minimumWidth: CGFloat = 720
  static let idealWidth: CGFloat = 820
  static let minimumHeight: CGFloat = 560
  static let idealHeight: CGFloat = 680
  static let rowHeight: CGFloat = 74
  static let accessibilityRowHeight: CGFloat = 104
  static let homeActionWidth: CGFloat = 112
}

struct PlaceManagementView: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var isSearching = false
  @State private var entryToRename: WorldEntry?
  @FocusState private var closeButtonFocused: Bool

  private var world: World { applicationState.activeWorld }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header

      ZStack(alignment: .bottom) {
        List {
          ForEach(world.orderedEntries) { entry in
            placeRow(entry)
              .listRowInsets(EdgeInsets())
              .listRowBackground(Color.clear)
              .listRowSeparator(.hidden)
          }
          .onMove(perform: move)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.clear)

        if let removal = applicationState.removableUndo {
          removalUndo(removal)
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .transition(.move(edge: .bottom).combined(with: .opacity))
        }
      }

      footer
    }
    .frame(
      minWidth: PlaceManagementStyle.minimumWidth,
      idealWidth: PlaceManagementStyle.idealWidth,
      minHeight: PlaceManagementStyle.minimumHeight,
      idealHeight: PlaceManagementStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .sheet(isPresented: $isSearching) {
      PlaceSearchView(onComplete: {})
        .environmentObject(applicationState)
    }
    .sheet(item: $entryToRename) { entry in
      PlaceRenameView(entry: entry)
        .environmentObject(applicationState)
    }
    .onDisappear {
      applicationState.clearRemoveUndo()
    }
    .animation(
      reduceMotion ? nil : .easeInOut(duration: 0.2),
      value: applicationState.removableUndo?.entry.id
    )
    .task {
      await Task.yield()
      closeButtonFocused = false
    }
  }

  private var header: some View {
    HStack(alignment: .center, spacing: 20) {
      VStack(alignment: .leading, spacing: 5) {
        Text("Edit Places")
          .font(.system(size: 30, weight: .medium))
          .tracking(1.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Arrange the people and places in \(world.name).")
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
      }

      Spacer(minLength: 24)

      Button { dismiss() } label: {
        Label("Close", systemImage: "xmark")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
      .keyboardShortcut(.cancelAction)
      .focused($closeButtonFocused)
    }
    .padding(.horizontal, 28)
    .padding(.top, 26)
    .padding(.bottom, 18)
  }

  private var footer: some View {
    HStack {
      Button {
        isSearching = true
      } label: {
        Label("Add Place", systemImage: "plus")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
      .keyboardShortcut("f", modifiers: [.command, .shift])

      Spacer()
    }
    .padding(.horizontal, 24)
    .padding(.top, 12)
    .padding(.bottom, 20)
  }

  private func placeRow(_ entry: WorldEntry) -> some View {
    let isHome = entry.id == world.homeEntryID
    let canRemove = world.entries.count > 1

    return HStack(spacing: 12) {
      Image(systemName: "line.3.horizontal")
        .font(.system(size: 15, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.tertiary)
        .frame(width: 24)
        .accessibilityHidden(true)

      Image(systemName: isHome ? "house" : "circle")
        .font(.system(size: isHome ? 16 : 5, weight: .medium))
        .foregroundStyle(isHome ? MeridianVisualStyle.accent : MeridianVisualStyle.tertiary)
        .frame(width: 22, height: 22)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 4) {
        Text(entry.displayName.uppercased())
          .font(.system(size: 19, weight: .medium))
          .tracking(0.7)
          .foregroundStyle(MeridianVisualStyle.primary)
          .lineLimit(1)
          .minimumScaleFactor(0.78)

        Text(placeContext(for: entry))
          .font(.caption)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .accessibilityElement(children: .combine)
      .accessibilityLabel(
        "\(entry.displayName), \(entry.city)\(isHome ? ", home" : "")"
      )
      .accessibilityHint("Place details")

      if let timeZone = entry.timeZone {
        ClockTimeText(
          value: WorldTime.timeString(
            at: applicationState.selectedDate,
            in: timeZone,
            clockFormat: world.viewPreferences.clockFormat
          ),
          primarySize: dynamicTypeSize.isAccessibilitySize ? 27 : 25,
          periodSize: dynamicTypeSize.isAccessibilitySize ? 13 : 12,
          customFontName: MeridianVisualStyle.clockFontName,
          periodSpacing: MeridianVisualStyle.clockPeriodSpacing,
          design: .default,
          weight: .light
        )
        .foregroundStyle(MeridianVisualStyle.primary)
        .frame(minWidth: 96, alignment: .trailing)
        .accessibilityLabel(
          WorldTime.timeString(
            at: applicationState.selectedDate,
            in: timeZone,
            clockFormat: world.viewPreferences.clockFormat
          )
        )
      }

      Group {
        if isHome {
          Color.clear
            .accessibilityHidden(true)
        } else {
          Button {
            _ = applicationState.setHomePlace(id: entry.id)
          } label: {
            Label("Make Home", systemImage: "house")
          }
          .buttonStyle(MeridianRowActionButtonStyle())
          .accessibilityLabel("Make \(entry.displayName) home")
          .accessibilityHint("Uses \(entry.city) as this World’s reference place")
          .help("Make \(entry.displayName) the home place for \(world.name)")
        }
      }
      .frame(width: PlaceManagementStyle.homeActionWidth, alignment: .trailing)

      Button {
        entryToRename = entry
      } label: {
        Label("Rename", systemImage: "square.and.pencil")
      }
      .buttonStyle(MeridianRowActionButtonStyle())
      .accessibilityLabel("Rename \(entry.displayName)")
      .accessibilityHint("Opens a field for changing this place label")

      Button(role: .destructive) {
        _ = applicationState.removePlace(id: entry.id)
      } label: {
        Image(systemName: "trash")
          .frame(width: 18, height: 18)
      }
      .buttonStyle(MeridianRowActionButtonStyle(isDestructive: true))
      .disabled(!canRemove)
      .accessibilityLabel("Delete \(entry.displayName)")
      .accessibilityHint(
        canRemove
          ? "Removes this place and offers an Undo action"
          : "Unavailable because a World must keep one valid home place"
      )
      .help(
        canRemove
          ? "Remove \(entry.displayName)"
          : "A World must keep one valid home place"
      )
    }
    .padding(.horizontal, 24)
    .frame(
      minHeight: dynamicTypeSize.isAccessibilitySize
        ? PlaceManagementStyle.accessibilityRowHeight
        : PlaceManagementStyle.rowHeight
    )
    .overlay(alignment: .bottom) {
      Rectangle()
        .fill(
          colorSchemeContrast == .increased
            ? Color.white.opacity(0.22)
            : MeridianVisualStyle.separator
        )
        .frame(height: 1)
        .padding(.leading, 58)
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .contain)
  }

  private func placeContext(for entry: WorldEntry) -> String {
    guard let timeZone = entry.timeZone else { return entry.city }
    let abbreviation = WorldTime.timeZoneAbbreviation(
      at: applicationState.selectedDate,
      in: timeZone
    )
    if entry.displayName == entry.city {
      return "\(abbreviation) · \(entry.timeZoneIdentifier)"
    }
    return "\(entry.city) · \(abbreviation)"
  }

  private func move(from source: IndexSet, to destination: Int) {
    var ids = world.orderedEntries.map(\.id)
    ids.move(fromOffsets: source, toOffset: destination)
    _ = applicationState.reorderPlaces(ids: ids)
  }

  private func removalUndo(_ removal: RemovedWorldEntry) -> some View {
    HStack(spacing: 14) {
      Image(systemName: "arrow.uturn.backward")
        .foregroundStyle(MeridianVisualStyle.accent)
        .accessibilityHidden(true)

      Text("Removed \(removal.entry.displayName)")
        .foregroundStyle(MeridianVisualStyle.primary)

      Spacer()

      Button("Undo") { _ = applicationState.undoRemove() }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
        .keyboardShortcut("z", modifiers: .command)
        .accessibilityLabel("Undo removing \(removal.entry.displayName)")
        .accessibilityHint("Restores the place, its order, details, and home status")
    }
    .font(.callout.weight(.medium))
    .padding(.horizontal, 16)
    .frame(height: 52)
    .background {
      RoundedRectangle(cornerRadius: 10, style: .continuous)
        .fill(Color(red: 0.055, green: 0.073, blue: 0.088).opacity(0.98))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
    }
    .overlay {
      RoundedRectangle(cornerRadius: 10, style: .continuous)
        .stroke(Color.white.opacity(0.14), lineWidth: 1)
    }
    .task(id: removal.entry.id) {
      do {
        try await Task.sleep(for: PlaceRemovalUndoPolicy.opportunityDuration)
        guard applicationState.removableUndo?.entry.id == removal.entry.id else { return }
        applicationState.clearRemoveUndo()
      } catch {}
    }
    .accessibilityElement(children: .contain)
  }
}

private struct PlaceRenameView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @FocusState private var labelFocused: Bool
  @State private var label: String

  let entry: WorldEntry

  init(entry: WorldEntry) {
    self.entry = entry
    _label = State(initialValue: entry.displayName == entry.city ? "" : entry.displayName)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: 20) {
        VStack(alignment: .leading, spacing: 5) {
          Text("Rename Place")
            .font(.system(size: 28, weight: .medium))
            .tracking(1.1)
            .foregroundStyle(MeridianVisualStyle.primary)

          Text(entry.city)
            .font(.callout)
            .foregroundStyle(MeridianVisualStyle.secondary)
        }

        Spacer()

        Button("Cancel") { dismiss() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
          .keyboardShortcut(.cancelAction)
      }

      TextField("Person or place label", text: $label)
        .textFieldStyle(.plain)
        .font(.system(size: 18))
        .foregroundStyle(MeridianVisualStyle.primary)
        .tint(MeridianVisualStyle.accent)
        .focused($labelFocused)
        .onSubmit(save)
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
        .overlay {
          RoundedRectangle(cornerRadius: 10)
            .stroke(
              labelFocused ? MeridianVisualStyle.accent.opacity(0.62) : Color.white.opacity(0.14),
              lineWidth: labelFocused ? 1.5 : 1
            )
        }
        .padding(.top, 24)

      Text("Leave blank to use the city name.")
        .font(.caption)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .padding(.top, 8)

      HStack {
        Spacer()
        Button("Save", action: save)
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
          .disabled(!canSave)
          .opacity(canSave ? 1 : 0.34)
      }
      .padding(.top, 24)
    }
    .padding(26)
    .frame(width: 480)
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .onAppear { labelFocused = true }
  }

  private func save() {
    guard canSave, applicationState.renamePlace(id: entry.id, label: label) else { return }
    dismiss()
  }

  private var canSave: Bool {
    label.trimmingCharacters(in: .whitespacesAndNewlines).count
      <= WorldDocumentLimits.maximumLabelLength
  }
}
