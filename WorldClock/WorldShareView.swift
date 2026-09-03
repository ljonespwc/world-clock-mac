import AppKit
import SwiftUI

struct WorldShareView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var artifacts: WorldShareArtifacts?
  @State private var cardImage: NSImage?
  @State private var errorMessage: String?
  @State private var sharingPicker: NSSharingServicePicker?

  private var world: World { applicationState.activeWorld }
  private var cardContent: WorldCardContent {
    WorldCardContent(world: world, selectedDate: applicationState.selectedDate)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .firstTextBaseline) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Share \(world.name)")
            .font(.system(size: 34, weight: .regular, design: .serif))
          Text("A visual preview and an independent, importable snapshot.")
            .foregroundStyle(MeridianPalette.muted)
        }
        Spacer()
        Button("Done") { dismiss() }
          .keyboardShortcut(.cancelAction)
      }
      .padding(28)

      Divider().overlay(MeridianPalette.separator)

      Group {
        if let cardImage {
          Image(nsImage: cardImage)
            .resizable()
            .aspectRatio(contentMode: .fit)
            .shadow(color: .black.opacity(0.14), radius: 18, y: 7)
            .padding(30)
            .accessibilityLabel(cardContent.accessibilitySummary)
        } else if let errorMessage {
          ContentUnavailableView(
            "Couldn’t prepare this World",
            systemImage: "exclamationmark.triangle",
            description: Text(errorMessage)
          )
        } else {
          ProgressView("Preparing World Card…")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)

      Divider().overlay(MeridianPalette.separator)

      HStack(spacing: 14) {
        VStack(alignment: .leading, spacing: 3) {
          Text("World Card · 1600 × 1000 PNG")
            .font(.callout.weight(.medium))
          Text("The attached .meridianworld file contains names, cities, timezones, coordinates, order, home, and view preferences only.")
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
        }
        Spacer()
        Button {
          showSharePicker()
        } label: {
          Label("Share Card and World…", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(.borderedProminent)
        .disabled(artifacts == nil)
      }
      .padding(22)
    }
    .frame(minWidth: 780, minHeight: 650)
    .background(MeridianPalette.paper)
    .task(id: world.id) { prepareArtifacts() }
    .onDisappear {
      if let artifacts { WorldShareArtifactBuilder.remove(artifacts) }
      artifacts = nil
      sharingPicker = nil
    }
  }

  @MainActor
  private func prepareArtifacts() {
    if let artifacts { WorldShareArtifactBuilder.remove(artifacts) }
    do {
      let prepared = try WorldShareArtifactBuilder.build(
        world: world,
        selectedDate: applicationState.selectedDate
      )
      artifacts = prepared
      cardImage = NSImage(contentsOf: prepared.cardURL)
      errorMessage = nil
    } catch {
      artifacts = nil
      cardImage = nil
      errorMessage = error.localizedDescription
    }
  }

  @MainActor
  private func showSharePicker() {
    guard
      let artifacts,
      let anchor = NSApp.keyWindow?.contentView
    else { return }
    let picker = NSSharingServicePicker(items: artifacts.itemURLs)
    sharingPicker = picker
    picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
  }
}
