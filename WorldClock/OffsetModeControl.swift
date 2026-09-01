import AppKit
import SwiftUI

struct OffsetModePicker: View {
  @Binding var selection: OffsetMode
  let expanded: Bool

  var body: some View {
    NativeOffsetModeControl(selection: $selection)
      .frame(width: expanded ? 196 : 176)
  }
}

struct NativeOffsetModeControl: NSViewRepresentable {
  @Binding var selection: OffsetMode

  func makeCoordinator() -> Coordinator {
    Coordinator(selection: $selection)
  }

  func makeNSView(context: Context) -> NSSegmentedControl {
    let control = NSSegmentedControl(
      labels: ["From home", "From UTC"],
      trackingMode: .selectOne,
      target: context.coordinator,
      action: #selector(Coordinator.selectionChanged(_:))
    )
    control.appearance = NSAppearance(named: .aqua)
    control.segmentStyle = .rounded
    control.selectedSegmentBezelColor = NSColor(
      srgbRed: 0.92,
      green: 0.59,
      blue: 0.04,
      alpha: 1
    )
    control.focusRingType = .default
    control.setAccessibilityLabel("Time offset style")
    control.setAccessibilityHelp(
      "Choose whether each place shows its difference from home or from UTC")
    update(control)
    return control
  }

  func updateNSView(_ control: NSSegmentedControl, context: Context) {
    context.coordinator.selection = $selection
    update(control)
  }

  private func update(_ control: NSSegmentedControl) {
    control.selectedSegment = selection == .relativeToHome ? 0 : 1
    control.setAccessibilityValue(selection == .relativeToHome ? "From home" : "From UTC")
  }

  @MainActor
  final class Coordinator: NSObject {
    var selection: Binding<OffsetMode>

    init(selection: Binding<OffsetMode>) {
      self.selection = selection
    }

    @objc func selectionChanged(_ sender: NSSegmentedControl) {
      selection.wrappedValue = sender.selectedSegment == 0 ? .relativeToHome : .utc
    }
  }
}
