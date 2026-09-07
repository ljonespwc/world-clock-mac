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

enum SharedWorldLinkStyle {
  static let minimumWidth: CGFloat = 620
  static let idealWidth: CGFloat = 700
  static let minimumHeight: CGFloat = 330
  static let idealHeight: CGFloat = 380
}

struct SharedWorldLinkView: View {
  @FocusState private var linkIsFocused: Bool
  @State private var linkText: String
  @State private var isOpening = false
  @State private var errorMessage: String?
  @State private var hasAutomaticallyOpened = false

  private let automaticallyOpen: Bool
  private let service: SharedWorldImportService
  let onDocument: (MeridianWorldDocument) -> Void
  let onClose: () -> Void

  init(
    initialURL: URL? = nil,
    automaticallyOpen: Bool = false,
    service: SharedWorldImportService = SharedWorldImportService(),
    onDocument: @escaping (MeridianWorldDocument) -> Void,
    onClose: @escaping () -> Void
  ) {
    _linkText = State(initialValue: initialURL?.absoluteString ?? "")
    self.automaticallyOpen = automaticallyOpen
    self.service = service
    self.onDocument = onDocument
    self.onClose = onClose
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: 8) {
        Text("OPEN A SHARED WORLD")
          .font(.system(size: 13, weight: .semibold))
          .tracking(2.1)
          .foregroundStyle(MeridianVisualStyle.accent)

        Text("Paste the link you were sent")
          .font(.system(size: 34, weight: .medium))
          .tracking(0.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Meridian will show you the people and places before anything is added to this Mac.")
          .font(.title3)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      Spacer(minLength: 24)

      TextField("Paste your Meridian share link", text: $linkText)
        .textFieldStyle(.roundedBorder)
        .font(.body.monospaced())
        .focused($linkIsFocused)
        .disabled(isOpening)
        .onSubmit(openWorld)
        .accessibilityLabel("Shared Meridian link")

      if isOpening {
        HStack(spacing: 8) {
          ProgressView()
            .controlSize(.small)
          Text("Opening this World…")
        }
        .font(.callout.weight(.medium))
        .foregroundStyle(MeridianVisualStyle.secondary)
        .padding(.top, 12)
      } else if let errorMessage {
        Text(errorMessage)
          .font(.callout.weight(.medium))
          .foregroundStyle(MeridianVisualStyle.solar)
          .padding(.top, 12)
          .accessibilityLabel("Could not open shared World. \(errorMessage)")
      }

      Spacer(minLength: 24)

      HStack(spacing: 10) {
        Button("Cancel") { onClose() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
          .keyboardShortcut(.cancelAction)

        Spacer()

        Button("Open World", action: openWorld)
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
          .disabled(isOpening || linkText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      }
    }
    .padding(34)
    .frame(
      minWidth: SharedWorldLinkStyle.minimumWidth,
      idealWidth: SharedWorldLinkStyle.idealWidth,
      minHeight: SharedWorldLinkStyle.minimumHeight,
      idealHeight: SharedWorldLinkStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .task {
      if automaticallyOpen, !hasAutomaticallyOpened {
        hasAutomaticallyOpened = true
        openWorld()
      } else {
        await Task.yield()
        linkIsFocused = true
      }
    }
  }

  private func openWorld() {
    guard !isOpening else { return }
    errorMessage = nil
    isOpening = true
    let text = linkText
    Task {
      do {
        let document = try await service.load(text: text)
        guard !Task.isCancelled else { return }
        await MainActor.run {
          isOpening = false
          onDocument(document)
        }
      } catch is CancellationError {
        await MainActor.run { isOpening = false }
      } catch {
        await MainActor.run {
          isOpening = false
          errorMessage = error.localizedDescription
          linkIsFocused = true
        }
      }
    }
  }
}

struct WorldImportView: View {
  private enum Step: Equatable {
    case preview
    case identifyRecipient
  }

  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var importedName: String?
  @State private var step: Step = .preview
  @State private var selectedRecipientID: UUID?
  @State private var isChoosingUnlistedHome = false
  @State private var importError: String?

  let document: MeridianWorldDocument
  let onClose: () -> Void

  init(document: MeridianWorldDocument, onClose: @escaping () -> Void) {
    self.document = document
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
    .sheet(isPresented: $isChoosingUnlistedHome) {
      PlaceSearchView(
        title: "Find Your Place",
        detail: "Choose your place to make it Home in this independent copy.",
        actionTitle: "This Is My Place",
        actionSystemImage: "location.fill",
        selectionAction: importWithAdditionalHome
      )
      .environmentObject(applicationState)
    }
  }

  private var header: some View {
    HStack(alignment: .center, spacing: 18) {
      VStack(alignment: .leading, spacing: 5) {
        Text(headerTitle)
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
    if step == .identifyRecipient {
      return "Choose your place so Meridian can make the World relative to you."
    }
    return "Review the people and places before adding an independent copy to this Mac."
  }

  private var headerTitle: String {
    if importedName != nil { return "World Imported" }
    if step == .identifyRecipient { return "Which one is you?" }
    return "Import World"
  }

  @ViewBuilder
  private var content: some View {
    if step == .identifyRecipient, importedName == nil {
      identityContent(preview)
    } else {
      previewContent(preview)
    }
  }

  private var preview: WorldImportPreview {
    WorldImportPreview(world: document.world)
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
      if importedName != nil || step == .preview {
        Spacer()

        Button(closeActionTitle) { onClose() }
          .buttonStyle(MeridianNavigationActionButtonStyle(
            emphasis: closeActionEmphasis
          ))
          .keyboardShortcut(.cancelAction)

        if importedName == nil {
          Button("Continue") {
            step = .identifyRecipient
          }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
        }
      } else {
        Button("Back") {
          importError = nil
          step = .preview
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        .keyboardShortcut(.cancelAction)

        Spacer()

        Button("Import World") { importSelectedRecipient() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
          .disabled(selectedRecipientID == nil)
      }
    }
    .padding(.horizontal, 24)
    .padding(.top, 12)
    .padding(.bottom, 20)
  }

  private func identityContent(_ preview: WorldImportPreview) -> some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        Text("YOUR HOME IN \(preview.worldName.uppercased())")
          .font(.caption.weight(.semibold))
          .tracking(1.2)
          .foregroundStyle(MeridianVisualStyle.accent)

        VStack(spacing: 0) {
          ForEach(Array(preview.entries.enumerated()), id: \.element.id) { index, entry in
            recipientRow(entry)
            if index < preview.entries.count - 1 {
              Rectangle()
                .fill(separatorColor)
                .frame(height: 1)
                .padding(.leading, 50)
            }
          }
        }

        Button {
          isChoosingUnlistedHome = true
        } label: {
          Label("I’m Not Listed", systemImage: "plus.circle")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        .disabled(preview.entries.count >= WorldDocumentLimits.maximumEntryCount)

        Text("Your choice becomes Home, moves to the top, anchors the globe, and makes every time difference relative to you.")
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .fixedSize(horizontal: false, vertical: true)

        if let importError {
          Text(importError)
            .font(.callout.weight(.medium))
            .foregroundStyle(MeridianVisualStyle.solar)
        }
      }
      .padding(.horizontal, 28)
      .padding(.bottom, 22)
    }
  }

  private func recipientRow(_ entry: WorldImportPreview.Entry) -> some View {
    Button {
      selectedRecipientID = entry.id
      importError = nil
    } label: {
      HStack(spacing: 14) {
        Image(systemName: selectedRecipientID == entry.id ? "checkmark.circle.fill" : "circle")
          .font(.system(size: 19, weight: .medium))
          .foregroundStyle(MeridianVisualStyle.accent)
          .frame(width: 36)

        VStack(alignment: .leading, spacing: 5) {
          Text(entry.displayName.uppercased())
            .font(.system(size: 18, weight: .medium))
            .tracking(0.55)
            .foregroundStyle(MeridianVisualStyle.primary)
            .lineLimit(1)

          Text(placeContext(entry))
            .font(.caption)
            .foregroundStyle(MeridianVisualStyle.secondary)
        }

        Spacer(minLength: 16)
      }
      .padding(.horizontal, 6)
      .frame(
        minHeight: dynamicTypeSize.isAccessibilitySize
          ? WorldImportStyle.accessibilityRowHeight
          : WorldImportStyle.rowHeight
      )
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .background(selectedRecipientID == entry.id ? MeridianVisualStyle.selection : Color.clear)
    .accessibilityLabel("\(entry.displayName), \(placeContext(entry))")
    .accessibilityValue(selectedRecipientID == entry.id ? "Selected as you" : "Not selected")
  }

  private func importSelectedRecipient() {
    guard
      let selectedRecipientID,
      let id = applicationState.importWorld(
        document.world,
        recipient: .existingEntry(selectedRecipientID)
      )
    else {
      importError = "Meridian couldn’t create this independent copy."
      return
    }
    importedName = applicationState.worlds.first { $0.id == id }?.name
  }

  @MainActor
  private func importWithAdditionalHome(_ place: PlaceSearchResult) -> Bool {
    guard
      let id = applicationState.importWorld(document.world, recipient: .additionalPlace(place))
    else {
      importError = "This World already has the maximum number of places."
      return false
    }
    importedName = applicationState.worlds.first { $0.id == id }?.name
    return true
  }

  private var closeActionTitle: String {
    if importedName != nil { return "Done" }
    return "Cancel"
  }

  private var closeActionEmphasis: MeridianNavigationActionEmphasis {
    if importedName != nil { return .signature }
    return .quiet
  }

  private func importRow(_ entry: WorldImportPreview.Entry) -> some View {
    HStack(spacing: 14) {
      Image(systemName: "mappin")
        .font(.system(size: 16, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.accent)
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
    return parts.joined(separator: ", ")
  }

  private var separatorColor: Color {
    colorSchemeContrast == .increased
      ? Color.white.opacity(0.22)
      : MeridianVisualStyle.separator
  }

}
