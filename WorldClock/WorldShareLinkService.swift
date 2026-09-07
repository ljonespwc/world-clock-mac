import Foundation

struct WorldShareLink: Equatable, Sendable {
  static let codeLength = 32

  var code: String
  var url: URL
  var expiresAt: Date
}

enum WorldShareLinkError: Error, Equatable, LocalizedError {
  case cancelled
  case connection
  case serviceBusy
  case serviceUnavailable
  case invalidResponse

  var errorDescription: String? {
    switch self {
    case .cancelled:
      "Link creation was cancelled."
    case .connection:
      "Meridian couldn’t reach the sharing service. Check your connection and try again."
    case .serviceBusy:
      "The sharing service is busy. Please try again in a moment."
    case .serviceUnavailable:
      "The sharing service is temporarily unavailable. Please try again later."
    case .invalidResponse:
      "The sharing service returned an invalid response."
    }
  }
}

actor WorldShareLinkService {
  typealias SendRequest = @Sendable (URLRequest) async throws -> (Data, URLResponse)

  static let productionOrigin = URL(string: "https://world-clock-shared-viewer.vercel.app")!
  static let maximumResponseBytes = 8 * 1_024

  private struct ResponsePayload: Decodable {
    var version: Int
    var code: String
    var url: URL
    var expiresAt: String
  }

  private let origin: URL
  private let sendRequest: SendRequest

  init(
    origin: URL = WorldShareLinkService.productionOrigin,
    sendRequest: @escaping SendRequest = WorldShareLinkService.productionRequest
  ) {
    self.origin = origin
    self.sendRequest = sendRequest
  }

  func createLink(for world: World) async throws -> WorldShareLink {
    let document = try WorldDocumentCodec.encode(world: world)
    var request = URLRequest(url: origin.appending(path: "api/snapshots"))
    request.httpMethod = "POST"
    request.httpBody = document
    request.timeoutInterval = 20
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await sendRequest(request)
    } catch is CancellationError {
      throw WorldShareLinkError.cancelled
    } catch let error as URLError where error.code == .cancelled {
      throw WorldShareLinkError.cancelled
    } catch let error as URLError
      where [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
        .cannotConnectToHost, .dnsLookupFailed, .timedOut,
      ].contains(error.code)
    {
      throw WorldShareLinkError.connection
    } catch {
      throw WorldShareLinkError.serviceUnavailable
    }

    guard let http = response as? HTTPURLResponse else {
      throw WorldShareLinkError.invalidResponse
    }
    switch http.statusCode {
    case 201:
      break
    case 429:
      throw WorldShareLinkError.serviceBusy
    case 500...599:
      throw WorldShareLinkError.serviceUnavailable
    default:
      throw WorldShareLinkError.invalidResponse
    }
    guard data.count <= Self.maximumResponseBytes,
      http.value(forHTTPHeaderField: "Content-Type")?.lowercased().hasPrefix("application/json")
        == true
    else {
      throw WorldShareLinkError.invalidResponse
    }

    let payload: ResponsePayload
    do {
      payload = try JSONDecoder().decode(ResponsePayload.self, from: data)
    } catch {
      throw WorldShareLinkError.invalidResponse
    }
    guard payload.version == 1,
      Self.validCode(payload.code),
      Self.validShareURL(payload.url, code: payload.code, origin: origin),
      let expiresAt = Self.parseDate(payload.expiresAt),
      expiresAt > Date()
    else {
      throw WorldShareLinkError.invalidResponse
    }
    return WorldShareLink(code: payload.code, url: payload.url, expiresAt: expiresAt)
  }

  nonisolated static func validCode(_ code: String) -> Bool {
    code.count == WorldShareLink.codeLength
      && code.unicodeScalars.allSatisfy {
        CharacterSet.alphanumerics.contains($0) || $0 == "_" || $0 == "-"
      }
  }

  nonisolated static func validShareURL(_ url: URL, code: String, origin: URL) -> Bool {
    guard var expected = URLComponents(url: origin, resolvingAgainstBaseURL: false) else {
      return false
    }
    expected.path = "/s/\(code)"
    expected.query = nil
    expected.fragment = nil
    guard let expectedURL = expected.url else { return false }
    return url == expectedURL
      && url.scheme == "https"
      && url.user == nil
      && url.password == nil
      && url.query == nil
      && url.fragment == nil
  }

  private nonisolated static func parseDate(_ value: String) -> Date? {
    let formatter = ISO8601DateFormatter()
    formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = formatter.date(from: value) { return date }
    formatter.formatOptions = [.withInternetDateTime]
    return formatter.date(from: value)
  }

  private nonisolated static func productionRequest(
    _ request: URLRequest
  ) async throws -> (Data, URLResponse) {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
    configuration.urlCache = nil
    configuration.httpCookieStorage = nil
    configuration.httpShouldSetCookies = false
    configuration.waitsForConnectivity = false
    configuration.timeoutIntervalForRequest = 20
    configuration.timeoutIntervalForResource = 30
    return try await URLSession(configuration: configuration).data(for: request)
  }
}

struct SharedWorldImportLink: Equatable, Sendable {
  static let scheme = "meridian"
  static let host = "share"

  var code: String

  var pageURL: URL {
    var components = URLComponents(
      url: WorldShareLinkService.productionOrigin,
      resolvingAgainstBaseURL: false
    )!
    components.path = "/s/\(code)"
    components.query = nil
    components.fragment = nil
    return components.url!
  }

  var appURL: URL {
    URL(string: "\(Self.scheme)://\(Self.host)/\(code)")!
  }

