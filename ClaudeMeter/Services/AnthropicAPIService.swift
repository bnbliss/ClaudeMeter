import Foundation

enum APIError: Error, LocalizedError {
    case tokenNotFound
    case networkError(Error)
    case invalidResponse
    case rateLimited
    case authenticationFailed
    case missingHeaders

    var errorDescription: String? {
        switch self {
        case .tokenNotFound:
            return "OAuth token not found"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        case .invalidResponse:
            return "Invalid API response"
        case .rateLimited:
            return "Rate limited"
        case .authenticationFailed:
            return "Authentication failed - please re-login to Claude Code"
        case .missingHeaders:
            return "Usage headers not found in response"
        }
    }
}

/// Service for polling Anthropic API to get usage data from rate limit headers
class AnthropicAPIService {

    static let shared = AnthropicAPIService()

    private let apiURL = URL(string: "https://api.anthropic.com/v1/messages")!
    private let apiVersion = "2023-06-01"
    private let oauthBeta = "oauth-2025-04-20"

    private let keychainService = KeychainService.shared
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }

    /// Makes a minimal API request to retrieve usage headers
    func fetchUsageData() async throws -> UsageData {
        let token: String

        // Try app's stored token first (for sandboxed/App Store version)
        if let storedToken = try? TokenStorage.shared.readToken() {
            token = storedToken
        } else {
            // Fall back to Claude Code keychain (for debug/non-sandboxed)
            do {
                token = try keychainService.readOAuthToken()
            } catch {
                throw APIError.tokenNotFound
            }
        }

        var request = URLRequest(url: apiURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(apiVersion, forHTTPHeaderField: "anthropic-version")
        request.setValue(oauthBeta, forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("ClaudeMeter/1.0", forHTTPHeaderField: "User-Agent")

        // Minimal Haiku request (lowest cost - ~$0.000003)
        let body: [String: Any] = [
            "model": "claude-haiku-4-5-20251001",
            "max_tokens": 1,
            "messages": [
                ["role": "user", "content": "1"]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (_, response): (Data, URLResponse)
        do {
            (_, response) = try await session.data(for: request)
        } catch {
            throw APIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        // Handle auth errors
        if httpResponse.statusCode == 401 {
            throw APIError.authenticationFailed
        }

        if httpResponse.statusCode == 429 {
            throw APIError.rateLimited
        }

        // Parse rate limit headers
        return try parseUsageHeaders(from: httpResponse)
    }

    private func parseUsageHeaders(from response: HTTPURLResponse) throws -> UsageData {
        let headers = response.allHeaderFields

        // Helper to get header value (case-insensitive)
        func getHeader(_ name: String) -> String? {
            for (key, value) in headers {
                if let keyStr = key as? String,
                   keyStr.lowercased() == name.lowercased() {
                    return value as? String
                }
            }
            return nil
        }

        // Extract utilization percentages (API returns decimal 0.0-1.0, convert to percentage)
        guard let sessionUtilStr = getHeader("anthropic-ratelimit-unified-5h-utilization"),
              let sessionUtilRaw = Double(sessionUtilStr) else {
            throw APIError.missingHeaders
        }
        // Convert to percentage (0.02 -> 2%)
        let sessionUtil = sessionUtilRaw * 100

        guard let weeklyUtilStr = getHeader("anthropic-ratelimit-unified-7d-utilization"),
              let weeklyUtilRaw = Double(weeklyUtilStr) else {
            throw APIError.missingHeaders
        }
        let weeklyUtil = weeklyUtilRaw * 100

        // Extract reset timestamps (Unix epoch seconds)
        let sessionResetStr = getHeader("anthropic-ratelimit-unified-5h-reset") ?? ""
        let weeklyResetStr = getHeader("anthropic-ratelimit-unified-7d-reset") ?? ""

        let sessionReset: Date
        if let timestamp = Double(sessionResetStr) {
            sessionReset = Date(timeIntervalSince1970: timestamp)
        } else {
            sessionReset = Date().addingTimeInterval(5 * 3600)
        }

        let weeklyReset: Date
        if let timestamp = Double(weeklyResetStr) {
            weeklyReset = Date(timeIntervalSince1970: timestamp)
        } else {
            weeklyReset = Date().addingTimeInterval(7 * 24 * 3600)
        }

        // Extract status ("allowed" or "rejected/throttled")
        let statusStr = getHeader("anthropic-ratelimit-unified-5h-status") ?? "unknown"
        let status: UsageData.UsageStatus
        if statusStr.lowercased().contains("reject") || statusStr.lowercased().contains("throttle") {
            status = .throttled
        } else if statusStr.lowercased() == "allowed" || statusStr.lowercased() == "normal" {
            status = .normal
        } else {
            status = .unknown
        }

        return UsageData(
            sessionUtilization: sessionUtil,
            sessionResetAt: sessionReset,
            weeklyUtilization: weeklyUtil,
            weeklyResetAt: weeklyReset,
            status: status,
            lastUpdated: Date()
        )
    }
}
