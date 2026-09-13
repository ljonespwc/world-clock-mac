import SwiftUI

enum MeridianNavigationStyle {
  static let height: CGFloat = 34
  static let worldMenuHeight: CGFloat = 42
  static let compactWorldLabelWidth: CGFloat = 205
  static let expandedWorldLabelWidth: CGFloat = 265
  static let cornerRadius: CGFloat = 8
  static let hairline = Color.white.opacity(0.12)
  static let restingFill = Color.white.opacity(0.025)
  static let hoverFill = Color.white.opacity(0.075)
  static let pressedFill = Color.white.opacity(0.12)
}

struct MeridianWorldMenuLabel: View {
  let worldName: String
  let compact: Bool
  let accentColor: Color
  let separatorColor: Color
  let nameColor: Color

  init(
    worldName: String,
    compact: Bool,
    accentColor: Color = MeridianVisualStyle.accent,
    separatorColor: Color = MeridianVisualStyle.tertiary,
    nameColor: Color = MeridianVisualStyle.primary
  ) {
    self.worldName = worldName
    self.compact = compact
    self.accentColor = accentColor
    self.separatorColor = separatorColor
    self.nameColor = nameColor
  }

  var body: some View {
    (
      Text("WORLD")
        .font(.system(size: compact ? 9 : 10, weight: .semibold))
        .tracking(1.1)
        .foregroundColor(accentColor)
        + Text(" · ")
        .font(.system(size: compact ? 11 : 12, weight: .medium))
        .foregroundColor(separatorColor)
        + Text(worldName.uppercased())
        .font(.system(size: compact ? 15 : 17, weight: .semibold))
        .tracking(0.35)
        .foregroundColor(nameColor)
    )
    .lineLimit(1)
    .minimumScaleFactor(0.78)
    // Borderless macOS menus flatten compound labels. One composed Text keeps
    // the complete identity visible while this width bounds long World names.
    .frame(
      width: compact
        ? MeridianNavigationStyle.compactWorldLabelWidth
        : MeridianNavigationStyle.expandedWorldLabelWidth,
      alignment: .leading
    )
  }
}

struct MeridianWorldMenuChrome: ViewModifier {
  let compact: Bool
  let fill: Color
  let stroke: Color

  func body(content: Content) -> some View {
    content
      .padding(.horizontal, compact ? 10 : 12)
      .frame(minHeight: compact ? 40 : MeridianNavigationStyle.worldMenuHeight)
      .background {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius + 1, style: .continuous)
          .fill(fill)
      }
      .overlay {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius + 1, style: .continuous)
          .stroke(stroke, lineWidth: 1)
      }
  }
}

extension View {
  func meridianWorldMenuChrome(compact: Bool) -> some View {
    modifier(
      MeridianWorldMenuChrome(
        compact: compact,
        fill: Color.white.opacity(0.045),
        stroke: MeridianVisualStyle.accent.opacity(0.20)
      )
    )
  }

  func meridianWorldMenuChrome(
    compact: Bool,
    fill: Color,
    stroke: Color
  ) -> some View {
    modifier(MeridianWorldMenuChrome(compact: compact, fill: fill, stroke: stroke))
  }
}

enum MeridianNavigationActionEmphasis {
  case quiet
  case signature
}

struct MeridianNavigationActionButtonStyle: ButtonStyle {
  let emphasis: MeridianNavigationActionEmphasis

  func makeBody(configuration: Configuration) -> StyledBody {
    StyledBody(configuration: configuration, emphasis: emphasis)
  }

  struct StyledBody: View {
    let configuration: ButtonStyleConfiguration
    let emphasis: MeridianNavigationActionEmphasis
    @State private var isHovered = false

    var body: some View {
      configuration.label
        .font(.callout.weight(.medium))
        .foregroundStyle(MeridianVisualStyle.primary)
        .padding(.horizontal, emphasis == .signature ? 12 : 8)
        .padding(.vertical, 6)
        .frame(minHeight: MeridianNavigationStyle.height)
        .background {
          RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
            .fill(fill)
        }
        .overlay {
          if emphasis == .signature {
            RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
              .stroke(MeridianVisualStyle.accent.opacity(0.38), lineWidth: 1)
          }
        }
        .contentShape(
          RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
        )
        .scaleEffect(configuration.isPressed ? 0.985 : 1)
        .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
        .animation(.easeOut(duration: 0.14), value: isHovered)
        .onHover { isHovered = $0 }
    }

    private var fill: Color {
      if configuration.isPressed { return MeridianNavigationStyle.pressedFill }
      if isHovered { return MeridianNavigationStyle.hoverFill }
      if emphasis == .signature { return MeridianVisualStyle.accent.opacity(0.10) }
      return .clear
    }
  }
}

/// Quiet, labelled actions used inside Meridian's management rows and footers.
/// The style became shared only after both place and World management adopted it.
struct MeridianRowActionButtonStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled
  let isDestructive: Bool

  init(isDestructive: Bool = false) {
    self.isDestructive = isDestructive
  }

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.callout.weight(.medium))
      .foregroundStyle(foreground(configuration: configuration))
      .padding(.horizontal, 9)
      .padding(.vertical, 6)
      .background {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
          .fill(configuration.isPressed ? Color.white.opacity(0.12) : Color.white.opacity(0.035))
      }
      .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
      .opacity(isEnabled ? 1 : 0.34)
  }

  private func foreground(configuration: Configuration) -> Color {
    if isDestructive, configuration.isPressed {
      return Color(red: 1.0, green: 0.48, blue: 0.45)
    }
    return isDestructive ? MeridianVisualStyle.secondary : MeridianVisualStyle.primary
  }
}

struct MeridianViewSelector: View {
  @Binding var selection: WorldView

  var body: some View {
    HStack(spacing: 2) {
      option(.list, title: "Places", symbol: "list.bullet", shortcut: "1")
      option(.globe, title: "Globe", symbol: "globe.americas.fill", shortcut: "2")
    }
    .padding(2)
    .background {
      RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius + 2, style: .continuous)
        .fill(MeridianNavigationStyle.restingFill)
    }
    .overlay {
      RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius + 2, style: .continuous)
        .stroke(MeridianNavigationStyle.hairline, lineWidth: 1)
    }
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Mondo view")
  }

  private func option(
    _ value: WorldView,
    title: String,
    symbol: String,
    shortcut: KeyEquivalent
  ) -> some View {
    let isSelected = selection == value

    return Button {
      selection = value
    } label: {
      HStack(spacing: 7) {
        Image(systemName: symbol)
          .font(.callout.weight(.medium))
          .foregroundStyle(isSelected ? MeridianVisualStyle.accent : MeridianVisualStyle.secondary)
        Text(title.uppercased())
          .font(.caption.weight(.medium))
          .tracking(0.7)
          .foregroundStyle(isSelected ? MeridianVisualStyle.primary : MeridianVisualStyle.secondary)
      }
      .padding(.horizontal, 12)
      .frame(minWidth: 92, minHeight: MeridianNavigationStyle.height)
      .background {
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
          .fill(isSelected ? Color.white.opacity(0.105) : .clear)
      }
      .contentShape(
        RoundedRectangle(cornerRadius: MeridianNavigationStyle.cornerRadius, style: .continuous)
      )
    }
    .buttonStyle(.plain)
    .keyboardShortcut(shortcut, modifiers: .command)
    .accessibilityLabel(title)
    .accessibilityAddTraits(isSelected ? .isSelected : [])
  }
}
