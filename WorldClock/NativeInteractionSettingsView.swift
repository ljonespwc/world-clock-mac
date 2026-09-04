import AppKit
import SwiftUI

struct NativeInteractionSettingsView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var preferences: NativeInteractionPreferences
  @EnvironmentObject private var shortcutController: GlobalShortcutController

  private var remotePlaces: [WorldEntry] {
    applicationState.activeWorld.orderedEntries.filter {
      $0.id != applicationState.activeWorld.homeEntryID
    }
  }

  var body: some View {
    Form {
      Section("Global shortcut") {
        LabeledContent("Open or dismiss Meridian") {
          ShortcutRecorderView(
            shortcut: shortcutController.registeredShortcut ?? preferences.shortcut,
            onRecord: { _ = shortcutController.replace(with: $0) }
          )
          .frame(width: 190, height: 32)
        }

        HStack {
          Button("Disable") { shortcutController.disable() }
            .disabled(preferences.shortcut == nil)
          Button("Reset to Option–Space") { shortcutController.reset() }
          Spacer()
        }

        if let error = shortcutController.registrationError {
          Label(error, systemImage: "exclamationmark.triangle.fill")
            .font(.callout)
            .foregroundStyle(.red)
            .accessibilityLabel("Shortcut conflict. \(error)")
        } else if let shortcut = shortcutController.registeredShortcut {
          Text("Current shortcut: \(shortcut.displayName)")
            .font(.callout)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Current global shortcut, \(shortcut.displayName)")
        } else {
          Text("The global shortcut is disabled.")
            .font(.callout)
            .foregroundStyle(.secondary)
        }

        Text("Include at least one modifier. Control–Option combinations are reserved for VoiceOver.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Section("Menu bar") {
        Picker("Display", selection: displayModeBinding) {
          ForEach(MenuBarDisplayMode.allCases) { mode in
            Text(mode.title).tag(mode)
          }
        }
        .accessibilityHint("Chooses whether Meridian shows only its globe, local time, or one saved place time in the menu bar")

        if preferences.menuBarDisplayMode == .savedPlaceTime {
          if remotePlaces.isEmpty {
            Text("Add another saved place to show its time in the menu bar.")
              .foregroundStyle(.secondary)
          } else {
            Picker("Saved place", selection: savedPlaceBinding) {
              ForEach(remotePlaces) { entry in
                Text(entry.displayName).tag(Optional(entry.id))
              }
            }
            .accessibilityHint("Chooses the identifiable remote place shown beside Meridian’s globe")
          }
        }
      }

      Section("Time differences") {
        Picker("Compare places", selection: offsetModeBinding) {
          Text("Relative to home").tag(OffsetMode.relativeToHome)
          Text("UTC").tag(OffsetMode.utc)
        }
        .accessibilityHint("Chooses whether place differences are measured from the home city or Coordinated Universal Time")

        Text("Relative to home is the everyday default. UTC remains available for specialist workflows and applies to the active World.")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .formStyle(.grouped)
    .frame(width: 520, height: 470)
    .navigationTitle("Meridian Settings")
  }

  private var displayModeBinding: Binding<MenuBarDisplayMode> {
    Binding(
      get: { preferences.menuBarDisplayMode },
      set: { mode in
        _ = preferences.setMenuBarDisplayMode(mode)
        if mode == .savedPlaceTime, preferences.menuBarSavedPlaceID == nil {
          _ = preferences.setMenuBarSavedPlaceID(remotePlaces.first?.id)
        }
      }
    )
  }

  private var savedPlaceBinding: Binding<UUID?> {
    Binding(
      get: { preferences.menuBarSavedPlaceID ?? remotePlaces.first?.id },
      set: { _ = preferences.setMenuBarSavedPlaceID($0) }
    )
  }

  private var offsetModeBinding: Binding<OffsetMode> {
    Binding(
      get: { applicationState.activeWorld.viewPreferences.offsetMode },
      set: { _ = applicationState.setOffsetMode($0) }
    )
  }
}

private struct ShortcutRecorderView: NSViewRepresentable {
  let shortcut: GlobalShortcutValue?
  let onRecord: (GlobalShortcutValue) -> Void

  func makeNSView(context: Context) -> ShortcutRecorderButton {
    let button = ShortcutRecorderButton()
    button.onRecord = onRecord
    button.bezelStyle = .rounded
    button.setButtonType(.momentaryPushIn)
    update(button)
    return button
  }

  func updateNSView(_ button: ShortcutRecorderButton, context: Context) {
    button.onRecord = onRecord
    update(button)
  }

  private func update(_ button: ShortcutRecorderButton) {
    button.configureIdleValue(shortcut)
  }
}

private final class ShortcutRecorderButton: NSButton {
  var onRecord: ((GlobalShortcutValue) -> Void)?
  private(set) var isRecording = false
  private var idleTitle = "Record Shortcut"
  private var idleAccessibilityValue = "Disabled"

  override var acceptsFirstResponder: Bool { true }

  override init(frame frameRect: NSRect) {
    super.init(frame: frameRect)
    target = self
    action = #selector(beginRecording)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  func configureIdleValue(_ shortcut: GlobalShortcutValue?) {
    idleTitle = shortcut?.displayName ?? "Record Shortcut"
    idleAccessibilityValue = shortcut?.displayName ?? "Disabled"
    setAccessibilityLabel("Global shortcut recorder")
    setAccessibilityHelp(
      "Press to record a replacement. Escape cancels. Modifierless and Control–Option shortcuts are rejected."
    )
    guard !isRecording else { return }
    title = idleTitle
    setAccessibilityValue(idleAccessibilityValue)
  }

  @objc private func beginRecording() {
    isRecording = true
    title = "Type shortcut…"
    window?.makeFirstResponder(self)
    setAccessibilityValue("Recording. Type a shortcut or press Escape to cancel.")
  }

  override func keyDown(with event: NSEvent) {
    guard isRecording else {
      super.keyDown(with: event)
      return
    }
    if event.keyCode == 53 {
      isRecording = false
      title = idleTitle
      setAccessibilityValue(idleAccessibilityValue)
      NSAccessibility.post(element: self, notification: .valueChanged)
      return
    }
    do {
      let shortcut = try GlobalShortcutValue.recorded(from: event)
      isRecording = false
      title = shortcut.displayName
      setAccessibilityValue(shortcut.displayName)
      onRecord?(shortcut)
    } catch {
      NSSound.beep()
      title = "Try another shortcut"
      setAccessibilityValue(error.localizedDescription)
    }
  }
}
