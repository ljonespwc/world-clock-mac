import Carbon.HIToolbox
import Combine
import Foundation

protocol GlobalShortcutRegistering: AnyObject {
  var handler: (() -> Void)? { get set }
  func register(_ shortcut: GlobalShortcutValue) throws
  func unregister()
}

enum GlobalShortcutRegistrationError: Error, LocalizedError {
  case systemStatus(OSStatus)

  var errorDescription: String? {
    switch self {
    case .systemStatus(let status):
      "macOS could not register that shortcut (error \(status)). It may already be in use."
    }
  }
}

final class CarbonGlobalShortcutRegistrar: GlobalShortcutRegistering {
  var handler: (() -> Void)?

  private var hotKey: EventHotKeyRef?
  private var eventHandler: EventHandlerRef?
  private let hotKeyID = EventHotKeyID(signature: 0x4D455244, id: 1)

  init() {
    var specification = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard),
      eventKind: UInt32(kEventHotKeyPressed)
    )
    InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, userData in
        guard let userData else { return OSStatus(eventNotHandledErr) }
        let registrar = Unmanaged<CarbonGlobalShortcutRegistrar>
          .fromOpaque(userData)
          .takeUnretainedValue()
        registrar.handler?()
        return noErr
      },
      1,
      &specification,
      Unmanaged.passUnretained(self).toOpaque(),
      &eventHandler
    )
  }

  deinit {
    unregister()
    if let eventHandler {
      RemoveEventHandler(eventHandler)
    }
  }

  func register(_ shortcut: GlobalShortcutValue) throws {
    unregister()
    let status = RegisterEventHotKey(
      shortcut.keyCode,
      carbonModifiers(shortcut.modifiers),
      hotKeyID,
      GetApplicationEventTarget(),
      0,
      &hotKey
    )
    guard status == noErr else {
      hotKey = nil
      throw GlobalShortcutRegistrationError.systemStatus(status)
    }
  }

  func unregister() {
    if let hotKey {
      UnregisterEventHotKey(hotKey)
      self.hotKey = nil
    }
  }

  private func carbonModifiers(_ modifiers: ShortcutModifiers) -> UInt32 {
    var result: UInt32 = 0
    if modifiers.contains(.command) { result |= UInt32(cmdKey) }
    if modifiers.contains(.option) { result |= UInt32(optionKey) }
    if modifiers.contains(.control) { result |= UInt32(controlKey) }
    if modifiers.contains(.shift) { result |= UInt32(shiftKey) }
    return result
  }
}

@MainActor
final class GlobalShortcutController: ObservableObject {
  @Published private(set) var registeredShortcut: GlobalShortcutValue?
  @Published private(set) var registrationError: String?

  private let registrar: any GlobalShortcutRegistering
  private let preferences: NativeInteractionPreferences
  private let invocation: () -> Void

  init(
    registrar: any GlobalShortcutRegistering = CarbonGlobalShortcutRegistrar(),
    preferences: NativeInteractionPreferences,
    invocation: @escaping () -> Void
  ) {
    self.registrar = registrar
    self.preferences = preferences
    self.invocation = invocation
    registrar.handler = { [weak self] in
      Task { @MainActor in self?.invocation() }
    }
    installInitialShortcut()
  }

  @discardableResult
  func replace(with newValue: GlobalShortcutValue?) -> Bool {
    do {
      try newValue?.validate()
    } catch {
      registrationError = error.localizedDescription
      return false
    }

    if newValue == registeredShortcut {
      registrationError = nil
      return true
    }

    let previous = registeredShortcut
    registrar.unregister()

    do {
      if let newValue {
        try registrar.register(newValue)
      }
      guard preferences.commitShortcut(newValue) else {
        throw CocoaError(.fileWriteUnknown)
      }
      registeredShortcut = newValue
      registrationError = nil
      return true
    } catch {
      registrar.unregister()
      if let previous {
        try? registrar.register(previous)
      }
      registrationError = error.localizedDescription
      return false
    }
  }

  func disable() {
    _ = replace(with: nil)
  }

  func reset() {
    _ = replace(with: .defaultValue)
  }

  private func installInitialShortcut() {
    guard let shortcut = preferences.shortcut else { return }
    do {
      try shortcut.validate()
      try registrar.register(shortcut)
      registeredShortcut = shortcut
    } catch {
      registrationError = error.localizedDescription
    }
  }
}
