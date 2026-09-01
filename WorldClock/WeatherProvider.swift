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
    let (current, hourly) = try await service.weather(
      for: providerLocation,
      including: .current,
      .hourly
    )
    let fetchedAt = nowProvider()

    return CachedWeatherPayload(
      current: reading(
        date: current.date,
        temperature: current.temperature,
        condition: current.condition,
        symbolName: current.symbolName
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
          symbolName: $0.symbolName
        )
      },
      hourlyExpiresAt: WeatherFreshness.expiration(
        providerDate: hourly.metadata.expirationDate,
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
    symbolName: String
  ) -> WeatherReading {
    WeatherReading(
      date: date,
      temperatureCelsius: temperature.converted(to: .celsius).value,
      conditionCode: condition.rawValue,
      conditionDescription: condition.description,
      accessibilityDescription: condition.accessibilityDescription,
      symbolName: symbolName
    )
  }
}
