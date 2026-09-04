import Foundation
import SwiftUI

enum WorldImportStyle {
  static let minimumWidth: CGFloat = 720
  static let idealWidth: CGFloat = 820
  static let minimumHeight: CGFloat = 560
  static let idealHeight: CGFloat = 660
  static let rowHeight: CGFloat = 70
  static let accessibilityRowHeight: CGFloat = 104

  static func supplementaryLabel(
    displayName: String,
    personLabel: String?,
    placeLabel: String?,
    city: String
  ) -> String {
    var parts: [String] = []
    if let personLabel,
       !matches(personLabel, displayName),
       !matches(personLabel, city) {
      parts.append("Person: \(personLabel)")
    }
    if let placeLabel,
       !matches(placeLabel, displayName),
       !matches(placeLabel, city) {
      parts.append("Place: \(placeLabel)")
    }
    return parts.joined(separator: " · ")
  }

  private static func matches(_ first: String, _ second: String) -> Bool {
    first.compare(second, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
  }

  static func placeContext(city: String, timeZoneIdentifier: String, at date: Date) -> String {
    guard let timeZone = TimeZone(identifier: timeZoneIdentifier) else { return city }
    return "\(city) · \(WorldTime.timeZoneAbbreviation(at: date, in: timeZone))"
  }
}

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
  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
      content
      actions
    }
    .frame(
      minWidth: WorldImportStyle.minimumWidth,
      idealWidth: WorldImportStyle.idealWidth,
      minHeight: WorldImportStyle.minimumHeight,
      idealHeight: WorldImportStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
  }

  private var header: some View {
    HStack(alignment: .center, spacing: 18) {
      VStack(alignment: .leading, spacing: 5) {
        Text(importedName == nil ? "Import World" : "World Imported")
          .font(.system(size: 30, weight: .medium))
          .tracking(1.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text(headerDetail)
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(2)
      }

      Spacer(minLength: 24)

      if importedName != nil {
        Image(systemName: "checkmark.circle.fill")
          .font(.system(size: 24, weight: .medium))
          .foregroundStyle(MeridianVisualStyle.live)
          .accessibilityHidden(true)
      }
    }
    .padding(.horizontal, 28)
    .padding(.top, 26)
    .padding(.bottom, 18)
  }

  private var headerDetail: String {
    if let importedName {
      return "\(importedName) is now active as an independent local World."
    }
    switch result {
    case .ready:
      return "Review the people, places, and preferences before adding an independent copy to this Mac."
    case .failed:
      return "Meridian didn’t import or change anything on this Mac."
    }
  }

  @ViewBuilder
  private var content: some View {
    switch result {
    case .failed(let message):
      failure(message)
    case .ready(_, let preview):
      previewContent(preview)
    }
  }

  private func failure(_ message: String) -> some View {
    VStack(spacing: 14) {
      Image(systemName: "doc.badge.ellipsis")
        .font(.system(size: 42, weight: .light))
        .foregroundStyle(MeridianVisualStyle.accent)
        .accessibilityHidden(true)

      Text("This World can’t be opened")
        .font(.system(size: 22, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.primary)

      Text(message)
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: 460)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(32)
    .accessibilityElement(children: .combine)
  }

  private func previewContent(_ preview: WorldImportPreview) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
          Text(preview.worldName.uppercased())
            .font(.system(size: 25, weight: .medium))
            .tracking(0.8)
            .foregroundStyle(MeridianVisualStyle.primary)
            .lineLimit(2)

          Spacer(minLength: 18)

          Text("\(preview.entries.count) \(preview.entries.count == 1 ? "PLACE" : "PLACES")")
            .font(.caption.weight(.semibold))
            .tracking(0.8)
            .foregroundStyle(MeridianVisualStyle.accent)
        }

        VStack(spacing: 0) {
          ForEach(Array(preview.entries.enumerated()), id: \.offset) { index, entry in
            importRow(entry)
            if index < preview.entries.count - 1 {
              Rectangle()
                .fill(separatorColor)
                .frame(height: 1)
                .padding(.leading, 50)
            }
          }
        }

        Label {
          Text("Creates a new independent World. It won’t replace, merge with, or stay linked to another World.")
            .fixedSize(horizontal: false, vertical: true)
        } icon: {
          Image(systemName: "doc.on.doc")
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(MeridianVisualStyle.accent)
      }
      .padding(.horizontal, 28)
      .padding(.bottom, 22)
    }
  }

  private var actions: some View {
    HStack(spacing: 10) {
      Spacer()

      Button(closeActionTitle) { onClose() }
        .buttonStyle(MeridianNavigationActionButtonStyle(
          emphasis: closeActionEmphasis
        ))
        .keyboardShortcut(.cancelAction)

      if importedName == nil, case .ready(let document, _) = result {
        Button("Import World") {
          guard let id = applicationState.importWorld(document.world) else { return }
          importedName = applicationState.worlds.first { $0.id == id }?.name
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
        .keyboardShortcut(.defaultAction)
      }
    }
    .padding(.horizontal, 24)
    .padding(.top, 12)
    .padding(.bottom, 20)
  }

  private var closeActionTitle: String {
    if importedName != nil { return "Done" }
    if case .failed = result { return "Close" }
    return "Cancel"
  }

  private var closeActionEmphasis: MeridianNavigationActionEmphasis {
    if importedName != nil { return .signature }
    if case .failed = result { return .signature }
    return .quiet
  }

  private func importRow(_ entry: WorldImportPreview.Entry) -> some View {
    HStack(spacing: 14) {
      Image(systemName: entry.isHome ? "house.fill" : "mappin")
        .font(.system(size: entry.isHome ? 15 : 16, weight: .medium))
        .foregroundStyle(entry.isHome ? MeridianVisualStyle.solar : MeridianVisualStyle.accent)
        .frame(width: 36)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 5) {
        Text(entry.displayName.uppercased())
          .font(.system(size: 18, weight: .medium))
          .tracking(0.55)
          .foregroundStyle(MeridianVisualStyle.primary)
          .lineLimit(1)
          .minimumScaleFactor(0.78)

        if !labelSummary(entry).isEmpty {
          Text(labelSummary(entry))
            .font(.caption)
            .foregroundStyle(MeridianVisualStyle.secondary)
            .lineLimit(2)
        }

        Text(placeContext(entry))
          .font(.caption)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
          .minimumScaleFactor(0.72)
      }

      Spacer(minLength: 16)
    }
    .padding(.horizontal, 6)
    .frame(
      minHeight: dynamicTypeSize.isAccessibilitySize
        ? WorldImportStyle.accessibilityRowHeight
        : WorldImportStyle.rowHeight
    )
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(importAccessibilityLabel(entry))
  }

  private func labelSummary(_ entry: WorldImportPreview.Entry) -> String {
    WorldImportStyle.supplementaryLabel(
      displayName: entry.displayName,
      personLabel: entry.personLabel,
      placeLabel: entry.placeLabel,
      city: entry.city
    )
  }

  private func placeContext(_ entry: WorldImportPreview.Entry) -> String {
    WorldImportStyle.placeContext(
      city: entry.city,
      timeZoneIdentifier: entry.timeZoneIdentifier,
      at: applicationState.selectedDate
    )
  }

  private func importAccessibilityLabel(_ entry: WorldImportPreview.Entry) -> String {
    var parts = [entry.displayName]
    let supplementaryLabel = labelSummary(entry)
    if !supplementaryLabel.isEmpty { parts.append(supplementaryLabel) }
    parts.append(placeContext(entry))
    if entry.isHome { parts.append("home") }
    return parts.joined(separator: ", ")
  }

  private var separatorColor: Color {
    colorSchemeContrast == .increased
      ? Color.white.opacity(0.22)
      : MeridianVisualStyle.separator
  }

}
