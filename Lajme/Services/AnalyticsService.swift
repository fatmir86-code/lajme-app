import Foundation
import CryptoKit

/// Privacy-first, zero-SDK TelemetryDeck DAU/MAU client over URLSession.
/// Requires no App Tracking Transparency prompt and sends no PII or IDFA.
/// Paste your free TelemetryDeck App ID from https://telemetrydeck.com into `appID` to activate live DAU tracking.
final class AnalyticsService: @unchecked Sendable {
    static let shared = AnalyticsService()

    /// TelemetryDeck App ID (Free tier) for Lajme.
    static let appID: String = "520D69EA-0372-4DF0-911E-EB7ADCF92AA3"

    private static let ingestURL = URL(string: "https://nom.telemetrydeck.com/v2/")!
    private static let saltKey = "lajme.telemetry.clientSalt"

    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 10
        return URLSession(configuration: config)
    }()

    private let sessionID = UUID().uuidString

    private init() {}

    func track(_ signalType: String, params: [String: String] = [:]) {
        let configuredID = Self.appID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !configuredID.isEmpty else { return }

        let clientUser = hashedClientUser()
        var mergedPayload: [String: String] = [
            "appVersion": Bundle.main.marketingVersion,
            "buildNumber": Bundle.main.buildNumber,
        ]
        for (key, value) in params {
            mergedPayload[key] = value
        }

        let flatPairs = mergedPayload.map { "\($0.key):\($0.value)" }
        let body: [[String: Any]] = [
            [
                "appID": configuredID,
                "clientUser": clientUser,
                "sessionID": sessionID,
                "type": signalType,
                "payload": flatPairs,
                "isTestMode": isDebugBuild ? "true" : "false"
            ]
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: body) else { return }

        var request = URLRequest(url: Self.ingestURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = data

        let task = session.dataTask(with: request) { _, _, _ in }
        task.resume()
    }

    private func hashedClientUser() -> String {
        let defaults = UserDefaults.standard
        let salt: String
        if let existing = defaults.string(forKey: Self.saltKey), !existing.isEmpty {
            salt = existing
        } else {
            let fresh = UUID().uuidString
            defaults.set(fresh, forKey: Self.saltKey)
            salt = fresh
        }
        let digest = SHA256.hash(data: Data(salt.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private var isDebugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}
