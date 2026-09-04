import SwiftUI

enum PlaceSearchStyle {
  static let minimumWidth: CGFloat = 680
  static let idealWidth: CGFloat = 760
  static let minimumHeight: CGFloat = 520
  static let idealHeight: CGFloat = 620
  static let resultRowHeight: CGFloat = 76
}

struct PlaceSearchView: View {
  @Environment(\.colorSchemeContrast) private var colorSchemeContrast
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var query = ""
  @State private var suggestions: [PlaceSearchSuggestion] = []
  @State private var selectedResultID: String?
  @State private var isSearching = false
  @State private var resolvingSuggestionID: String?
  @State private var searchSequence = 0
  @FocusState private var searchFieldFocused: Bool

  private let provider: any PlaceSearchProviding
  private let onComplete: () -> Void

  @MainActor
  init(
    provider: any PlaceSearchProviding = ApplePlaceSearchProvider(),
    onComplete: @escaping () -> Void = {}
  ) {
    self.provider = provider
    self.onComplete = onComplete
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: 20) {
        VStack(alignment: .leading, spacing: 5) {
          Text("Find Place")
            .font(.system(size: 30, weight: .medium))
            .tracking(1.4)
            .foregroundStyle(MeridianVisualStyle.primary)

          Text("Search cities, regions, airports, and timezones.")
            .font(.callout)
            .foregroundStyle(MeridianVisualStyle.secondary)
        }

        Spacer()

        Button { dismiss() } label: {
          Label("Close", systemImage: "xmark")
        }
          .buttonStyle(MeridianNavigationActionButtonStyle(emphasis: .quiet))
          .keyboardShortcut(.cancelAction)
      }
      .padding(.horizontal, 28)
      .padding(.top, 26)
      .padding(.bottom, 18)

      HStack(spacing: 12) {
        Image(systemName: "magnifyingglass")
          .font(.system(size: 17, weight: .medium))
          .foregroundStyle(searchFieldFocused ? MeridianVisualStyle.accent : MeridianVisualStyle.secondary)

        TextField("City, region, airport, or timezone abbreviation", text: $query)
          .textFieldStyle(.plain)
          .font(.system(size: 18, weight: .regular))
          .foregroundStyle(MeridianVisualStyle.primary)
          .tint(MeridianVisualStyle.accent)
          .focused($searchFieldFocused)
          .onSubmit { addSelectedResult() }
          .onKeyPress(keys: [.upArrow, .downArrow, .escape]) { keyPress in
            switch keyPress.key {
            case .upArrow: moveSelection(-1)
            case .downArrow: moveSelection(1)
            case .escape: dismiss()
            default: break
            }
            return .handled
          }

        if !query.isEmpty, !isSearching {
          Button {
            query = ""
            searchFieldFocused = true
          } label: {
            Image(systemName: "xmark.circle.fill")
              .foregroundStyle(MeridianVisualStyle.tertiary)
          }
          .buttonStyle(.plain)
          .accessibilityLabel("Clear search")
        }

        if isSearching {
          ProgressView()
            .controlSize(.small)
            .tint(MeridianVisualStyle.accent)
        }
      }
      .padding(.horizontal, 16)
      .frame(height: 52)
      .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
      .overlay(
        RoundedRectangle(cornerRadius: 10, style: .continuous)
          .stroke(
            searchFieldFocused
              ? MeridianVisualStyle.accent.opacity(colorSchemeContrast == .increased ? 0.90 : 0.62)
              : Color.white.opacity(colorSchemeContrast == .increased ? 0.28 : 0.14),
            lineWidth: searchFieldFocused ? 1.5 : 1
          )
      )
      .padding(.horizontal, 28)

      Group {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
          searchState(
            title: "Find anywhere",
            message: "Try Honolulu, YVR, Japan, or JST.",
            symbol: "globe.americas.fill"
          )
        } else if suggestions.isEmpty && isSearching {
          searchState(
            title: "Searching",
            message: "Looking across cities, regions, airports, and timezones.",
            symbol: "location.magnifyingglass",
            showsProgress: true
          )
        } else if suggestions.isEmpty && !isSearching {
          searchState(
            title: "No places found",
            message: nil,
            symbol: "magnifyingglass"
          )
        } else {
          ScrollViewReader { proxy in
            ScrollView {
              LazyVStack(spacing: 0) {
                ForEach(suggestions) { suggestion in
                  resultRow(suggestion)
                    .id(suggestion.id)

                  if suggestion.id != suggestions.last?.id {
                    Rectangle()
                      .fill(MeridianVisualStyle.separator)
                      .frame(height: 1)
                  }
                }
              }
              .padding(.horizontal, 28)
              .padding(.top, 18)
              .padding(.bottom, 12)
            }
            .onChange(of: selectedResultID) { _, newValue in
              guard let newValue else { return }
              withAnimation(.easeOut(duration: 0.16)) {
                proxy.scrollTo(newValue, anchor: .center)
              }
            }
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
      .frame(minHeight: 310)

    }
    .frame(
      minWidth: PlaceSearchStyle.minimumWidth,
      idealWidth: PlaceSearchStyle.idealWidth,
      minHeight: PlaceSearchStyle.minimumHeight,
      idealHeight: PlaceSearchStyle.idealHeight
    )
    .background(MeridianVisualStyle.surface.ignoresSafeArea())
    .preferredColorScheme(.dark)
    .onAppear { searchFieldFocused = true }
    .task(id: query) {
      do {
        try await Task.sleep(for: .milliseconds(280))
        guard !Task.isCancelled else { return }
        await search()
      } catch {}
    }
  }

