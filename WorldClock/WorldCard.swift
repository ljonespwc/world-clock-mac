import AppKit
import SwiftUI

struct WorldCardContent: Equatable, Sendable {
  struct Entry: Equatable, Identifiable, Sendable {
    var id: UUID
    var displayName: String
    var city: String
    var time: String
    var relativeDay: String
    var daylightPhase: AmbientDaylightPhase
    var isHome: Bool
  }

  static let maximumVisibleEntries = 8

  var worldName: String
  var instant: String
  var entries: [Entry]
  var hiddenEntryCount: Int

  var accessibilitySummary: String {
    var parts = ["World Card for \(worldName)", instant]
    parts.append(contentsOf: entries.map { entry in
      let city = entry.displayName == entry.city ? "" : ", \(entry.city)"
      let home = entry.isHome ? ", home" : ""
      return "\(entry.displayName)\(city)\(home), \(entry.time), \(entry.relativeDay), \(entry.daylightPhase.spokenName)"
    })
    if hiddenEntryCount > 0 {
      parts.append("\(hiddenEntryCount) more \(hiddenEntryCount == 1 ? "place" : "places")")
    }
    return parts.joined(separator: ". ")
  }

  init(world: World, selectedDate: Date) {
    worldName = world.name
    let homeTimeZone = world.homeEntry?.timeZone ?? TimeZone(secondsFromGMT: 0)!
    instant = WorldTime.fullDateString(
      at: selectedDate,
      in: homeTimeZone,
      locale: Locale(identifier: "en_US_POSIX")
    )
    let allEntries = world.orderedEntries.compactMap { entry -> Entry? in
      guard let timeZone = entry.timeZone else { return nil }
      let solar = SolarAlmanac.snapshot(
        at: selectedDate,
        coordinates: entry.coordinates,
        timeZone: timeZone
      )
      return Entry(
        id: entry.id,
        displayName: entry.displayName,
        city: entry.city,
        time: WorldTime.timeString(
          at: selectedDate,
          in: timeZone,
          clockFormat: world.viewPreferences.clockFormat,
          locale: Locale(identifier: "en_US_POSIX")
        ),
        relativeDay: WorldTime.relativeDay(
          at: selectedDate,
          entryTimeZone: timeZone,
          homeTimeZone: homeTimeZone
        ).label,
        daylightPhase: AmbientDaylightClassifier.phase(at: selectedDate, snapshot: solar),
        isHome: entry.id == world.homeEntryID
      )
    }
    entries = Array(allEntries.prefix(Self.maximumVisibleEntries))
    hiddenEntryCount = max(0, allEntries.count - entries.count)
  }
}

struct WorldCardView: View {
  let content: WorldCardContent

  var body: some View {
    ZStack {
      LinearGradient(
        colors: [
          MeridianPalette.paper,
          Color(red: 0.985, green: 0.972, blue: 0.925),
          Color(red: 0.93, green: 0.89, blue: 0.91),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
      )

      Circle()
        .fill(MeridianPalette.solar.opacity(0.14))
        .frame(width: 430, height: 430)
        .blur(radius: 2)
        .offset(x: 340, y: -220)

      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .top) {
          VStack(alignment: .leading, spacing: 7) {
            Text(content.worldName)
              .font(.system(size: 43, weight: .regular, design: .serif))
              .lineLimit(1)
              .minimumScaleFactor(0.72)
            Text(content.instant)
              .font(.system(size: 15, weight: .medium))
              .foregroundStyle(MeridianPalette.muted)
          }

          Spacer(minLength: 24)

          VStack(alignment: .trailing, spacing: 5) {
            Text("MERIDIAN")
              .font(.system(size: 13, weight: .semibold))
              .tracking(2.4)
            Text("Your world, alive.")
              .font(.system(size: 15, weight: .regular, design: .serif).italic())
              .foregroundStyle(MeridianPalette.dusk)
          }
        }
        .padding(.bottom, 17)

        Rectangle()
          .fill(MeridianPalette.ink.opacity(0.17))
          .frame(height: 1)

        VStack(spacing: 0) {
          ForEach(content.entries) { entry in
            WorldCardEntryView(entry: entry)
            if entry.id != content.entries.last?.id {
              Rectangle()
                .fill(MeridianPalette.ink.opacity(0.11))
                .frame(height: 1)
            }
          }
        }
        .frame(maxHeight: .infinity, alignment: .top)

        HStack(alignment: .center, spacing: 12) {
          if content.hiddenEntryCount > 0 {
            Text("+" + String(content.hiddenEntryCount) + " more")
              .font(.system(size: 13, weight: .medium))
              .foregroundStyle(MeridianPalette.muted)
          }
          Spacer()
          Text("Open or get Meridian for Mac")
            .font(.system(size: 15, weight: .semibold))
          Image(systemName: "arrow.down.forward.and.arrow.up.backward")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(MeridianPalette.solar)
        }
        .padding(.top, 14)
      }
      .padding(.horizontal, 44)
      .padding(.vertical, 35)
    }
    .foregroundStyle(MeridianPalette.ink)
    .frame(width: 800, height: 500)
    .clipped()
  }
}

