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
      MeridianVisualStyle.surface
      WorldCardArtwork()

      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .top) {
          VStack(alignment: .leading, spacing: 7) {
            Text(content.worldName.uppercased())
              .font(.system(size: 30, weight: .medium))
              .tracking(1.4)
              .lineLimit(1)
              .minimumScaleFactor(0.72)
            Text(content.instant)
              .font(.system(size: 14, weight: .regular))
              .foregroundStyle(MeridianVisualStyle.secondary)
          }

          Spacer(minLength: 24)

          VStack(alignment: .trailing, spacing: 4) {
            Text("MERIDIAN")
              .font(.system(size: 12, weight: .semibold))
              .tracking(2.2)
              .foregroundStyle(MeridianVisualStyle.primary)
            Text("YOUR WORLD, ALIVE")
              .font(.system(size: 9.5, weight: .medium))
              .tracking(1.1)
              .foregroundStyle(MeridianVisualStyle.accent)
          }
        }
        .padding(.bottom, 14)

        VStack(spacing: 0) {
          ForEach(Array(content.entries.enumerated()), id: \.element.id) { index, entry in
            WorldCardEntryView(entry: entry)
            if index < content.entries.count - 1 {
              Rectangle()
                .fill(MeridianVisualStyle.separator)
                .frame(height: 1)
                .padding(.leading, 35)
            }
          }
        }
        .frame(maxHeight: .infinity, alignment: .top)

        HStack(alignment: .center, spacing: 12) {
          if content.hiddenEntryCount > 0 {
            Text("+" + String(content.hiddenEntryCount) + " MORE")
              .font(.system(size: 11, weight: .semibold))
              .tracking(0.7)
              .foregroundStyle(MeridianVisualStyle.secondary)
          }
          Spacer()
          Text("MERIDIAN FOR MAC")
            .font(.system(size: 11.5, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(MeridianVisualStyle.primary)
          Image(systemName: "arrow.up.right")
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(MeridianVisualStyle.accent)
        }
        .padding(.top, 11)
      }
      .padding(.horizontal, 38)
      .padding(.vertical, 28)
    }
    .foregroundStyle(MeridianVisualStyle.primary)
    .frame(width: 800, height: 500)
    .clipped()
  }
}

private struct WorldCardArtwork: View {
  var body: some View {
    GeometryReader { geometry in
      ZStack {
        RadialGradient(
          colors: [
            MeridianVisualStyle.accent.opacity(0.09),
            Color.clear,
          ],
          center: .topTrailing,
          startRadius: 0,
          endRadius: geometry.size.width * 0.7
        )

        if let earth = worldCardEarthImage() {
          Image(nsImage: earth)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: 420, height: 420)
            .opacity(0.10)
            .blendMode(.screen)
            .position(x: geometry.size.width * 0.88, y: geometry.size.height * 0.24)
        }
      }
    }
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  private func worldCardEarthImage(bundle: Bundle = .main) -> NSImage? {
    guard let url = bundle.url(forResource: "expanded-places-earth", withExtension: "png") else {
      return nil
    }
    return NSImage(contentsOf: url)
  }
}

private struct WorldCardEntryView: View {
  let entry: WorldCardContent.Entry

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: phaseSymbol)
        .symbolRenderingMode(.hierarchical)
        .font(.system(size: 15, weight: .medium))
        .foregroundStyle(phaseColor)
        .frame(width: 23)
        .overlay(alignment: .topTrailing) {
          if entry.isHome {
            Circle()
              .fill(MeridianVisualStyle.accent)
              .frame(width: 5, height: 5)
              .offset(x: 2, y: -2)
          }
        }
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 2) {
        Text(entry.displayName.uppercased())
          .font(.system(size: 15.5, weight: .medium))
          .tracking(0.55)
          .lineLimit(1)
        Text(entry.displayName == entry.city ? phaseLabel : entry.city + " · " + phaseLabel)
          .font(.system(size: 10.5, weight: .regular))
          .foregroundStyle(MeridianVisualStyle.secondary)
          .lineLimit(1)
      }

      Spacer(minLength: 16)

      Text(entry.relativeDay.uppercased())
        .font(.system(size: 10.5, weight: .semibold))
        .tracking(0.55)
        .foregroundStyle(relativeDayColor)
        .frame(width: 76, alignment: .trailing)

      ClockTimeText(
        value: entry.time,
        primarySize: 27,
        periodSize: 10.5,
        customFontName: MeridianVisualStyle.clockFontName,
        periodSpacing: 1,
        design: .default,
        weight: .light
      )
      .frame(width: 144, alignment: .trailing)
    }
    .frame(height: 42)
  }

  private var phaseColor: Color {
    switch entry.daylightPhase {
    case .day: MeridianVisualStyle.solar
    case .twilight: MeridianVisualStyle.forecast
    case .night: MeridianVisualStyle.lunar
    }
  }

  private var relativeDayColor: Color {
    entry.relativeDay == "Today" ? MeridianVisualStyle.live : MeridianVisualStyle.forecast
  }

  private var phaseSymbol: String {
    switch entry.daylightPhase {
    case .day: "sun.max.fill"
    case .twilight: "sun.horizon.fill"
    case .night: "moon.fill"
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