  private func resultRow(_ suggestion: PlaceSearchSuggestion) -> some View {
    let selected = selectedResultID == suggestion.id
    let isResolving = resolvingSuggestionID == suggestion.id

    return HStack(spacing: 12) {
      Button {
        selectedResultID = suggestion.id
      } label: {
        HStack(spacing: 14) {
          Image(systemName: "mappin.and.ellipse")
            .font(.system(size: 18, weight: .regular))
            .foregroundStyle(selected ? MeridianVisualStyle.accent : MeridianVisualStyle.secondary)
            .frame(width: 24)

          VStack(alignment: .leading, spacing: 4) {
            Text(suggestion.title)
              .font(.system(size: 20, weight: .medium))
              .foregroundStyle(MeridianVisualStyle.primary)
              .lineLimit(1)
              .minimumScaleFactor(0.78)

            if !suggestion.subtitle.isEmpty {
              Text(suggestion.subtitle)
                .font(.callout)
                .foregroundStyle(MeridianVisualStyle.secondary)
                .lineLimit(1)
            }
          }

          Spacer(minLength: 14)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)

      Button {
        Task { await add(suggestion) }
      } label: {
        if isResolving {
          ProgressView()
            .controlSize(.small)
            .accessibilityLabel("Adding \(suggestion.title)")
        } else {
          Label("Add Place", systemImage: "plus")
        }
      }
      .disabled(resolvingSuggestionID != nil)
      .buttonStyle(PlaceSearchInlineActionButtonStyle())
    }
    .padding(.horizontal, 14)
    .frame(minHeight: PlaceSearchStyle.resultRowHeight)
    .background(selected ? MeridianVisualStyle.selection : Color.clear)
    .overlay(alignment: .leading) {
      if selected {
        Rectangle()
          .fill(MeridianVisualStyle.accent)
          .frame(width: colorSchemeContrast == .increased ? 4 : 3)
      }
    }
    .contentShape(Rectangle())
    .accessibilityElement(children: .contain)
  }

  @ViewBuilder
  private func searchState(
    title: String,
    message: String?,
    symbol: String,
    showsProgress: Bool = false
  ) -> some View {
    VStack(spacing: 14) {
      if showsProgress {
        ProgressView()
          .controlSize(.large)
          .tint(MeridianVisualStyle.accent)
      } else {
        Image(systemName: symbol)
          .font(.system(size: 42, weight: .light))
          .symbolRenderingMode(.hierarchical)
          .foregroundStyle(MeridianVisualStyle.accent)
      }

      Text(title.uppercased())
        .font(.system(size: 20, weight: .medium))
        .tracking(1.8)
        .foregroundStyle(MeridianVisualStyle.primary)
        .multilineTextAlignment(.center)

      if let message {
        Text(message)
          .font(.body)
          .foregroundStyle(MeridianVisualStyle.secondary)
          .multilineTextAlignment(.center)
          .frame(maxWidth: 430)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    .padding(32)
  }

  private var selectedSuggestion: PlaceSearchSuggestion? {
    guard let selectedResultID else { return nil }
    return suggestions.first { $0.id == selectedResultID }
  }

  @MainActor
  private func add(_ suggestion: PlaceSearchSuggestion) async {
    guard resolvingSuggestionID == nil else { return }
    resolvingSuggestionID = suggestion.id
    defer { resolvingSuggestionID = nil }

    do {
      guard let result = try await provider.resolve(suggestion),
        applicationState.addPlace(result) != nil
      else {
        suggestions = []
        selectedResultID = nil
        return
      }
      _ = applicationState.setWorldView(.globe)
      dismiss()
      onComplete()
    } catch {
      suggestions = []
      selectedResultID = nil
    }
  }

  private func addSelectedResult() {
    guard let suggestion = selectedSuggestion else { return }
    Task { await add(suggestion) }
  }

  private func moveSelection(_ direction: Int) {
    selectedResultID = SearchResultSelection.adjacentID(
      in: suggestions.map(\.id),
      from: selectedResultID,
      direction: direction
    )
  }

  @MainActor
  private func search() async {
    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    searchSequence += 1
    let sequence = searchSequence

    guard trimmed.count >= 2 else {
      suggestions = []
      selectedResultID = nil
      isSearching = false
      return
    }

    isSearching = true
    defer {
      if searchSequence == sequence {
        isSearching = false
      }
    }

    do {
      let found = try await provider.search(query: trimmed)
      guard !Task.isCancelled, searchSequence == sequence else { return }
      suggestions = found
      selectedResultID = found.first?.id
    } catch is CancellationError {
      return
    } catch {
      guard searchSequence == sequence else { return }
      suggestions = []
      selectedResultID = nil
    }
  }
}

private struct PlaceSearchInlineActionButtonStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.callout.weight(.medium))
      .foregroundStyle(MeridianVisualStyle.primary)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
          .fill(configuration.isPressed ? Color.white.opacity(0.12) : Color.white.opacity(0.045))
      }
      .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
      .opacity(isEnabled ? 1 : 0.42)
  }
}
