import SwiftUI

struct PlaceSearchView: View {
  @Environment(\.dismiss) private var dismiss
  @EnvironmentObject private var applicationState: ApplicationState
  @State private var query = ""
  @State private var results: [PlaceSearchResult] = []
  @State private var selectedResultID: String?
  @State private var isSearching = false
  @State private var errorMessage: String?
  @State private var searchSequence = 0
  @FocusState private var searchFieldFocused: Bool

  private let provider: any PlaceSearchProviding

  @MainActor
  init(provider: any PlaceSearchProviding = ApplePlaceSearchProvider()) {
    self.provider = provider
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack {
        Text("Jump to a place")
          .font(.system(size: 32, weight: .regular, design: .serif))
        Spacer()
        Button("Close") { dismiss() }
          .keyboardShortcut(.cancelAction)
      }
      .padding(.horizontal, 24)
      .padding(.top, 22)
      .padding(.bottom, 14)

      HStack(spacing: 10) {
        Image(systemName: "magnifyingglass")
          .foregroundStyle(MeridianPalette.muted)
        TextField("City, region, airport, or timezone abbreviation", text: $query)
          .textFieldStyle(.plain)
          .font(.title3)
          .focused($searchFieldFocused)
          .onSubmit { Task { await search() } }
        if isSearching {
          ProgressView()
            .controlSize(.small)
        }
      }
      .padding(.horizontal, 18)
      .padding(.vertical, 12)
      .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
      .overlay(
        RoundedRectangle(cornerRadius: 10)
          .stroke(MeridianPalette.separator)
      )
      .padding(.horizontal, 24)

      Divider()
        .overlay(MeridianPalette.separator)
        .padding(.top, 18)

      Group {
        if let errorMessage {
          ContentUnavailableView(
            "Search unavailable",
            systemImage: "wifi.exclamationmark",
            description: Text(errorMessage)
          )
        } else if query.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 {
          ContentUnavailableView(
            "Find anywhere",
            systemImage: "globe.americas",
            description: Text("Try Honolulu, YVR, Japan, or JST.")
          )
        } else if results.isEmpty && !isSearching {
          ContentUnavailableView.search(text: query)
        } else {
          List(results, selection: $selectedResultID) { result in
            resultRow(result)
              .tag(result.id)
          }
          .listStyle(.inset)
        }
      }
      .frame(minHeight: 300)

      Divider()
        .overlay(MeridianPalette.separator)

      HStack {
        Text("Select a result to focus it on the globe before saving.")
          .font(.caption)
          .foregroundStyle(MeridianPalette.muted)
        Spacer()
        Button("Focus on globe") {
          guard let result = selectedResult else { return }
          focus(result)
        }
        .disabled(selectedResult == nil)
        .keyboardShortcut(.return, modifiers: [])
      }
      .padding(18)
    }
    .frame(minWidth: 620, minHeight: 500)
    .background(MeridianPalette.paper)
    .onAppear { searchFieldFocused = true }
    .task(id: query) {
      do {
        try await Task.sleep(for: .milliseconds(280))
        guard !Task.isCancelled else { return }
        await search()
      } catch {}
    }
  }

  private func resultRow(_ result: PlaceSearchResult) -> some View {
    HStack(spacing: 14) {
      Button {
        selectedResultID = result.id
        focus(result)
      } label: {
        VStack(alignment: .leading, spacing: 3) {
          Text(result.name)
            .font(.system(size: 21, design: .serif))
            .foregroundStyle(MeridianPalette.ink)
          Text(resultContext(result))
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)

      if let timeZone = result.timeZone {
        VStack(alignment: .trailing, spacing: 3) {
          Text(
            WorldTime.timeString(
              at: applicationState.selectedDate,
              in: timeZone,
              clockFormat: applicationState.activeWorld.viewPreferences.clockFormat
            )
          )
          .font(.body.monospacedDigit())
          Text(timeZone.abbreviation(for: applicationState.selectedDate) ?? result.timeZoneIdentifier)
            .font(.caption)
            .foregroundStyle(MeridianPalette.muted)
        }
      }

      Button {
        _ = applicationState.addPlace(result)
      } label: {
        Label(isSaved(result) ? "Saved" : "Add", systemImage: isSaved(result) ? "checkmark" : "plus")
      }
      .disabled(isSaved(result))
      .buttonStyle(.bordered)
    }
    .padding(.vertical, 7)
    .accessibilityElement(children: .contain)
  }

  private var selectedResult: PlaceSearchResult? {
    guard let selectedResultID else { return nil }
    return results.first { $0.id == selectedResultID }
  }

  private func resultContext(_ result: PlaceSearchResult) -> String {
    [result.city == result.name ? nil : result.city, result.context, result.timeZoneIdentifier]
      .compactMap { $0 }
      .joined(separator: " · ")
  }

  private func isSaved(_ result: PlaceSearchResult) -> Bool {
    applicationState.activeWorld.entries.contains {
      $0.timeZoneIdentifier == result.timeZoneIdentifier
        && abs($0.coordinates.latitude - result.coordinates.latitude) < 0.001
        && abs($0.coordinates.longitude - result.coordinates.longitude) < 0.001
    }
  }

  private func focus(_ result: PlaceSearchResult) {
    applicationState.focusSearchResult(result)
    _ = applicationState.setWorldView(.globe)
    dismiss()
  }

  @MainActor
  private func search() async {
    let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
    searchSequence += 1
    let sequence = searchSequence

    guard trimmed.count >= 2 else {
      results = []
      selectedResultID = nil
      errorMessage = nil
      isSearching = false
      return
    }

    isSearching = true
    errorMessage = nil
    defer {
      if searchSequence == sequence {
        isSearching = false
      }
    }

    do {
      let found = try await provider.search(query: trimmed)
      guard !Task.isCancelled, searchSequence == sequence else { return }
      results = found
      selectedResultID = found.first?.id
    } catch is CancellationError {
      return
    } catch {
      guard searchSequence == sequence else { return }
      results = []
      errorMessage = "Check your connection and try again. Saved places and the globe still work offline."
    }
  }
}
