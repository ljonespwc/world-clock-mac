import SwiftUI

enum WeatherOutlookStyle {
  static let idealSize = CGSize(width: 620, height: 690)
  static let minimumSize = CGSize(width: 520, height: 520)
}

enum WeatherOutlookPresentation {
  case window
  case tray
}

struct WeatherOutlookView: View {
  @EnvironmentObject private var applicationState: ApplicationState
  @EnvironmentObject private var weatherCoordinator: WeatherCoordinator
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var weatherConsumerID = UUID()

  let entry: WorldEntry
  var presentation: WeatherOutlookPresentation = .window

  private var world: World { applicationState.activeWorld }
  private var timeZone: TimeZone {
    entry.timeZone ?? TimeZone(secondsFromGMT: 0)!
  }
  private var outlook: WeatherOutlook {
    WeatherOutlookSelection.outlook(
      from: weatherCoordinator.outlook(
        for: entry.coordinates,
        now: applicationState.currentDate
      ),
      mode: applicationState.selectedInstantMode,
      selectedDate: applicationState.selectedDate,
      timeZone: timeZone
    )
  }
  private var displayDate: Date { applicationState.selectedDate }
  private var primaryColor: Color {
    presentation == .tray ? .white : MeridianVisualStyle.primary
  }
  private var secondaryColor: Color {
    presentation == .tray ? Color.white.opacity(0.78) : MeridianVisualStyle.secondary
  }
  private var accentColor: Color {
    presentation == .tray
      ? Color(red: 0.46, green: 0.90, blue: 0.92)
      : MeridianVisualStyle.accent
  }
  private var forecastColor: Color {
    presentation == .tray
      ? Color(red: 0.99, green: 0.77, blue: 0.31)
      : MeridianVisualStyle.forecast
  }
  private var separatorColor: Color {
    presentation == .tray ? Color.white.opacity(0.16) : MeridianVisualStyle.separator
  }
  private var trayPanelFill: Color { Color.black.opacity(0.60) }