private struct WorldCardEntryView: View {
  let entry: WorldCardContent.Entry

  var body: some View {
    HStack(spacing: 14) {
      Circle()
        .fill(phaseColor)
        .frame(width: 9, height: 9)
        .overlay {
          if entry.isHome {
            Circle().stroke(MeridianPalette.solar.opacity(0.7), lineWidth: 3).padding(-5)
          }
        }
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 1) {
        Text(entry.displayName)
          .font(.system(size: 21, weight: .regular, design: .serif))
          .lineLimit(1)
        Text(entry.displayName == entry.city ? phaseLabel : entry.city + " · " + phaseLabel)
          .font(.system(size: 11.5, weight: .medium))
          .foregroundStyle(MeridianPalette.muted)
          .lineLimit(1)
      }

      Spacer(minLength: 16)

      Text(entry.relativeDay)
        .font(.system(size: 12.5, weight: .medium))
        .foregroundStyle(entry.relativeDay == "Today" ? MeridianPalette.today : MeridianPalette.dusk)
        .frame(width: 78, alignment: .trailing)

      Text(entry.time)
        .font(.system(size: 27, weight: .regular, design: .serif).monospacedDigit())
        .frame(width: 142, alignment: .trailing)
    }
    .frame(height: 43)
  }

  private var phaseColor: Color {
    switch entry.daylightPhase {
    case .day: MeridianPalette.solar
    case .twilight: MeridianPalette.dusk
    case .night: MeridianPalette.night
    }
  }

  private var phaseLabel: String {
    entry.daylightPhase.spokenName
  }
}

@MainActor
enum WorldCardRenderer {
  static let pointSize = CGSize(width: 800, height: 500)
  static let pixelSize = CGSize(width: 1_600, height: 1_000)

  static func image(content: WorldCardContent) throws -> NSImage {
    let renderer = ImageRenderer(content: WorldCardView(content: content))
    renderer.proposedSize = ProposedViewSize(pointSize)
    renderer.scale = 2
    guard let image = renderer.nsImage else { throw WorldShareError.cardRenderingFailed }
    return image
  }

  static func pngData(content: WorldCardContent) throws -> Data {
    let image = try image(content: content)
    guard
      let tiff = image.tiffRepresentation,
      let representation = NSBitmapImageRep(data: tiff),
      let png = representation.representation(using: .png, properties: [:])
    else {
      throw WorldShareError.cardRenderingFailed
    }
    return png
  }
}

struct WorldShareArtifacts: Equatable {
  var directoryURL: URL
  var cardURL: URL
  var documentURL: URL

  var itemURLs: [URL] { [cardURL, documentURL] }
}

enum WorldShareError: Error, LocalizedError {
  case cardRenderingFailed
  case cannotPrepareFiles

  var errorDescription: String? {
    switch self {
    case .cardRenderingFailed: "Meridian could not render this World Card."
    case .cannotPrepareFiles: "Meridian could not prepare the files for sharing."
    }
  }
}

@MainActor
enum WorldShareArtifactBuilder {
  static func build(world: World, selectedDate: Date) throws -> WorldShareArtifacts {
    let directory = FileManager.default.temporaryDirectory
      .appendingPathComponent("MeridianShare", isDirectory: true)
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      let baseName = safeFilename(world.name)
      let documentURL = directory.appendingPathComponent(baseName).appendingPathExtension("meridianworld")
      let cardURL = directory.appendingPathComponent("\(baseName) World Card").appendingPathExtension("png")
      try WorldDocumentCodec.encode(world: world).write(to: documentURL, options: .atomic)
      try WorldCardRenderer.pngData(
        content: WorldCardContent(world: world, selectedDate: selectedDate)
      ).write(to: cardURL, options: .atomic)
      return WorldShareArtifacts(
        directoryURL: directory,
        cardURL: cardURL,
        documentURL: documentURL
      )
    } catch let error as WorldDocumentError {
      try? FileManager.default.removeItem(at: directory)
      throw error
    } catch let error as WorldShareError {
      try? FileManager.default.removeItem(at: directory)
      throw error
    } catch {
      try? FileManager.default.removeItem(at: directory)
      throw WorldShareError.cannotPrepareFiles
    }
  }

  static func remove(_ artifacts: WorldShareArtifacts) {
    try? FileManager.default.removeItem(at: artifacts.directoryURL)
  }

  private static func safeFilename(_ value: String) -> String {
    let disallowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_")).inverted
    let cleaned = value.components(separatedBy: disallowed).joined()
      .trimmingCharacters(in: .whitespacesAndNewlines)
    return cleaned.isEmpty ? "Meridian World" : String(cleaned.prefix(80))
  }
}
