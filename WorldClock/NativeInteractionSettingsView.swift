import AppKit
import SwiftUI

enum NativeSettingsSection: String, CaseIterable, Identifiable {
  case settings
  case about

  var id: String { rawValue }

  var title: String {
    switch self {
    case .settings: "Settings"
    case .about: "About"
    }
  }

  var symbolName: String {
    switch self {
    case .settings: "slider.horizontal.3"
    case .about: "info.circle"
    }
  }
}

enum SettingsAboutStyle {
  static let minimumWidth: CGFloat = 620
  static let idealWidth: CGFloat = 680
  static let minimumHeight: CGFloat = 540
  static let idealHeight: CGFloat = 640
  static let appleWeatherLegalURL = URL(
    string: "https://weather.apple.com/legal-attribution.html"
  )!

  static func versionDescription(bundle: Bundle = .main) -> String {
    let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
    let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
    switch (version, build) {
    case let (.some(version), .some(build)):
      return "Version \(version) (\(build))"
    case let (.some(version), .none):
      return "Version \(version)"
    case let (.none, .some(build)):
      return "Build \(build)"
    case (.none, .none):
      return "Version unavailable"
    }
  }
}

struct NativeInteractionSettingsView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var preferences: NativeInteractionPreferences
  @EnvironmentObject private var shortcutController: GlobalShortcutController
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @State private var selectedSection: NativeSettingsSection

  init(initialSection: NativeSettingsSection = .settings) {
    _selectedSection = State(initialValue: initialSection)
  }

  private var remotePlaces: [WorldEntry] {
    applicationState.activeWorld.orderedEntries.filter {
      $0.id != applicationState.activeWorld.homeEntryID
    }
  }

  var body: some View {
    ZStack {
      MeridianVisualStyle.surface.ignoresSafeArea()

      VStack(spacing: 0) {
        header

        ScrollView {
          Group {
            switch selectedSection {
            case .settings:
              settingsContent
            case .about:
              aboutContent
            }
          }
          .padding(.horizontal, 34)
          .padding(.top, 18)
          .padding(.bottom, 32)
        }
      }
    }
    .frame(
      minWidth: SettingsAboutStyle.minimumWidth,
      idealWidth: SettingsAboutStyle.idealWidth,
      minHeight: SettingsAboutStyle.minimumHeight,
      idealHeight: SettingsAboutStyle.idealHeight
    )
    .preferredColorScheme(.dark)
    .task { weatherCoordinator.prepareAttribution() }
  }

  private var header: some View {
    HStack(spacing: 20) {
      VStack(alignment: .leading, spacing: 3) {
        Text(ProductIdentity.appName.uppercased())
          .font(.system(size: 23, weight: .semibold))
          .tracking(1.4)
          .foregroundStyle(MeridianVisualStyle.primary)
        Text(selectedSection.title)
          .font(.callout)
          .foregroundStyle(MeridianVisualStyle.secondary)
      }

      Spacer()
      sectionPicker
    }
    .padding(.horizontal, 34)
    .padding(.top, 24)
    .padding(.bottom, 14)
  }

  private var sectionPicker: some View {
    HStack(spacing: 2) {
      ForEach(NativeSettingsSection.allCases) { section in
        let isSelected = selectedSection == section
        Button {
          selectedSection = section
        } label: {
          Label(section.title.uppercased(), systemImage: section.symbolName)
            .font(.caption.weight(.medium))
            .tracking(0.55)
            .foregroundStyle(
              isSelected ? MeridianVisualStyle.primary : MeridianVisualStyle.secondary
            )
            .padding(.horizontal, 12)
            .frame(minHeight: MeridianNavigationStyle.height)
            .background {
              RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
                .fill(isSelected ? Color.white.opacity(0.105) : .clear)
            }
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .accessibilityAddTraits(isSelected ? .isSelected : [])
      }
    }
    .padding(2)
    .background {
      RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius + 2, style: .continuous)
        .fill(MeridianNavigationStyle.restingFill)
    }
  }

  private var settingsContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      settingsGroup(title: "Menu Bar", symbol: "menubar.rectangle") {
        settingRow("Display") {
          Picker("Display", selection: displayModeBinding) {
            ForEach(MenuBarDisplayMode.allCases) { mode in
              Text(mode.title).tag(mode)
            }
          }
          .labelsHidden()
          .focusEffectDisabled()
          .frame(width: 190)
        }

        if preferences.menuBarDisplayMode == .savedPlaceTime {
          rowDivider
          if remotePlaces.isEmpty {
            Text("Add another place before choosing a saved-place time.")
              .font(.callout)
              .foregroundStyle(MeridianVisualStyle.secondary)
              .padding(.horizontal, 18)
              .padding(.vertical, 14)
          } else {
            settingRow("Place") {
              Picker("Place", selection: savedPlaceBinding) {
                ForEach(remotePlaces) { entry in
                  Text(entry.displayName).tag(Optional(entry.id))
                }
              }
              .labelsHidden()
              .focusEffectDisabled()
              .frame(width: 190)
            }
          }
        }
      }

      settingsGroup(title: "Time & Weather", symbol: "clock") {
        settingRow("Clock") {
          Picker("Clock", selection: clockFormatBinding) {
            Text("System setting").tag(ClockFormat.system)
            Text("12-hour").tag(ClockFormat.twelveHour)
            Text("24-hour").tag(ClockFormat.twentyFourHour)
          }
          .labelsHidden()
          .focusEffectDisabled()
          .frame(width: 190)
        }

        rowDivider
        settingRow("Temperature") {
          Picker("Temperature", selection: measurementUnitsBinding) {
            Text("System setting").tag(MeasurementUnits.system)
            Text("Celsius").tag(MeasurementUnits.metric)
            Text("Fahrenheit").tag(MeasurementUnits.imperial)
          }
          .labelsHidden()
          .focusEffectDisabled()
          .frame(width: 190)
        }

        rowDivider
        settingRow("Time differences") {
          Picker("Time differences", selection: offsetModeBinding) {
            Text("Relative to home").tag(OffsetMode.relativeToHome)
            Text("UTC").tag(OffsetMode.utc)
          }
          .labelsHidden()
          .focusEffectDisabled()
          .frame(width: 190)
        }

      }

      settingsGroup(title: "Keyboard", symbol: "keyboard") {
        settingRow("Open or dismiss Mondo") {
          ShortcutRecorderView(
            shortcut: shortcutController.registeredShortcut ?? preferences.shortcut,
            onRecord: { _ = shortcutController.replace(with: $0) }
          )
          .frame(width: 190, height: 32)
        }
      }

      HStack {
        Spacer()
        Button {
          NSApplication.shared.terminate(nil)
        } label: {
          Label("Quit Mondo", systemImage: "power")
        }
        .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
        .accessibilityHint("Closes Mondo and removes it from the menu bar")
      }
      .padding(.top, 4)
    }
  }

  private var aboutContent: some View {
    VStack(alignment: .leading, spacing: 28) {
      HStack(alignment: .center, spacing: 20) {
        Image(systemName: "globe.americas.fill")
          .font(.system(size: 52, weight: .light))
          .foregroundStyle(MeridianVisualStyle.accent)
          .frame(width: 72, height: 72)
          .background {
            Circle().fill(MeridianVisualStyle.accent.opacity(0.08))
          }
          .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 6) {
          Text(ProductIdentity.appName)
            .font(.system(size: 31, weight: .semibold))
            .foregroundStyle(MeridianVisualStyle.primary)
          Text(SettingsAboutStyle.versionDescription())
            .font(.callout)
            .foregroundStyle(MeridianVisualStyle.secondary)
        }
      }

      Text("See the world’s time, light, and weather as one living moment.")
        .font(.system(size: 20, weight: .regular))
        .foregroundStyle(MeridianVisualStyle.primary)
        .fixedSize(horizontal: false, vertical: true)

      settingsGroup(title: "Weather", symbol: "cloud.sun.fill") {
        HStack(spacing: 16) {
          VStack(alignment: .leading, spacing: 4) {
            Text("Weather data")
              .font(.body.weight(.medium))
              .foregroundStyle(MeridianVisualStyle.primary)
            Text("Current conditions and forecasts are provided by Apple Weather.")
              .font(.callout)
              .foregroundStyle(MeridianVisualStyle.secondary)
          }

          Spacer(minLength: 16)
          weatherAttribution
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 17)
      }
    }
  }

  @ViewBuilder
  private var weatherAttribution: some View {
    if let attribution = weatherCoordinator.attribution {
      WeatherAttributionLink(attribution: attribution)
        .focusEffectDisabled()
    } else {
      Link(destination: SettingsAboutStyle.appleWeatherLegalURL) {
        HStack(spacing: 6) {
          Text("Apple Weather")
            .font(.callout.weight(.medium))
          Image(systemName: "arrow.up.right")
            .font(.caption2)
        }
      }
      .buttonStyle(.plain)
      .focusEffectDisabled()
      .foregroundStyle(MeridianVisualStyle.accent)
      .accessibilityLabel("Apple Weather legal attribution")
    }
  }

  private func settingsGroup<Content: View>(
    title: String,
    symbol: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 9) {
      Label(title.uppercased(), systemImage: symbol)
        .font(.caption.weight(.semibold))
        .tracking(0.8)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .padding(.leading, 2)

      VStack(spacing: 0) {
        content()
      }
      .background {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
          .fill(Color.white.opacity(0.035))
      }
    }
  }

  private func settingRow<Content: View>(
    _ title: String,
    @ViewBuilder control: () -> Content
  ) -> some View {
    HStack(spacing: 20) {
      Text(title)
        .font(.body)
        .foregroundStyle(MeridianVisualStyle.primary)
      Spacer(minLength: 20)
      control()
    }
    .padding(.horizontal, 18)
    .frame(minHeight: 52)
  }

  private var rowDivider: some View {
    Rectangle()
      .fill(MeridianVisualStyle.separator)
      .frame(height: 1)
      .padding(.leading, 18)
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

  private var clockFormatBinding: Binding<ClockFormat> {
    Binding(
      get: { applicationState.activeWorld.viewPreferences.clockFormat },
      set: { _ = applicationState.setClockFormat($0) }
    )
  }

  private var measurementUnitsBinding: Binding<MeasurementUnits> {
    Binding(
      get: { applicationState.activeWorld.viewPreferences.units },
      set: { _ = applicationState.setMeasurementUnits($0) }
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
    focusRingType = .none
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
