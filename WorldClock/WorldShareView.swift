import AppKit
import SwiftUI

enum WorldShareStyle {
  static let minimumWidth: CGFloat = 680
  static let idealWidth: CGFloat = 760
  static let minimumHeight: CGFloat = 560
  static let idealHeight: CGFloat = 620
  static let maximumPreviewEntries = 6
}

@MainActor
final class WorldSharePickerDelegate: NSObject, @preconcurrency NSSharingServicePickerDelegate {
  private let onDismiss: () -> Void

  init(onDismiss: @escaping () -> Void) {
    self.onDismiss = onDismiss
  }

  func sharingServicePicker(
    _ sharingServicePicker: NSSharingServicePicker,
    didChoose sharingService: NSSharingService?
  ) {
    notifyDismissal()
  }

  func notifyDismissal() {
    onDismiss()
  }
}

struct WorldShareView: View {
  private enum Phase {
    case ready
    case creating
    case created(WorldShareLink)
    case failed(String)
  }

  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var phase = Phase.ready
  @State private var creationTask: Task<Void, Never>?
  @State private var copyFeedbackTask: Task<Void, Never>?
  @State private var linkWasCopied = false
  @State private var sharingPicker: NSSharingServicePicker?
  @State private var sharingPickerDelegate: WorldSharePickerDelegate?
  @FocusState private var closeButtonFocused: Bool