  var body: some View {
    ScrollView(.vertical, showsIndicators: presentation == .window) {
      VStack(alignment: .leading, spacing: 30) {
        if presentation == .tray {
          switch outlook.state {
          case .loading:
            trayStatusContent { loading }
          case .unavailable:
            trayStatusContent { unavailable }
          case .available, .stale:
            trayOutlookContent
          }
        } else {
          heading
          switch outlook.state {
          case .loading:
            loading
          case .unavailable:
            unavailable
          case .available, .stale:
            outlookContent
          }
        }
      }
      .id(entry.id)
      .transition(.opacity)
      .padding(presentation == .tray ? 26 : 32)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(
      minWidth: presentation == .window ? WeatherOutlookStyle.minimumSize.width : 0,
      idealWidth: WeatherOutlookStyle.idealSize.width,
      minHeight: presentation == .window ? WeatherOutlookStyle.minimumSize.height : 300,
      idealHeight: presentation == .window
        ? WeatherOutlookStyle.idealSize.height
        : AmbientWindowPositioning.forecastTrayHeight
    )
    .background(presentation == .tray ? Color.clear : MeridianVisualStyle.surface)
    .foregroundStyle(primaryColor)
    .preferredColorScheme(.dark)
    .animation(
      presentation == .tray && !reduceMotion ? .easeInOut(duration: 0.18) : nil,
      value: entry.id
    )
    .transaction { transaction in
      guard presentation == .tray else { return }
      transaction.animation = reduceMotion ? nil : .easeInOut(duration: 0.18)
    }
    .onAppear {
      activateWeatherForEntry()
    }
    .onChange(of: entry.id) { _, _ in
      activateWeatherForEntry()
    }
    .onChange(of: applicationState.selectedInstantMode) { _, _ in
      activateWeatherForEntry()
    }
    .onDisappear {
      weatherCoordinator.deactivate(consumer: weatherConsumerID)
    }
  }

  private func activateWeatherForEntry() {
    weatherCoordinator.activate(
      consumer: weatherConsumerID,
      locations: [WeatherLocation(coordinates: entry.coordinates)],
      mode: applicationState.selectedInstantMode
    )
  }

  @ViewBuilder
  private var trayOutlookContent: some View {
    VStack(alignment: .leading, spacing: 18) {
      HStack(alignment: .top, spacing: 22) {
        VStack(alignment: .leading, spacing: 18) {
          VStack(alignment: .leading, spacing: 22) {
            heading
            if let current = outlook.current {
              currentConditions(current)
            }
          }
          .padding(20)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(
            trayPanelFill,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
          )
          .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
              .stroke(Color.white.opacity(0.18), lineWidth: 1)
          }

          if !hourlyReadings.isEmpty {
            outlookSection(title: "Next 12 hours") {
              ScrollView(.horizontal) {
                HStack(spacing: 10) {
                  ForEach(hourlyReadings, id: \.date) { reading in
                    hourlyCell(reading)
                  }
                }
              }
              .scrollIndicators(.hidden)
            }
            .padding(18)
            .background(
              trayPanelFill,
              in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
              RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.white.opacity(0.14), lineWidth: 1)
            }
          }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)

        if !dailyReadings.isEmpty {
          outlookSection(title: "Coming days") {
            VStack(spacing: 0) {
              dailyColumnLabels
              ForEach(Array(dailyReadings.enumerated()), id: \.element.date) { index, reading in
                dailyRow(reading)
                if index != dailyReadings.indices.last {
                  Divider().overlay(separatorColor)
                }
              }
            }
          }
          .padding(20)
          .frame(width: 430, alignment: .topLeading)
          .background(
            trayPanelFill,
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
          )
          .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
              .stroke(Color.white.opacity(0.20), lineWidth: 1)
          }
        }
      }

