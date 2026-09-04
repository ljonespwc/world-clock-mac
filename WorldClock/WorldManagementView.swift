import SwiftUI

enum WorldManagementStyle {
  static let minimumWidth: CGFloat = 720
  static let idealWidth: CGFloat = 820
  static let minimumHeight: CGFloat = 560
  static let idealHeight: CGFloat = 640
  static let rowHeight: CGFloat = 82
  static let accessibilityRowHeight: CGFloat = 116
  static let editorWidth: CGFloat = 500

  static func placesActionTitle(entryCount: Int) -> String {
    entryCount <= 1 ? "Add Places" : "Edit Places"
  }
}

struct WorldManagementView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var selection: UUID?
  @State private var editor: WorldNameEditor?
  @State private var worldToDelete: World?
  @State private var worldAwaitingPlacesFocus: UUID?
  @FocusState private var closeButtonFocused: Bool
  @FocusState private var focusedPlacesWorldID: UUID?

  let onManagePlaces: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header
      worldList
      footer
    }
    .frame(
      minWidth: WorldManagementStyle.minimumWidth,
      idealWidth: WorldManagementStyle.idealWidth,
      minHeight: WorldManagementStyle.minimumHeight,
      idealHeight: WorldManagementStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .onAppear { selection = applicationState.activeWorldID }
    .task {
      await Task.yield()
      closeButtonFocused = false
    }
    .sheet(item: $editor, onDismiss: focusCreatedWorldPlacesActionIfNeeded) { editor in
      WorldNameEditorView(editor: editor) { worldID in
        selection = worldID
        worldAwaitingPlacesFocus = worldID
      }
        .environmentObject(applicationState)
    }
    .alert(
      "Delete \(worldToDelete?.name ?? "World")?",
      isPresented: Binding(
        get: { worldToDelete != nil },
        set: { if !$0 { worldToDelete = nil } }
      ),
      presenting: worldToDelete
    ) { world in
      Button("Cancel", role: .cancel) { worldToDelete = nil }
      Button("Delete", role: .destructive) {
        _ = applicationState.deleteWorld(id: world.id)
        selection = applicationState.activeWorldID
        worldToDelete = nil
      }
    } message: { world in
      Text("This removes \(world.name) from this Mac. Shared copies are unaffected.")
    }
  }

  private var header: some View {
    HStack(alignment: .center, spacing: 20) {
      VStack(alignment: .leading, spacing: 5) {
        Text("Worlds")
          .font(.system(size: 30, weight: .medium))
          .tracking(1.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Switch and manage the people and places in your life.")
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

  private var worldList: some View {
    List {
      ForEach(applicationState.worlds) { world in
        WorldManagementRow(
          world: world,
          isActive: world.id == applicationState.activeWorldID,
          isPersonal: world.id == PersistedApplicationData.personalWorldID,
          isSelected: world.id == selection,
          canDelete: canDelete(world),
          focusedPlacesWorldID: $focusedPlacesWorldID,
          onSelect: { selection = world.id },
          onSwitch: { use(world.id) },
          onManagePlaces: onManagePlaces,
          onRename: { editor = .rename(world) },
          onDelete: { worldToDelete = world }
        )
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .contextMenu {
          Button("Switch to") { use(world.id) }
            .disabled(world.id == applicationState.activeWorldID)
          if world.id == applicationState.activeWorldID {
            Button(WorldManagementStyle.placesActionTitle(entryCount: world.entries.count)) {
              onManagePlaces()
            }
          }
          Button("Rename…") { editor = .rename(world) }
          Divider()
          Button("Delete…", role: .destructive) { worldToDelete = world }
            .disabled(!canDelete(world))
        }
      }
    }
    .listStyle(.plain)
    .scrollContentBackground(.hidden)
    .background(Color.clear)
    .onKeyPress(keys: [.return, .space]) { _ in
      guard focusedPlacesWorldID == nil else { return .ignored }
      guard let selection else { return .ignored }
      use(selection)
      return .handled
    }
    .onMoveCommand(perform: moveSelection)
  }

  private var footer: some View {
    HStack(spacing: 10) {
      Button {
        editor = .create
      } label: {
        Label("New World", systemImage: "plus")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
    }
    .padding(.horizontal, 24)
    .padding(.top, 12)
    .padding(.bottom, 20)
  }

  private func canDelete(_ world: World) -> Bool {
    world.id != PersistedApplicationData.personalWorldID && applicationState.worlds.count > 1
  }

  private func use(_ id: UUID) {
    focusedPlacesWorldID = nil
    _ = applicationState.switchWorld(to: id)
    selection = id
  }

  private func moveSelection(_ direction: MoveCommandDirection) {
    let ids = applicationState.worlds.map(\.id)
    guard !ids.isEmpty else { return }
    let currentIndex = selection.flatMap { ids.firstIndex(of: $0) }
      ?? ids.firstIndex(of: applicationState.activeWorldID)
      ?? 0

    switch direction {
    case .up:
      selection = ids[max(0, currentIndex - 1)]
    case .down:
      selection = ids[min(ids.count - 1, currentIndex + 1)]
    default:
      break
    }
  }

  private func focusCreatedWorldPlacesActionIfNeeded() {
    guard let worldID = worldAwaitingPlacesFocus else { return }
    worldAwaitingPlacesFocus = nil
    Task { @MainActor in
      await Task.yield()
      focusedPlacesWorldID = worldID
    }
  }

}

private struct WorldManagementRow: View {
  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  let world: World
  let isActive: Bool
  let isPersonal: Bool
  let isSelected: Bool
  let canDelete: Bool
  let focusedPlacesWorldID: FocusState<UUID?>.Binding
  let onSelect: () -> Void
  let onSwitch: () -> Void
  let onManagePlaces: () -> Void
  let onRename: () -> Void
  let onDelete: () -> Void

  var body: some View {
    HStack(spacing: 12) {
      identity

      if !isActive {
        Button("Switch to", action: onSwitch)
          .buttonStyle(MeridianRowActionButtonStyle())
      } else {
        Button(action: onManagePlaces) {
          Label(
            WorldManagementStyle.placesActionTitle(entryCount: world.entries.count),
            systemImage: world.entries.count == 1 ? "plus" : "mappin.and.ellipse"
          )
        }
        .buttonStyle(MeridianRowActionButtonStyle())
        .focused(focusedPlacesWorldID, equals: world.id)
      }

      Button(action: onRename) {
        Label("Rename", systemImage: "square.and.pencil")
      }
      .buttonStyle(MeridianRowActionButtonStyle())

      Button(role: .destructive, action: onDelete) {
        Image(systemName: "trash")
          .frame(width: 16, height: 16)
      }
      .buttonStyle(MeridianRowActionButtonStyle(isDestructive: true))
      .disabled(!canDelete)
      .help(deleteHelp)
      .accessibilityLabel("Delete \(world.name)")
    }
    .padding(.horizontal, 24)
    .frame(
      minHeight: dynamicTypeSize.isAccessibilitySize
        ? WorldManagementStyle.accessibilityRowHeight
        : WorldManagementStyle.rowHeight
    )
    .background(isSelected ? selectionColor : Color.clear)
    .overlay(alignment: .bottom) {
      Rectangle()
        .fill(separatorColor)
        .frame(height: 1)
        .padding(.leading, 58)
    }
    .contentShape(Rectangle())
  }

  private var identity: some View {
    HStack(spacing: 12) {
      VStack(spacing: 3) {
        Image(systemName: isActive ? "checkmark.circle.fill" : "circle")
          .font(.system(size: isActive ? 16 : 6, weight: .medium))
          .foregroundStyle(isActive ? MeridianVisualStyle.accent : MeridianVisualStyle.tertiary)

        if isActive {
          Text("Active")
            .font(.system(size: 8, weight: .semibold))
            .textCase(.uppercase)
            .tracking(0.5)
            .foregroundStyle(MeridianVisualStyle.accent)
        }
      }
      .frame(width: 44, height: 36)
      .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 5) {
        HStack(spacing: 8) {
          Text(world.name.uppercased())
            .font(.system(size: 19, weight: .medium))
            .tracking(0.7)
            .foregroundStyle(MeridianVisualStyle.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.78)

          if isPersonal {
            Label("Personal", systemImage: "lock.fill")
              .font(.caption2.weight(.medium))
              .textCase(.uppercase)
              .tracking(0.6)
              .foregroundStyle(MeridianVisualStyle.secondary)
              .help("Your private personal World cannot be deleted")
          }
        }

        Text(worldSummary)
          .font(.caption)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(Rectangle())
    .onTapGesture(perform: onSelect)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(accessibilitySummary)
    .accessibilityHint("Press Return to switch to this World")
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }

  private var worldSummary: String {
    let placeCount = "\(world.entries.count) \(world.entries.count == 1 ? "place" : "places")"
    return "\(placeCount) · Home: \(world.homeEntry?.displayName ?? "Missing")"
  }

  private var accessibilitySummary: String {
    "\(world.name), \(worldSummary)\(isActive ? ", active" : "")\(isPersonal ? ", private personal World" : "")"
  }

  private var deleteHelp: String {
    if isPersonal {
      return "Your personal World cannot be deleted"
    }
    return canDelete ? "Delete \(world.name)" : "Meridian must keep at least one World"
  }

  private var selectionColor: Color {
    colorSchemeContrast == .increased
      ? MeridianVisualStyle.accent.opacity(0.20)
      : MeridianVisualStyle.selection
  }

  private var separatorColor: Color {
    colorSchemeContrast == .increased
      ? Color.white.opacity(0.22)
      : MeridianVisualStyle.separator
  }
}

private enum WorldNameEditor: Identifiable {
  case create
  case rename(World)

  var id: String {
    switch self {
    case .create: "create"
    case .rename(let world): "rename-\(world.id.uuidString)"
    }
  }
}

private struct WorldNameEditorView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @FocusState private var nameFocused: Bool
  @State private var name: String

  let editor: WorldNameEditor
  let onCreated: (UUID) -> Void

  init(editor: WorldNameEditor, onCreated: @escaping (UUID) -> Void) {
    self.editor = editor
    self.onCreated = onCreated
    if case .rename(let world) = editor {
      _name = State(initialValue: world.name)
    } else {
      _name = State(initialValue: "")
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(isCreating ? "New World" : "Rename World")
        .font(.system(size: 28, weight: .medium))
        .tracking(1.2)
        .foregroundStyle(MeridianVisualStyle.primary)

      Text(isCreating
        ? "Give this group of people and places a name."
        : "Choose the name shown throughout Meridian.")
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .padding(.top, 5)

      TextField("World name, such as Family or Toyo", text: $name)
        .textFieldStyle(.plain)
        .font(.body)
        .foregroundStyle(MeridianVisualStyle.primary)
        .tint(MeridianVisualStyle.accent)
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background {
          RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Color.white.opacity(0.045))
        }
        .overlay {
          RoundedRectangle(cornerRadius: 8, style: .continuous)
            .stroke(Color.white.opacity(0.14), lineWidth: 1)
        }
        .focused($nameFocused)
        .onSubmit(save)
        .padding(.top, 22)

      Text(isCreating
        ? "The new World starts with your current home place. You can add more places next."
        : "Only this local name changes. Shared copies remain independent.")
        .font(.caption)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .padding(.top, 10)

      HStack(spacing: 10) {
        Spacer()

        Button("Cancel") { dismiss() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
          .keyboardShortcut(.cancelAction)

        Button(isCreating ? "Create" : "Save", action: save)
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
          .disabled(!canSave)
          .opacity(canSave ? 1 : 0.34)
      }
      .padding(.top, 24)
    }
    .padding(28)
    .frame(width: WorldManagementStyle.editorWidth)
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .task { nameFocused = true }
  }

  private var isCreating: Bool {
    if case .create = editor { return true }
    return false
  }

  private var trimmedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private var canSave: Bool {
    !trimmedName.isEmpty && trimmedName.count <= WorldDocumentLimits.maximumWorldNameLength
  }

  private func save() {
    guard canSave else { return }
    if case .rename(let world) = editor {
      _ = applicationState.renameWorld(id: world.id, name: trimmedName)
    } else if let worldID = applicationState.createWorld(named: trimmedName) {
      onCreated(worldID)
    } else {
      return
    }
    dismiss()
  }
}