  private let linkService = WorldShareLinkService()
  private var world: World { applicationState.activeWorld }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header
      content
      actions
    }
    .frame(
      minWidth: WorldShareStyle.minimumWidth,
      idealWidth: WorldShareStyle.idealWidth,
      minHeight: WorldShareStyle.minimumHeight,
      idealHeight: WorldShareStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .task(id: world.id) {
      await Task.yield()
      closeButtonFocused = false
      phase = .ready
    }
    .onReceive(NotificationCenter.default.publisher(for: NSMenu.didEndTrackingNotification)) { _ in
      guard sharingPicker != nil else { return }
      clearRestoredPickerFocus(in: NSApp.keyWindow)
    }
    .onDisappear {
      creationTask?.cancel()
      creationTask = nil
      copyFeedbackTask?.cancel()
      copyFeedbackTask = nil
      sharingPicker = nil
      sharingPickerDelegate = nil
    }
  }

  private var header: some View {
    HStack(alignment: .center, spacing: 20) {
      VStack(alignment: .leading, spacing: 5) {
        Text("Share World")
          .font(.system(size: 30, weight: .medium))
          .tracking(1.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Create a shareable link to this snapshot.")
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
      }

      Spacer(minLength: 24)

      Button {
        dismiss()
      } label: {
        Label("Close", systemImage: "xmark")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
      .keyboardShortcut(.cancelAction)
      .focused($closeButtonFocused)
    }
    .padding(.horizontal, 28)
    .padding(.top, 26)
    .padding(.bottom, 20)
  }

  @ViewBuilder
  private var content: some View {
    switch phase {
    case .ready, .creating:
      privacyPreview
    case .created(let link):
      linkPreview(link)
    case .failed(let message):
      failure(message)
    }
  }

  private var privacyPreview: some View {
    VStack(alignment: .leading, spacing: 22) {
      VStack(alignment: .leading, spacing: 6) {
        Text(world.name.uppercased())
          .font(.system(size: 23, weight: .semibold))
          .tracking(0.8)
          .foregroundStyle(MeridianVisualStyle.primary)
        Text(
          "\(world.entries.count) \(world.entries.count == 1 ? "place" : "places") in a read-only snapshot"
        )
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
      }

      VStack(spacing: 0) {
        let entries = Array(world.orderedEntries.prefix(WorldShareStyle.maximumPreviewEntries))
        ForEach(entries) { entry in
          shareEntry(entry)
          if entry.id != entries.last?.id {
            Divider().overlay(MeridianVisualStyle.separator)
          }
        }
        if world.entries.count > WorldShareStyle.maximumPreviewEntries {
          Divider().overlay(MeridianVisualStyle.separator)
          Text("+\(world.entries.count - WorldShareStyle.maximumPreviewEntries) more")
            .font(.callout.weight(.medium))
            .foregroundStyle(MeridianVisualStyle.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 11)
        }
      }

      VStack(alignment: .leading, spacing: 10) {
        disclosure("Anyone with the link can view this World and open an independent copy in Mondo.")
        disclosure(
          "The World name, labels, cities, timezones, coordinates, and display preferences are included."
        )
        disclosure(
          "Weather is requested only for these shared places when the page opens. Links expire after 30 days."
        )
      }
    }
    .padding(.horizontal, 28)
    .padding(.vertical, 22)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .background {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .fill(Color.white.opacity(0.025))
        .overlay {
          RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(MeridianVisualStyle.separator, lineWidth: 1)
        }
        .padding(.horizontal, 20)
    }
    .accessibilityElement(children: .contain)
  }

  private func shareEntry(_ entry: WorldEntry) -> some View {
    HStack(spacing: 12) {
      Image(systemName: entry.id == world.homeEntryID ? "location.fill" : "circle.fill")
        .font(.system(size: entry.id == world.homeEntryID ? 12 : 6, weight: .semibold))
        .foregroundStyle(
          entry.id == world.homeEntryID ? MeridianVisualStyle.solar : MeridianVisualStyle.accent
        )
        .frame(width: 18)
        .accessibilityHidden(true)

      Text(entry.displayName)
        .font(.body.weight(.medium))
        .foregroundStyle(MeridianVisualStyle.primary)

      if entry.displayName != entry.city {
        Text(entry.city)
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
      }

      Spacer(minLength: 20)

      if entry.id == world.homeEntryID {
        Text("HOME")
          .font(.caption2.weight(.semibold))
          .tracking(0.8)
          .foregroundStyle(MeridianVisualStyle.solar)
      }
    }
    .padding(.vertical, 10)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      entry.displayName == entry.city
        ? "\(entry.city)\(entry.id == world.homeEntryID ? ", home" : "")"
        : "\(entry.displayName), \(entry.city)\(entry.id == world.homeEntryID ? ", home" : "")"
    )
  }

  private func disclosure(_ text: String) -> some View {
    Label {
      Text(text)
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: "checkmark.circle.fill")
        .foregroundStyle(MeridianVisualStyle.accent)
    }
  }

  private func linkPreview(_ link: WorldShareLink) -> some View {
    VStack(alignment: .leading, spacing: 22) {
      Image(systemName: "link.circle.fill")
        .font(.system(size: 46, weight: .light))
        .foregroundStyle(MeridianVisualStyle.accent)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 7) {
        Text("Your link is ready")
          .font(.system(size: 25, weight: .medium))
          .foregroundStyle(MeridianVisualStyle.primary)
        Text("It opens a live, read-only view of this snapshot and expires in 30 days.")
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
      }

      HStack(spacing: 8) {
        Text(link.url.absoluteString)
          .font(.system(.body, design: .monospaced))
          .foregroundStyle(MeridianVisualStyle.primary)
          .lineLimit(1)
          .truncationMode(.middle)
          .textSelection(.enabled)
          .frame(maxWidth: .infinity, alignment: .leading)
          .accessibilityLabel("Shared World link")
          .accessibilityValue(link.url.absoluteString)

        Button {
          copy(link.url)
        } label: {
          Image(systemName: linkWasCopied ? "checkmark" : "doc.on.doc")
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(MeridianVisualStyle.accent)
            .frame(width: 28, height: 28)
            .background {
              RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(MeridianVisualStyle.accent.opacity(0.13))
            }
            .overlay {
              RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(MeridianVisualStyle.accent.opacity(0.28), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(linkWasCopied ? "Shared World link copied" : "Copy shared World link")
        .help(linkWasCopied ? "Copied" : "Copy link")
      }
      .padding(.leading, 14)
      .padding(.trailing, 6)
      .padding(.vertical, 6)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background {
        RoundedRectangle(cornerRadius: 9, style: .continuous)
          .fill(Color.white.opacity(0.045))
          .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
              .stroke(MeridianVisualStyle.separator, lineWidth: 1)
          }
      }

      Text("Later changes to \(world.name) won’t alter this shared snapshot.")
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
    }
    .padding(.horizontal, 48)
    .padding(.vertical, 36)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private func failure(_ message: String) -> some View {
    VStack(spacing: 14) {
      Image(systemName: "link.badge.plus")
        .font(.system(size: 40, weight: .light))
        .foregroundStyle(MeridianVisualStyle.accent)
        .accessibilityHidden(true)
      Text("The link couldn’t be created")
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
    .accessibilityElement(children: .contain)
  }

  @ViewBuilder
  private var actions: some View {
    HStack(spacing: 10) {
      switch phase {
      case .ready:
        Spacer(minLength: 24)
        Button {
          createLink()
        } label: {
          Label("Create Link", systemImage: "link.badge.plus")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
        .keyboardShortcut(.defaultAction)

      case .creating:
        Spacer(minLength: 24)
        ProgressView()
          .controlSize(.small)
          .tint(MeridianVisualStyle.accent)
        Text("Creating link…")
          .font(.callout.weight(.medium))
          .foregroundStyle(MeridianVisualStyle.secondary)

      case .created(let link):
        Spacer(minLength: 18)
        Button {
          NSWorkspace.shared.open(link.url)
        } label: {
          Label("Preview in Browser", systemImage: "safari")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        Button {
          copy(link.url)
        } label: {
          Label("Copy Link", systemImage: "doc.on.doc")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        Button {
          showSharePicker(for: link.url)
        } label: {
          Label("Share Link…", systemImage: "square.and.arrow.up")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
        .keyboardShortcut(.defaultAction)

      case .failed:
        Spacer(minLength: 24)
        Button("Try Again") { createLink() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(.horizontal, 28)
    .padding(.top, 18)
    .padding(.bottom, 22)
  }

  private func createLink() {
    creationTask?.cancel()
    phase = .creating
    let snapshot = world
    creationTask = Task { @MainActor in
      do {
        let link = try await linkService.createLink(for: snapshot)
        guard !Task.isCancelled else { return }
        phase = .created(link)
      } catch let error as WorldShareLinkError where error == .cancelled {
        guard !Task.isCancelled else { return }
        phase = .ready
      } catch {
        guard !Task.isCancelled else { return }
        phase = .failed(error.localizedDescription)
      }
    }
  }

  @MainActor
  private func copy(_ url: URL) {
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    pasteboard.setString(url.absoluteString, forType: .string)
    copyFeedbackTask?.cancel()
    linkWasCopied = true
    copyFeedbackTask = Task { @MainActor in
      try? await Task.sleep(for: .seconds(1.5))
      guard !Task.isCancelled else { return }
      linkWasCopied = false
    }
  }

  @MainActor
  private func showSharePicker(for url: URL) {
    guard let anchor = NSApp.keyWindow?.contentView else { return }
    let picker = NSSharingServicePicker(items: [url])
    let pickerDelegate = WorldSharePickerDelegate {
      Task { @MainActor in
        try? await Task.sleep(for: .milliseconds(120))
        clearRestoredPickerFocus(in: anchor.window)
      }
    }
    picker.delegate = pickerDelegate
    sharingPicker = picker
    sharingPickerDelegate = pickerDelegate
    picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
  }

  @MainActor
  private func clearRestoredPickerFocus(in window: NSWindow?) {
    closeButtonFocused = false
    window?.makeFirstResponder(nil)
    sharingPicker = nil
    sharingPickerDelegate = nil
  }
}
