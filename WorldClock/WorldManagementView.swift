import SwiftUI

struct WorldManagementView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var selection: UUID?
  @State private var editor: WorldNameEditor?
  @State private var worldToDelete: World?

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Worlds")
            .font(.system(size: 34, weight: .regular, design: .serif))
          Text("Named views of the people and places in your life.")
            .foregroundStyle(MeridianPalette.muted)
        }
        Spacer()
        Button("Done") { dismiss() }
          .keyboardShortcut(.cancelAction)
      }
      .padding(28)

      Divider().overlay(MeridianPalette.separator)

      List(selection: $selection) {
        ForEach(applicationState.worlds) { world in
          WorldManagementRow(
            world: world,
            isActive: world.id == applicationState.activeWorldID,
            isPersonal: world.id == PersistedApplicationData.personalWorldID
          )
          .tag(world.id)
          .contextMenu {
            Button("Use World") { use(world.id) }
            Button("Rename…") { editor = .rename(world) }
            Divider()
            Button("Delete…", role: .destructive) { worldToDelete = world }
              .disabled(!canDelete(world))
          }
          .onTapGesture(count: 2) { use(world.id) }
        }
        .onMove(perform: move)
      }
      .listStyle(.inset)
      .onKeyPress(keys: [.return, .space]) { _ in
        guard let selection else { return .ignored }
        use(selection)
        return .handled
      }

      Divider().overlay(MeridianPalette.separator)

      HStack(spacing: 10) {
        Button {
          editor = .create
        } label: {
          Label("New World", systemImage: "plus")
        }

        Button("Rename…") {
          guard let selectedWorld else { return }
          editor = .rename(selectedWorld)
        }
        .disabled(selectedWorld == nil)

        Button("Delete…", role: .destructive) {
          worldToDelete = selectedWorld
        }
        .disabled(selectedWorld.map(canDelete) != true)

        Spacer()

        Button("Use World") {
          guard let selection else { return }
          use(selection)
        }
        .buttonStyle(.borderedProminent)
        .keyboardShortcut(.defaultAction)
        .disabled(selection == nil || selection == applicationState.activeWorldID)
      }
      .padding(20)
    }
    .frame(minWidth: 680, minHeight: 500)
    .background(MeridianPalette.paper)
    .onAppear { selection = applicationState.activeWorldID }
    .sheet(item: $editor) { editor in
      WorldNameEditorView(editor: editor)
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

  private var selectedWorld: World? {
    guard let selection else { return nil }
    return applicationState.worlds.first { $0.id == selection }
  }

  private func canDelete(_ world: World) -> Bool {
    world.id != PersistedApplicationData.personalWorldID && applicationState.worlds.count > 1
  }

  private func use(_ id: UUID) {
    _ = applicationState.switchWorld(to: id)
    selection = id
  }

  private func move(from source: IndexSet, to destination: Int) {
    var ids = applicationState.worlds.map(\.id)
    ids.move(fromOffsets: source, toOffset: destination)
    _ = applicationState.reorderWorlds(ids: ids)
  }
}

private struct WorldManagementRow: View {
  let world: World
  let isActive: Bool
  let isPersonal: Bool

  var body: some View {
    HStack(spacing: 14) {
      Image(systemName: "line.3.horizontal")
        .foregroundStyle(MeridianPalette.muted)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 7) {
          Text(world.name)
            .font(.system(size: 22, design: .serif))
          if isPersonal {
            Image(systemName: "lock.fill")
              .font(.caption2)
              .foregroundStyle(MeridianPalette.dusk)
              .help("Your private personal World cannot be deleted")
          }
        }
        Text("\(world.entries.count) \(world.entries.count == 1 ? "place" : "places") · Home: \(world.homeEntry?.displayName ?? "Missing")")
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }

      Spacer()

      if isActive {
        Label("Active", systemImage: "checkmark.circle.fill")
          .font(.callout.weight(.medium))
          .foregroundStyle(MeridianPalette.today)
      }
    }
    .padding(.vertical, 8)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(
      "\(world.name), \(world.entries.count) places, home \(world.homeEntry?.displayName ?? "missing")\(isActive ? ", active" : "")\(isPersonal ? ", private personal World" : "")"
    )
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
  @State private var name: String

  let editor: WorldNameEditor

  init(editor: WorldNameEditor) {
    self.editor = editor
    if case .rename(let world) = editor {
      _name = State(initialValue: world.name)
    } else {
      _name = State(initialValue: "")
    }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text(isCreating ? "New World" : "Rename World")
        .font(.system(size: 28, design: .serif))

      TextField("World name, such as Family or Toyo", text: $name)
        .textFieldStyle(.roundedBorder)
        .onSubmit(save)

      Text(isCreating
        ? "The new World begins with your current home place. Add people or places next."
        : "Only the local name changes. Shared copies remain independent.")
        .font(.caption)
        .foregroundStyle(MeridianPalette.muted)

      HStack {
        Spacer()
        Button("Cancel") { dismiss() }
          .keyboardShortcut(.cancelAction)
        Button(isCreating ? "Create" : "Save", action: save)
          .keyboardShortcut(.defaultAction)
          .disabled(trimmedName.isEmpty || trimmedName.count > WorldDocumentLimits.maximumWorldNameLength)
      }
    }
    .padding(26)
    .frame(width: 460)
    .background(MeridianPalette.paper)
  }

  private var isCreating: Bool {
    if case .create = editor { return true }
    return false
  }

  private var trimmedName: String {
    name.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  private func save() {
    if case .rename(let world) = editor {
      _ = applicationState.renameWorld(id: world.id, name: trimmedName)
    } else {
      _ = applicationState.createWorld(named: trimmedName)
    }
    dismiss()
  }
}
