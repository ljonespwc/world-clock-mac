import SwiftUI

struct WorldSurfaceView: View {
  enum Presentation {
    case menuBar
    case window
  }

  @EnvironmentObject private var applicationState: ApplicationState
  @Environment(\.openWindow) private var openWindow

  let presentation: Presentation

  private var world: World { applicationState.activeWorld }
  private var homeTimeZone: TimeZone {
    world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      header

      Divider()

      VStack(spacing: 0) {
        ForEach(world.orderedEntries) { entry in
          WorldEntryRow(
            entry: entry,
            homeEntryID: world.homeEntryID,
            selectedDate: applicationState.selectedDate,
            homeTimeZone: homeTimeZone,
            clockFormat: world.viewPreferences.clockFormat
          )

          if entry.id != world.orderedEntries.last?.id {
            Divider()
          }
        }
      }

      if presentation == .menuBar {
        Divider()
        Button {
          openWindow(id: "world")
        } label: {
          Label("Open Meridian Window", systemImage: "macwindow")
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.plain)
        .keyboardShortcut("o", modifiers: .command)
        .padding(14)
        .accessibilityHint("Opens the detachable standard window")
      }
    }
    .frame(
      minWidth: presentation == .menuBar ? 360 : 520,
      idealWidth: presentation == .menuBar ? 380 : 620
    )
  }

  private var header: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack(alignment: .firstTextBaseline) {
        Text(world.name)
          .font(.title2.weight(.semibold))
        Spacer()
        Text(applicationState.selectedInstantMode == .live ? "Live" : "Exploring")
          .font(.caption.weight(.medium))
          .foregroundStyle(.secondary)
      }

      Text("One shared instant · \(WorldTime.instantString(applicationState.selectedDate))")
        .font(.caption.monospacedDigit())
        .foregroundStyle(.secondary)
    }
    .padding(16)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "\(world.name), \(applicationState.selectedInstantMode == .live ? "live" : "exploring"), shared instant \(WorldTime.instantString(applicationState.selectedDate))"
    )
  }
}

private struct WorldEntryRow: View {
  let entry: WorldEntry
  let homeEntryID: UUID
  let selectedDate: Date
  let homeTimeZone: TimeZone
  let clockFormat: ClockFormat

  private var timeZone: TimeZone {
    entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }

  private var time: String {
    WorldTime.timeString(
      at: selectedDate,
      in: timeZone,
      clockFormat: clockFormat
    )
  }

  private var date: String {
    WorldTime.dateString(at: selectedDate, in: timeZone)
  }

  private var relativeDay: RelativeDay {
    WorldTime.relativeDay(
      at: selectedDate,
      entryTimeZone: timeZone,
      homeTimeZone: homeTimeZone
    )
  }

  var body: some View {
    HStack(spacing: 16) {
      VStack(alignment: .leading, spacing: 3) {
        HStack(spacing: 6) {
          Text(entry.displayName)
            .font(.body.weight(.medium))
          if entry.id == homeEntryID {
            Image(systemName: "house.fill")
              .font(.caption2)
              .foregroundStyle(.secondary)
              .accessibilityHidden(true)
          }
        }
        Text(entry.timeZoneIdentifier)
          .font(.caption)
          .foregroundStyle(.secondary)
      }

      Spacer(minLength: 20)

      VStack(alignment: .trailing, spacing: 3) {
        Text(time)
          .font(.title3.monospacedDigit().weight(.medium))
        Text("\(relativeDay.label) · \(date)")
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
    .contentShape(Rectangle())
    .focusable()
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "\(entry.displayName)\(entry.id == homeEntryID ? ", home" : ""), \(time), \(relativeDay.label), \(date), \(entry.timeZoneIdentifier)"
    )
  }
}