      if outlook.state == .stale, let fetchedAt = outlook.fetchedAt {
        Label(
          "Showing the last update from \(WeatherCopy.ageDescription(fetchedAt: fetchedAt, now: applicationState.currentDate)).",
          systemImage: "clock.arrow.circlepath"
        )
        .font(.caption)
        .foregroundStyle(secondaryColor)
        .padding(.horizontal, 4)
      }
    }
  }

  private func trayStatusContent<Content: View>(
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 22) {
      heading
      content()
    }
    .padding(22)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
      trayPanelFill,
      in: RoundedRectangle(cornerRadius: 18, style: .continuous)
    )
    .overlay {
      RoundedRectangle(cornerRadius: 18, style: .continuous)
        .stroke(Color.white.opacity(0.18), lineWidth: 1)
    }
  }

  private var heading: some View {
    VStack(alignment: .leading, spacing: 6) {
      HStack(alignment: .firstTextBaseline, spacing: 8) {
        Text(entry.displayName.uppercased())

        if entry.displayName != entry.city {
          Text("(\(entry.city.uppercased()))")
            .foregroundStyle(secondaryColor)
        }
      }
      .font(.system(size: 28, weight: .medium))
      .tracking(1.2)
      .lineLimit(1)
      .minimumScaleFactor(0.8)

      Text(WorldTime.fullDateString(at: displayDate, in: timeZone))
        .font(.system(size: 16, weight: .regular))
        .foregroundStyle(secondaryColor)
    }
  }

  @ViewBuilder
  private var outlookContent: some View {
    if let current = outlook.current {
      currentConditions(current)
    }

    if !hourlyReadings.isEmpty {
      outlookSection(title: "Next 12 hours") {
        ScrollView(.horizontal) {
          HStack(spacing: 10) {
            ForEach(hourlyReadings, id: \.date) { reading in
              hourlyCell(reading)
            }
          }
        }
        .scrollIndicators(.hidden)
      }
    }

    if !dailyReadings.isEmpty {
      outlookSection(title: "Coming days") {
        VStack(spacing: 0) {
          dailyColumnLabels
          ForEach(Array(dailyReadings.enumerated()), id: \.element.date) { index, reading in
            dailyRow(reading)
            if index != dailyReadings.indices.last {
              Divider().overlay(separatorColor)
            }
          }
        }
      }
    }

    if outlook.state == .stale, let fetchedAt = outlook.fetchedAt {
      Label(
        "Showing the last update from \(WeatherCopy.ageDescription(fetchedAt: fetchedAt, now: applicationState.currentDate)).",
        systemImage: "clock.arrow.circlepath"
      )
      .font(.caption)
      .foregroundStyle(secondaryColor)
    }
  }

  private func currentConditions(_ reading: WeatherReading) -> some View {
    VStack(alignment: .leading, spacing: 22) {
      HStack(alignment: .center, spacing: 16) {
        Image(systemName: reading.symbolName)
          .symbolVariant(.fill)
          .symbolRenderingMode(.multicolor)
          .font(.system(size: 48, weight: .regular))
          .frame(width: 58)
          .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 2) {
          Text(WeatherTemperatureFormatter.string(
            celsius: reading.temperatureCelsius,
            units: world.viewPreferences.units
          ))
          .font(.system(size: 46, weight: .light).monospacedDigit())

          Text(WeatherCopy.condition(for: reading))
            .font(.title3)
            .foregroundStyle(secondaryColor)
        }
      }

      let details = WeatherOutlookDetail.items(
        for: reading,
        units: world.viewPreferences.units
      )
      if !details.isEmpty {
        LazyVGrid(
          columns: [GridItem(.adaptive(minimum: 130), spacing: 12)],
          alignment: .leading,
          spacing: 12
        ) {
          ForEach(details) { detail in
            HStack(spacing: 9) {
              Image(systemName: detail.symbol)
                .foregroundStyle(accentColor)
                .frame(width: 18)
                .accessibilityHidden(true)
              VStack(alignment: .leading, spacing: 1) {
                Text(detail.label.uppercased())
                  .font(.system(size: 9, weight: .semibold))
                  .tracking(0.8)
                  .foregroundStyle(secondaryColor)
                Text(detail.value)
                  .font(.callout.weight(.medium))
              }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
              Color.white.opacity(presentation == .tray ? 0.08 : 0.06),
              in: RoundedRectangle(cornerRadius: 10)
            )
          }
        }
      }
    }
  }

  private var hourlyReadings: [WeatherReading] {
    let firstRelevantDate = displayDate.addingTimeInterval(-60 * 60)
    return Array(outlook.hourly.lazy.filter { $0.date >= firstRelevantDate }.prefix(12))
  }

  private var dailyReadings: [WeatherDayReading] {
    Array(outlook.daily.prefix(7))
  }

  private func hourlyCell(_ reading: WeatherReading) -> some View {
    VStack(spacing: 8) {
      Text(WeatherOutlookFormatting.hour(reading.date, in: timeZone))
        .font(.caption.weight(.medium))
        .foregroundStyle(secondaryColor)

      Image(systemName: reading.symbolName)
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .font(.system(size: 24))
        .frame(height: 28)
        .accessibilityHidden(true)

      Text(WeatherTemperatureFormatter.string(
        celsius: reading.temperatureCelsius,
        units: world.viewPreferences.units
      ))
      .font(.system(size: 16, weight: .medium).monospacedDigit())

      Text(WeatherOutlookFormatting.precipitation(reading.precipitationChance))
        .font(.caption2)
        .foregroundStyle(forecastColor)
        .opacity((reading.precipitationChance ?? 0) > 0 ? 1 : 0)
    }
    .padding(.vertical, 12)
    .frame(width: 72)
    .background(
      Color.white.opacity(presentation == .tray ? 0.035 : 0.06),
      in: RoundedRectangle(cornerRadius: 10)
    )
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "\(WeatherOutlookFormatting.hour(reading.date, in: timeZone)), \(WeatherTemperatureFormatter.string(celsius: reading.temperatureCelsius, units: world.viewPreferences.units)), \(WeatherCopy.accessibilityCondition(for: reading)), \(WeatherOutlookFormatting.precipitation(reading.precipitationChance)) chance of precipitation"
    )
  }

  private func dailyRow(_ reading: WeatherDayReading) -> some View {
    HStack(spacing: 12) {
      Text(WeatherOutlookFormatting.day(reading.date, in: timeZone))
        .font(.callout.weight(.medium))
        .frame(width: 72, alignment: .leading)

      Image(systemName: reading.symbolName)
        .symbolVariant(.fill)
        .symbolRenderingMode(.multicolor)
        .font(.system(size: 22))
        .frame(width: 30)
        .accessibilityHidden(true)

      Text(WeatherConditionCopy.description(
        code: reading.conditionCode,
        fallback: reading.conditionDescription
      ))
      .font(.callout)
      .foregroundStyle(secondaryColor)
      .lineLimit(1)
      .minimumScaleFactor(0.85)

      Spacer(minLength: 10)

      Text(WeatherOutlookFormatting.precipitation(reading.precipitationChance))
        .font(.caption.weight(.medium).monospacedDigit())
        .foregroundStyle(
          reading.precipitationChance > 0
            ? forecastColor
            : secondaryColor
        )
        .frame(width: 56, alignment: .trailing)

      Text(WeatherTemperatureFormatter.string(
        celsius: reading.lowTemperatureCelsius,
        units: world.viewPreferences.units
      ))
      .foregroundStyle(secondaryColor)
      .font(.callout.weight(.medium).monospacedDigit())
      .frame(width: 44, alignment: .trailing)

      Text(WeatherTemperatureFormatter.string(
        celsius: reading.highTemperatureCelsius,
        units: world.viewPreferences.units
      ))
      .font(.callout.weight(.medium).monospacedDigit())
      .frame(width: 44, alignment: .trailing)
    }
    .padding(.vertical, 12)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(
      "\(WeatherOutlookFormatting.day(reading.date, in: timeZone)), \(reading.accessibilityDescription), low \(WeatherTemperatureFormatter.string(celsius: reading.lowTemperatureCelsius, units: world.viewPreferences.units)), high \(WeatherTemperatureFormatter.string(celsius: reading.highTemperatureCelsius, units: world.viewPreferences.units)), \(WeatherOutlookFormatting.precipitation(reading.precipitationChance)) chance of precipitation"
    )
  }

  private var dailyColumnLabels: some View {
    HStack(spacing: 12) {
      Spacer(minLength: 0)
      Text("PRECIP.")
        .frame(width: 56, alignment: .trailing)
      Text("LOW")
        .frame(width: 44, alignment: .trailing)
      Text("HIGH")
        .frame(width: 44, alignment: .trailing)
    }
    .font(.system(size: 9, weight: .semibold))
    .tracking(0.7)
    .foregroundStyle(secondaryColor)
    .padding(.bottom, 2)
    .accessibilityHidden(true)
  }

  private func outlookSection<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
  ) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(title.uppercased())
        .font(.system(size: 11, weight: .semibold))
        .tracking(1.1)
        .foregroundStyle(secondaryColor)
      content()
    }
  }

  private var loading: some View {
    VStack(spacing: 14) {
      ProgressView()
        .controlSize(.large)
      Text("Loading the outlook for \(entry.city)…")
        .foregroundStyle(secondaryColor)
    }
    .frame(maxWidth: .infinity, minHeight: 300)
  }

  private var unavailable: some View {
    VStack(spacing: 16) {
      Image(systemName: "cloud")
        .font(.system(size: 38, weight: .light))
        .foregroundStyle(secondaryColor)
      Text(
        applicationState.selectedInstantMode == .exploring
          ? "Forecast is unavailable for this moment"
          : "Weather is unavailable right now"
      )
        .font(.title3.weight(.medium))
      if applicationState.selectedInstantMode == .live {
        Button("Try Again", action: weatherCoordinator.retryActive)
          .buttonStyle(.borderedProminent)
      }
    }
    .frame(maxWidth: .infinity, minHeight: 300)
  }
}

