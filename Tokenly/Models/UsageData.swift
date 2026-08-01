import Foundation

/// Represents Claude Code usage data from API rate limit headers
struct UsageData: Codable, Equatable {
    /// Session utilization percentage (5-hour window, 0-100)
    let sessionUtilization: Double

    /// When the 5-hour session window resets
    let sessionResetAt: Date

    /// Weekly utilization percentage (7-day window, 0-100)
    let weeklyUtilization: Double

    /// When the 7-day weekly window resets
    let weeklyResetAt: Date

    /// Current rate limit status
    let status: UsageStatus

    /// When this data was last fetched
    let lastUpdated: Date

    enum UsageStatus: String, Codable {
        case normal
        case throttled
        case unknown
    }

    /// Returns the higher of session or weekly utilization
    var maxUtilization: Double {
        max(sessionUtilization, weeklyUtilization)
    }
}

/// OAuth token credentials structure from Claude Code keychain
struct TokenCredentials: Codable {
    let claudeAiOauth: ClaudeOAuth

    struct ClaudeOAuth: Codable {
        let accessToken: String
        let refreshToken: String?
        let expiresAt: Int64?
        let scopes: [String]?
        let subscriptionType: String?
        let rateLimitTier: String?
    }
}
