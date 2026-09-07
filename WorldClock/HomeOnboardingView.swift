import SwiftUI

enum HomeOnboardingStyle {
  static let minimumWidth: CGFloat = 620
  static let idealWidth: CGFloat = 700
  static let minimumHeight: CGFloat = 430
  static let idealHeight: CGFloat = 500
}

struct HomeOnboardingView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var isChoosingHome = false
  @State private var confirmedHomeName: String?

  let onOpenSharedWorld: () -> Void
  let onAddPlaces: () -> Void
  let onFinish: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if let confirmedHomeName {
        completion(homeName: confirmedHomeName)
      } else {
        confirmation
      }
    }
    .frame(
      minWidth: HomeOnboardingStyle.minimumWidth,
      idealWidth: HomeOnboardingStyle.idealWidth,
      minHeight: HomeOnboardingStyle.minimumHeight,
      idealHeight: HomeOnboardingStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .sheet(isPresented: $isChoosingHome) {
      PlaceSearchView(
        title: "Choose My City",
        detail: "Search for the city Meridian should use as your starting point.",
        actionTitle: "Choose My City",
        actionSystemImage: "location.fill",
        selectionAction: confirmHome
      )
      .environmentObject(applicationState)
    }
  }

  private var confirmation: some View {
    VStack(alignment: .leading, spacing: 24) {
      VStack(alignment: .leading, spacing: 8) {
        Text("WELCOME TO MERIDIAN")
          .font(.system(size: 13, weight: .semibold))
          .tracking(2.1)
          .foregroundStyle(MeridianVisualStyle.accent)

        Text("How would you like to begin?")
          .font(.system(size: 38, weight: .medium))
          .tracking(0.5)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Open a World someone shared with you, or begin with your own city.")
          .font(.title3)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      HStack(alignment: .top, spacing: 16) {
        HomeOnboardingChoice(
          systemImage: "link",
          title: "Someone shared a World",
          detail: "Open their link, review the people and places, then choose who you are.",
          actionTitle: "Open Shared World",
          accessibilityHint: "Opens a field where you can paste a Meridian share link",
          action: onOpenSharedWorld
        )

        HomeOnboardingChoice(
          systemImage: "location.fill",
          title: "Starting fresh?",
          detail: "Choose your home city first, then add the people and places you care about.",
          actionTitle: "Choose My City",
          accessibilityHint: "Opens place search so you can choose your home city"
        ) {
          isChoosingHome = true
        }
      }
    }
    .padding(34)
  }

  private func completion(homeName: String) -> some View {
    VStack(alignment: .leading, spacing: 26) {
      Image(systemName: "checkmark.circle.fill")
        .font(.system(size: 34, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.live)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 8) {
        Text("\(homeName) is home")
          .font(.system(size: 36, weight: .medium))
          .tracking(0.4)
          .foregroundStyle(MeridianVisualStyle.primary)

        Text("Your private My World is ready. Add the people and places you care about, or start with just this one.")
          .font(.title3)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .fixedSize(horizontal: false, vertical: true)
      }

      Spacer(minLength: 20)

      HStack(spacing: 10) {
        Button("Not Now") { onFinish() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
          .keyboardShortcut(.cancelAction)

        Spacer()

        Button("Add People and Places") { onAddPlaces() }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
          .keyboardShortcut(.defaultAction)
      }
    }
    .padding(34)
  }

  @MainActor
  private func confirmHome(_ result: PlaceSearchResult) -> Bool {
    guard applicationState.confirmFirstRunHome(result) else { return false }
    confirmedHomeName = result.city
    return true
  }
}

private struct HomeOnboardingChoice: View {
  let systemImage: String
  let title: String
  let detail: String
  let actionTitle: String
  let accessibilityHint: String
  let action: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Image(systemName: systemImage)
        .font(.system(size: 20, weight: .medium))
        .foregroundStyle(MeridianVisualStyle.accent)
        .frame(height: 24)
        .accessibilityHidden(true)

      Text(title)
        .font(.title3.weight(.medium))
        .foregroundStyle(MeridianVisualStyle.primary)

      Text(detail)
        .font(.callout)
        .foregroundStyle(MeridianVisualStyle.secondary)
        .fixedSize(horizontal: false, vertical: true)

      Spacer(minLength: 8)

      Button(action: action) {
        HStack(spacing: 8) {
          Text(actionTitle)
          Spacer(minLength: 4)
          Image(systemName: "arrow.right")
            .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
      }
      .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .signature))
      .accessibilityHint(accessibilityHint)
    }
    .padding(18)
    .frame(maxWidth: .infinity, minHeight: 190, alignment: .topLeading)
    .background {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .fill(Color.white.opacity(0.035))
    }
    .overlay {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .stroke(MeridianVisualStyle.separator, lineWidth: 1)
    }
  }
}