  init?(url: URL) {
    if url.scheme == Self.scheme {
      guard
        url.host == Self.host,
        url.user == nil,
        url.password == nil,
        url.query == nil,
        url.fragment == nil
      else { return nil }
      let code = String(url.path.drop(while: { $0 == "/" }))
      guard WorldShareLinkService.validCode(code) else { return nil }
      self.code = code
      return
    }

    guard
      url.scheme == "https",
      url.host == WorldShareLinkService.productionOrigin.host,
      url.port == WorldShareLinkService.productionOrigin.port,
      url.user == nil,
      url.password == nil,
      url.query == nil,
      url.fragment == nil
    else { return nil }
    let prefix = "/s/"
    guard url.path.hasPrefix(prefix) else { return nil }
    let code = String(url.path.dropFirst(prefix.count))
    guard WorldShareLinkService.validCode(code) else { return nil }
    self.code = code
  }

  init?(text: String) {
    let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let url = URL(string: value) else { return nil }
    self.init(url: url)
  }
}

enum SharedWorldImportError: Error, Equatable, LocalizedError {
  case invalidLink
  case cancelled
  case connection
  case missing
  case expired
  case serviceBusy
  case serviceUnavailable
  case invalidWorld

  var errorDescription: String? {
    switch self {
    case .invalidLink:
      "Paste the complete Meridian link you were sent."
    case .cancelled:
      "Opening this World was cancelled."
    case .connection:
      "Meridian couldn’t reach the sharing service. Check your connection and try again."
    case .missing:
      "This shared World wasn’t found. Check the link or ask the sender for a new one."
    case .expired:
      "This shared World is no longer available. Ask the sender for a new link."
    case .serviceBusy:
      "The sharing service is busy. Try again in a moment."
    case .serviceUnavailable:
      "The sharing service is temporarily unavailable. Try again later."
    case .invalidWorld:
      "This link doesn’t contain a valid Meridian World."
    }
  }
}

actor SharedWorldImportService {
  typealias SendRequest = @Sendable (URLRequest) async throws -> (Data, URLResponse)

  private struct FailurePayload: Decodable {
    var error: String?
  }

  private let origin: URL
  private let sendRequest: SendRequest

  init(
    origin: URL = WorldShareLinkService.productionOrigin,
    sendRequest: @escaping SendRequest = SharedWorldImportService.productionRequest
  ) {
    self.origin = origin
    self.sendRequest = sendRequest
  }

  func load(text: String) async throws -> MeridianWorldDocument {
    guard let link = SharedWorldImportLink(text: text) else {
      throw SharedWorldImportError.invalidLink
    }
    return try await load(link: link)
  }

  func load(url: URL) async throws -> MeridianWorldDocument {
    guard let link = SharedWorldImportLink(url: url) else {
      throw SharedWorldImportError.invalidLink
    }
    return try await load(link: link)
  }

  private func load(link: SharedWorldImportLink) async throws -> MeridianWorldDocument {
    var request = URLRequest(url: origin.appending(path: "api/snapshots/\(link.code)"))
    request.httpMethod = "GET"
    request.timeoutInterval = 20
    request.setValue("application/json", forHTTPHeaderField: "Accept")

    let data: Data
    let response: URLResponse
    do {
      (data, response) = try await sendRequest(request)
    } catch is CancellationError {
      throw SharedWorldImportError.cancelled
    } catch let error as URLError where error.code == .cancelled {
      throw SharedWorldImportError.cancelled
    } catch let error as URLError
      where [
        .notConnectedToInternet, .networkConnectionLost, .cannotFindHost,
        .cannotConnectToHost, .dnsLookupFailed, .timedOut,
      ].contains(error.code)
    {
      throw SharedWorldImportError.connection
    } catch {
      throw SharedWorldImportError.serviceUnavailable
    }

    guard let http = response as? HTTPURLResponse else {
      throw SharedWorldImportError.serviceUnavailable
    }
    guard http.statusCode == 200 else {
      throw Self.serviceError(statusCode: http.statusCode, data: data)
    }
    guard
      http.value(forHTTPHeaderField: "Content-Type")?.lowercased().hasPrefix("application/json")
        == true,
      data.count <= WorldDocumentLimits.maximumSnapshotBytes
    else {
      throw SharedWorldImportError.invalidWorld
    }
    do {
      return try WorldDocumentCodec.decode(data)
    } catch {
      throw SharedWorldImportError.invalidWorld
    }
  }

  private nonisolated static func serviceError(
    statusCode: Int,
    data: Data
  ) -> SharedWorldImportError {
    let code = data.count <= 1_024
      ? (try? JSONDecoder().decode(FailurePayload.self, from: data))?.error
      : nil
    switch code {
    case "missing": return .missing
    case "expired", "revoked": return .expired
    case "limited": return .serviceBusy
    case "unavailable": return .serviceUnavailable
    default:
      switch statusCode {
      case 404: return .missing
      case 410: return .expired
      case 429: return .serviceBusy
      default: return .serviceUnavailable
      }
    }
  }

  private nonisolated static func productionRequest(
    _ request: URLRequest
  ) async throws -> (Data, URLResponse) {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
    configuration.urlCache = nil
    configuration.httpCookieStorage = nil
    configuration.httpShouldSetCookies = false
    configuration.waitsForConnectivity = false
    configuration.timeoutIntervalForRequest = 20
    configuration.timeoutIntervalForResource = 30
    return try await URLSession(configuration: configuration).data(for: request)
  }
}
