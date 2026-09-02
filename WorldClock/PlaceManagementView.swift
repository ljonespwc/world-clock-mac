import SwiftUI

struct PlaceManagementView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var isSearching = false
  @State private var entryToRename: WorldEntry?

  private var world: World { applicationState.activeWorld }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 4) {
          Text("My places")
            .font(.system(size: 34, weight: .regular, design: .serif))
          Text("The people and places you carry with you.")
            .foregroundStyle(MeridianPalette.muted)
        }

        Spacer()

        Button("Done") { dismiss() }
          .keyboardShortcut(.defaultAction)
      }
      .padding(28)

      Divider()
        .overlay(MeridianPalette.separator)

      List {
        ForEach(world.orderedEntries) { entry in
          HStack(spacing: 14) {
            Image(systemName: "line.3.horizontal")
              .foregroundStyle(MeridianPalette.muted)
              .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
              HStack(alignment: .center, spacing: 7) {
                Text(entry.displayName)
                  .font(.system(size: 22, design: .serif))
                if entry.id == world.homeEntryID {
                  Image(systemName: "house.fill")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(MeridianPalette.solar)
                    .frame(width: 14, height: 14)
                    .accessibilityHidden(true)
                }
              }
              Text(entry.displayName == entry.city ? entry.timeZoneIdentifier : entry.city)
                .font(.caption)
                .foregroundStyle(MeridianPalette.muted)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
              "\(entry.displayName), \(entry.city)\(entry.id == world.homeEntryID ? ", home" : "")"
            )
            .accessibilityHint("Place details")

            Spacer()

            if let timeZone = entry.timeZone {
              Text(
                WorldTime.timeString(
                  at: applicationState.selectedDate,
                  in: timeZone,
                  clockFormat: world.viewPreferences.clockFormat
                )
              )
              .font(.body.monospacedDigit())
            }

            Button("Rename") { entryToRename = entry }
              .buttonStyle(.borderless)
              .accessibilityLabel("Rename \(entry.displayName)")
              .accessibilityHint("Opens a field for changing this place label")

            Button(role: .destructive) {
              _ = applicationState.removePlace(id: entry.id)
            } label: {
              Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .disabled(world.entries.count == 1)
            .accessibilityLabel("Delete \(entry.displayName)")
            .accessibilityHint(
              world.entries.count == 1
                ? "Unavailable because a World must keep one valid home place"
                : "Removes this place and offers an Undo action"
            )
            .help(
              world.entries.count == 1
                ? "A World must keep one valid home place"
                : "Remove \(entry.displayName)"
            )
          }
          .padding(.vertical, 7)
          .accessibilityElement(children: .contain)
        }
        .onMove(perform: move)
      }
      .listStyle(.inset)

      if let removal = applicationState.removableUndo {
        removalUndo(removal)
          .transition(.move(edge: .bottom).combined(with: .opacity))
      }

      Divider()
        .overlay(MeridianPalette.separator)

      HStack {
        Button {
          isSearching = true
        } label: {
          Label("Add place", systemImage: "plus")
        }
        .keyboardShortcut("f", modifiers: [.command, .shift])

        Spacer()
      }
      .padding(20)
    }
    .frame(minWidth: 720, minHeight: 560)
    .background(MeridianPalette.paper)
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
  }

  private func move(from source: IndexSet, to destination: Int) {
    var ids = world.orderedEntries.map(\.id)
    ids.move(fromOffsets: source, toOffset: destination)
    _ = applicationState.reorderPlaces(ids: ids)
  }

  private func removalUndo(_ removal: RemovedWorldEntry) -> some View {
    HStack(spacing: 14) {
      Text("Removed \(removal.entry.displayName)")

      Spacer()

      Button("Undo") { _ = applicationState.undoRemove() }
        .keyboardShortcut("z", modifiers: .command)
        .accessibilityLabel("Undo removing \(removal.entry.displayName)")
        .accessibilityHint("Restores the place, its order, details, and home status")
    }
    .font(.callout.weight(.medium))
    .padding(.horizontal, 20)
    .padding(.vertical, 12)
    .background(.regularMaterial)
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
  @State private var label: String

  let entry: WorldEntry

  init(entry: WorldEntry) {
    self.entry = entry
    _label = State(initialValue: entry.displayName == entry.city ? "" : entry.displayName)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      Text("Name \(entry.city)")
        .font(.system(size: 28, design: .serif))

      TextField("Personal label, such as Mum or Tokyo office", text: $label)
        .textFieldStyle(.roundedBorder)
        .onSubmit(save)

      Text("Leave this blank to use the city name.")
        .font(.caption)
        .foregroundStyle(MeridianPalette.muted)

      HStack {
        Spacer()
        Button("Cancel") { dismiss() }
          .keyboardShortcut(.cancelAction)
        Button("Save", action: save)
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(26)
    .frame(width: 440)
    .background(MeridianPalette.paper)
  }

  private func save() {
    _ = applicationState.renamePlace(id: entry.id, label: label)
    dismiss()
  }
}
