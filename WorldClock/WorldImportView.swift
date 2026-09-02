import Foundation
import SwiftUI

enum WorldImportLoadResult: Equatable {
  case ready(MeridianWorldDocument, WorldImportPreview)
  case failed(String)
}

enum WorldImportLoader {
  static func load(url: URL) -> WorldImportLoadResult {
    guard WorldDocumentOpenRoute.route(for: url) == .importPreview else {
      return .failed("Choose a file ending in .meridianworld.")
    }
    do {
      let values = try url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
      guard values.isRegularFile == true else {
        return .failed(WorldDocumentError.malformed.localizedDescription)
      }
      if let size = values.fileSize, size > WorldDocumentLimits.maximumFileBytes {
        return .failed(
          WorldDocumentError.oversized(
            maximumBytes: WorldDocumentLimits.maximumFileBytes
          ).localizedDescription
        )
      }
      let document = try WorldDocumentCodec.decode(Data(contentsOf: url, options: .mappedIfSafe))
      return .ready(document, WorldImportPreview(world: document.world))
    } catch {
      return .failed(error.localizedDescription)
    }
  }
}

struct WorldImportView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var result: WorldImportLoadResult
  @State private var importedName: String?

  let onClose: () -> Void

  init(url: URL, onClose: @escaping () -> Void) {
    _result = State(initialValue: WorldImportLoader.load(url: url))
    self.onClose = onClose
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header
      Divider().overlay(MeridianPalette.separator)
      content
      Divider().overlay(MeridianPalette.separator)
      actions
    }
    .frame(minWidth: 700, minHeight: 580)
    .background(MeridianPalette.paper)
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 5) {
      Text(importedName == nil ? "Preview shared World" : "World imported")
        .font(.system(size: 34, weight: .regular, design: .serif))
      Text(importedName == nil
        ? "Review exactly what will be copied to this Mac."
        : "\(importedName ?? "This World") is now an independent local copy.")
        .foregroundStyle(MeridianPalette.muted)
    }
    .padding(28)
  }

  @ViewBuilder
  private var content: some View {
    switch result {
    case .failed(let message):
      ContentUnavailableView(
        "This World can’t be opened",
        systemImage: "doc.badge.ellipsis",
        description: Text(message)
      )
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    case .ready(_, let preview):
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          HStack(alignment: .firstTextBaseline) {
            Text(preview.worldName)
              .font(.system(size: 28, design: .serif))
            Spacer()
            Text("\(preview.entries.count) \(preview.entries.count == 1 ? "place" : "places")")
              .foregroundStyle(MeridianPalette.muted)
          }

          VStack(spacing: 0) {
            ForEach(Array(preview.entries.enumerated()), id: \.offset) { _, entry in
              importRow(entry)
              if entry != preview.entries.last {
                Divider().overlay(MeridianPalette.separator)
              }
            }
          }

          VStack(alignment: .leading, spacing: 7) {
            Text("World preferences")
              .font(.headline)
            Text("Clock: \(label(preview.clockFormat)) · Units: \(label(preview.units)) · Offsets: \(label(preview.offsetMode)) · Preferred view: \(label(preview.preferredView))")
              .foregroundStyle(MeridianPalette.muted)
          }

          Label(
            "Importing always creates a new independent local copy. It will not replace, merge with, or stay linked to another World.",
            systemImage: "doc.on.doc"
          )
          .font(.callout.weight(.medium))
          .foregroundStyle(MeridianPalette.dusk)
        }
        .padding(28)
      }
    }
  }

  private var actions: some View {
    HStack {
      Spacer()
      Button(importedName == nil ? "Cancel" : "Done") { onClose() }
        .keyboardShortcut(.cancelAction)
      if importedName == nil, case .ready(let document, _) = result {
        Button("Import World") {
          guard let id = applicationState.importWorld(document.world) else { return }
          importedName = applicationState.worlds.first { $0.id == id }?.name
        }
        .buttonStyle(.borderedProminent)
        .keyboardShortcut(.defaultAction)
      }
    }
    .padding(20)
  }

  private func importRow(_ entry: WorldImportPreview.Entry) -> some View {
    HStack(spacing: 14) {
      Image(systemName: entry.isHome ? "house.fill" : "mappin")
        .foregroundStyle(entry.isHome ? MeridianPalette.solar : MeridianPalette.dusk)
        .frame(width: 20)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(entry.displayName)
          .font(.system(size: 20, design: .serif))
        if let personLabel = entry.personLabel {
          Text("Person label: \(personLabel)")
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
        }
        if let placeLabel = entry.placeLabel {
          Text("Place label: \(placeLabel)")
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
        }
        Text("City: \(entry.city) · Timezone: \(entry.timeZoneIdentifier)")
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
      }
      Spacer()
      Text(String(format: "%.4f, %.4f", entry.coordinates.latitude, entry.coordinates.longitude))
        .font(.caption.monospacedDigit())
        .foregroundStyle(MeridianPalette.muted)
    }
    .padding(.vertical, 9)
    .accessibilityElement(children: .combine)
    .accessibilityLabel(importAccessibilityLabel(entry))
  }

  private func importAccessibilityLabel(_ entry: WorldImportPreview.Entry) -> String {
    var parts = [entry.displayName]
    if let personLabel = entry.personLabel { parts.append("person label \(personLabel)") }
    if let placeLabel = entry.placeLabel { parts.append("place label \(placeLabel)") }
    parts.append("city \(entry.city)")
    parts.append("timezone \(entry.timeZoneIdentifier)")
    parts.append(String(format: "latitude %.4f, longitude %.4f", entry.coordinates.latitude, entry.coordinates.longitude))
    if entry.isHome { parts.append("home") }
    return parts.joined(separator: ", ")
  }

  private func label(_ value: ClockFormat) -> String {
    switch value {
    case .system: "System"
    case .twelveHour: "12-hour"
    case .twentyFourHour: "24-hour"
    }
  }

  private func label(_ value: MeasurementUnits) -> String {
    switch value {
    case .system: "System"
    case .metric: "Metric"
    case .imperial: "Imperial"
    }
  }

  private func label(_ value: OffsetMode) -> String {
    switch value {
    case .relativeToHome: "From home"
    case .utc: "UTC"
    }
  }

  private func label(_ value: WorldView) -> String {
    switch value {
    case .list: "Places"
    case .globe: "Globe"
    case .ambient: "Ambient"
    }
  }
}