private struct WeatherOutlookDetail: Identifiable {
  let label: String
  let value: String
  let symbol: String

  var id: String { label }

  static func items(
    for reading: WeatherReading,
    units: MeasurementUnits
  ) -> [WeatherOutlookDetail] {
    var result: [WeatherOutlookDetail] = []
    if let apparent = reading.apparentTemperatureCelsius {
      result.append(WeatherOutlookDetail(
        label: "Feels like",
        value: WeatherTemperatureFormatter.string(celsius: apparent, units: units),
        symbol: "thermometer.medium"
      ))
    }
    if let humidity = reading.humidity {
      result.append(WeatherOutlookDetail(
        label: "Humidity",
        value: WeatherOutlookFormatting.percent(humidity),
        symbol: "humidity"
      ))
    }
    if let speed = reading.windSpeedKilometresPerHour {
      let direction = reading.windDirection.map { "\($0) " } ?? ""
      result.append(WeatherOutlookDetail(
        label: "Wind",
        value: "\(direction)\(WeatherOutlookFormatting.speed(speed, units: units))",
        symbol: "wind"
      ))
    }
    if let visibility = reading.visibilityKilometres {
      result.append(WeatherOutlookDetail(
        label: "Visibility",
        value: WeatherOutlookFormatting.distance(visibility, units: units),
        symbol: "eye"
      ))
    }
    if let uvIndex = reading.uvIndex {
      result.append(WeatherOutlookDetail(
        label: "UV index",
        value: "\(uvIndex)",
        symbol: "sun.max"
      ))
    }
    return result
  }
}

