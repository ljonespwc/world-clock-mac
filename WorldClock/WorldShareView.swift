import AppKit
import SwiftUI

enum WorldShareStyle {
  static let minimumWidth: CGFloat = 760
  static let idealWidth: CGFloat = 860
  static let minimumHeight: CGFloat = 620
  static let idealHeight: CGFloat = 720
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
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var artifacts: WorldShareArtifacts?
  @State private var cardImage: NSImage?
  @State private var errorMessage: String?
  @State private var sharingPicker: NSSharingServicePicker?
  @State private var sharingPickerDelegate: WorldSharePickerDelegate?
  @FocusState private var closeButtonFocused: Bool

  private var world: World { applicationState.activeWorld }
  private var cardContent: WorldCardContent {
    WorldCardContent(world: world, selectedDate: applicationState.selectedDate)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header
      preview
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
      prepareArtifacts()
    }
    .onReceive(NotificationCenter.default.publisher(for: NSMenu.didEndTrackingNotification)) { _ in
      guard sharingPicker != nil else { return }
      clearRestoredPickerFocus(in: NSApp.keyWindow)
    }
    .onDisappear {
      if let artifacts { WorldShareArtifactBuilder.remove(artifacts) }
      artifacts = nil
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

        Text("Preview what others will receive.")
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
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

  @ViewBuilder
  private var preview: some View {
    Group {
      if let cardImage {
        Image(nsImage: cardImage)
          .resizable()
          .interpolation(.high)
          .aspectRatio(
            WorldCardRenderer.pointSize.width / WorldCardRenderer.pointSize.height,
            contentMode: .fit
          )
          .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
          .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
              .stroke(MeridianVisualStyle.accent.opacity(0.20), lineWidth: 1)
          }
          .shadow(color: .black.opacity(0.32), radius: 22, y: 10)
          .accessibilityLabel(cardContent.accessibilitySummary)
      } else if let errorMessage {
        preparationFailure(errorMessage)
      } else {
        VStack(spacing: 14) {
          ProgressView()
            .controlSize(.large)
            .tint(MeridianVisualStyle.accent)
          Text("Preparing preview…")
            .font(.callout.weight(.medium))
            .foregroundStyle(MeridianVisualStyle.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(.horizontal, 28)
    .padding(.bottom, 20)
  }

  private func preparationFailure(_ message: String) -> some View {
    VStack(spacing: 14) {
      Image(systemName: "square.and.arrow.up.trianglebadge.exclamationmark")
        .font(.system(size: 38, weight: .light))
        .foregroundStyle(MeridianVisualStyle.accent)
        .accessibilityHidden(true)

      Text("This World couldn’t be prepared")
        .font(.system(size: 21, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.primary)

      Text(message)
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .multilineTextAlignment(.center)
        .frame(maxWidth: 460)

      Button("Try Again") { prepareArtifacts() }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(32)
    .accessibilityElement(children: .contain)
  }

  private var actions: some View {
    HStack {
      Spacer(minLength: 24)

      Button {
        showSharePicker()
      } label: {
        Label("Share World…", systemImage: "square.and.arrow.up")
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
      .keyboardShortcut(.defaultAction)
      .disabled(artifacts == nil)
    }
    .padding(.horizontal, 28)
    .padding(.top, 2)
    .padding(.bottom, 22)
  }

  @MainActor
  private func prepareArtifacts() {
    if let artifacts { WorldShareArtifactBuilder.remove(artifacts) }
    artifacts = nil
    cardImage = nil
    errorMessage = nil
    do {
      let prepared = try WorldShareArtifactBuilder.build(
        world: world,
        selectedDate: applicationState.selectedDate
      )
      guard let preparedImage = NSImage(contentsOf: prepared.cardURL) else {
        WorldShareArtifactBuilder.remove(prepared)
        errorMessage = WorldShareError.cardRenderingFailed.localizedDescription
        return
      }
      artifacts = prepared
      cardImage = preparedImage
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
    let pickerDelegate = WorldSharePickerDelegate {
      Task { @MainActor in
        // AppKit reports dismissal before its menu has finished restoring the
        // previous first responder. Clear that restored focus after tracking ends.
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
