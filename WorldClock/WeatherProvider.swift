import CoreLocation
import Foundation
import WeatherKit

@MainActor
protocol WeatherProviding {
  func weather(for location: WeatherLocation) async throws -> CachedWeatherPayload
  func attribution() async throws -> WeatherAttributionInfo
}

@MainActor
struct LiveWeatherProvider: WeatherProviding {
  private let service: WeatherService
  private let nowProvider: () -> Date

  init(
    service: WeatherService = .shared,
    nowProvider: @escaping () -> Date = Date.init
  ) {
    self.service = service
    self.nowProvider = nowProvider
  }

  func weather(for location: WeatherLocation) async throws -> CachedWeatherPayload {
    let coordinates = location.coordinates
    let providerLocation = CLLocation(
      latitude: coordinates.latitude,
      longitude: coordinates.longitude
    )
    let (current, hourly, daily) = try await service.weather(
      for: providerLocation,
      including: .current,
      .hourly,
      .daily
    )
    let fetchedAt = nowProvider()

    return CachedWeatherPayload(
      current: reading(
        date: current.date,
        temperature: current.temperature,
        condition: current.condition,
        symbolName: current.symbolName,
        apparentTemperature: current.apparentTemperature,
        precipitationChance: nil,
        humidity: current.humidity,
        wind: current.wind,
        visibility: current.visibility,
        uvIndex: current.uvIndex.value
      ),
      currentExpiresAt: WeatherFreshness.expiration(
        providerDate: current.metadata.expirationDate,
        fetchedAt: fetchedAt
      ),
      hourly: hourly.forecast.map {
        reading(
          date: $0.date,
          temperature: $0.temperature,
          condition: $0.condition,
          symbolName: $0.symbolName,
          apparentTemperature: $0.apparentTemperature,
          precipitationChance: $0.precipitationChance,
          humidity: $0.humidity,
          wind: $0.wind,
          visibility: $0.visibility,
          uvIndex: $0.uvIndex.value
        )
      },
      hourlyExpiresAt: WeatherFreshness.expiration(
        providerDate: hourly.metadata.expirationDate,
        fetchedAt: fetchedAt
      ),
      daily: daily.forecast.map {
        WeatherDayReading(
          date: $0.date,
          lowTemperatureCelsius: $0.lowTemperature.converted(to: .celsius).value,
          highTemperatureCelsius: $0.highTemperature.converted(to: .celsius).value,
          conditionCode: $0.condition.rawValue,
          conditionDescription: $0.condition.description,
          accessibilityDescription: $0.condition.accessibilityDescription,
          symbolName: $0.symbolName,
          precipitationChance: $0.precipitationChance
        )
      },
      dailyExpiresAt: WeatherFreshness.expiration(
        providerDate: daily.metadata.expirationDate,
        fetchedAt: fetchedAt
      ),
      fetchedAt: fetchedAt
    )
  }

  func attribution() async throws -> WeatherAttributionInfo {
    let value = try await service.attribution
    return WeatherAttributionInfo(
      serviceName: value.serviceName,
      legalPageURL: value.legalPageURL,
      combinedMarkLightURL: value.combinedMarkLightURL,
      combinedMarkDarkURL: value.combinedMarkDarkURL
    )
  }

  private func reading(
    date: Date,
    temperature: Measurement<UnitTemperature>,
    condition: WeatherCondition,
    symbolName: String,
    apparentTemperature: Measurement<UnitTemperature>,
    precipitationChance: Double?,
    humidity: Double,
    wind: Wind,
    visibility: Measurement<UnitLength>,
    uvIndex: Int
  ) -> WeatherReading {
    WeatherReading(
      date: date,
      temperatureCelsius: temperature.converted(to: .celsius).value,
      conditionCode: condition.rawValue,
      conditionDescription: condition.description,
      accessibilityDescription: condition.accessibilityDescription,
      symbolName: symbolName,
      apparentTemperatureCelsius: apparentTemperature.converted(to: .celsius).value,
      precipitationChance: precipitationChance,
      humidity: humidity,
      windSpeedKilometresPerHour: wind.speed.converted(to: .kilometersPerHour).value,
      windDirection: wind.compassDirection.abbreviation,
      visibilityKilometres: visibility.converted(to: .kilometers).value,
      uvIndex: uvIndex
    )
  }
}