enum WeatherOutlookFormatting {
  static func hour(_ date: Date, in timeZone: TimeZone) -> String {
    let formatter = DateFormatter()
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("j")
    return formatter.string(from: date)
  }

  static func day(_ date: Date, in timeZone: TimeZone) -> String {
    let formatter = DateFormatter()
    formatter.timeZone = timeZone
    formatter.setLocalizedDateFormatFromTemplate("EEE")
    return formatter.string(from: date)
  }

  static func percent(_ value: Double) -> String {
    "\(Int((value * 100).rounded()))%"
  }

  static func precipitation(_ value: Double?) -> String {
    percent(value ?? 0)
  }

  static func speed(_ kilometresPerHour: Double, units: MeasurementUnits) -> String {
    let measurement = Measurement(value: kilometresPerHour, unit: UnitSpeed.kilometersPerHour)
    let value: Measurement<UnitSpeed>
    switch units {
    case .imperial:
      value = measurement.converted(to: .milesPerHour)
    case .metric, .system:
      value = measurement
    }
    return "\(Int(value.value.rounded())) \(value.unit.symbol)"
  }

  static func distance(_ kilometres: Double, units: MeasurementUnits) -> String {
    if units == .imperial {
      let miles = Measurement(value: kilometres, unit: UnitLength.kilometers)
        .converted(to: .miles)
      return "\(Int(miles.value.rounded())) mi"
    }
    return "\(Int(kilometres.rounded())) km"
  }
}

private enum WeatherConditionCopy {
  static func description(code: String, fallback: String) -> String {
    WeatherCopy.condition(for: WeatherReading(
      date: .distantPast,
      temperatureCelsius: 0,
      conditionCode: code,
      conditionDescription: fallback,
      accessibilityDescription: fallback,
      symbolName: "cloud"
    ))
  }
}
