import Foundation

// Data models + pricing for the API cost dashboard.
//
// IMPORTANT: ClaudeMeter's existing menu-bar gauge measures your Claude *Code
// subscription* (OAuth rate-limit headers). This file is the separate, additive
// layer that measures pay-per-token *Anthropic API* spend (the Pi automations,
// the Pharoah/Caelara reports, the KCS article writer) via the Admin Cost API.

// MARK: - Pricing (verified May 2026, USD per 1M tokens)

struct ModelPrice {
    let input: Double          // base input
    let output: Double         // output
    let cacheRead: Double      // cache hit (0.1x input)
    let cacheWrite5m: Double    // 5-minute cache write (1.25x input)
}

enum Pricing {
    /// Per-1M-token prices. Keys are matched by prefix so dated snapshots resolve
    /// (e.g. "claude-haiku-4-5-20251001" -> haiku 4.5).
    static let table: [(prefix: String, price: ModelPrice)] = [
        ("claude-opus-4",   ModelPrice(input: 5,  output: 25, cacheRead: 0.50, cacheWrite5m: 6.25)),
        ("claude-sonnet-4", ModelPrice(input: 3,  output: 15, cacheRead: 0.30, cacheWrite5m: 3.75)),
        ("claude-haiku-4",  ModelPrice(input: 1,  output: 5,  cacheRead: 0.10, cacheWrite5m: 1.25)),
        ("claude-haiku-3",  ModelPrice(input: 0.80, output: 4, cacheRead: 0.08, cacheWrite5m: 1.0)),
    ]

    static func price(for model: String) -> ModelPrice? {
        table.first { model.hasPrefix($0.prefix) }?.price
    }

    /// Estimate USD for a token breakdown. Used for the self-logging path and as a
    /// sanity cross-check against the authoritative Cost API dollars.
    static func estimatedCost(model: String,
                              inputTokens: Int, outputTokens: Int,
                              cacheReadTokens: Int = 0, cacheWriteTokens: Int = 0) -> Double {
        guard let p = price(for: model) else { return 0 }
        let m = 1_000_000.0
        return Double(inputTokens)      / m * p.input
             + Double(outputTokens)     / m * p.output
             + Double(cacheReadTokens)  / m * p.cacheRead
             + Double(cacheWriteTokens) / m * p.cacheWrite5m
    }
}

// MARK: - Anthropic Cost API response (/v1/organizations/cost_report)
// Amounts are returned as decimal strings in the lowest unit (cents).

struct CostReportResponse: Decodable {
    let data: [CostBucket]
    let hasMore: Bool?
    let nextPage: String?

    enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
        case nextPage = "next_page"
    }
}

struct CostBucket: Decodable {
    let startingAt: String?
    let results: [CostResult]

    enum CodingKeys: String, CodingKey {
        case startingAt = "starting_at"
        case results
    }
}

struct CostResult: Decodable {
    let amount: String?          // cents, as a string
    let currency: String?
    let workspaceId: String?     // null == default workspace
    let description: String?     // parsed fields below appear when group_by=description
    let model: String?

    enum CodingKeys: String, CodingKey {
        case amount, currency, description, model
        case workspaceId = "workspace_id"
    }

    /// Amount converted from cents to dollars.
    var dollars: Double { (Double(amount ?? "0") ?? 0) / 100.0 }
}

// MARK: - Aggregated view models

struct SpendGroup: Identifiable {
    let id: String          // workspace id, or model id
    var label: String       // friendly name shown in the UI
    var amount: Double      // USD
}

// MARK: - Anthropic Usage API response (/v1/organizations/usage_report/messages)
// Tokens only (no dollars); used for cache-efficiency + token breakdowns.

struct UsageReportResponse: Decodable {
    let data: [UsageBucket]
    let hasMore: Bool?
    let nextPage: String?

    enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
        case nextPage = "next_page"
    }
}

struct UsageBucket: Decodable {
    let startingAt: String?
    let results: [UsageResult]

    enum CodingKeys: String, CodingKey {
        case startingAt = "starting_at"
        case results
    }
}

struct UsageResult: Decodable {
    let model: String?
    let workspaceId: String?
    let apiKeyId: String?                   // present when group_by[]=api_key_id
    let uncachedInputTokens: Int?
    let cacheReadInputTokens: Int?
    let cacheCreation: CacheCreation?      // nested object, per the live API
    let outputTokens: Int?

    /// cache_creation is returned as a nested object split by TTL.
    struct CacheCreation: Decodable {
        let ephemeral5mInputTokens: Int?
        let ephemeral1hInputTokens: Int?
        enum CodingKeys: String, CodingKey {
            case ephemeral5mInputTokens = "ephemeral_5m_input_tokens"
            case ephemeral1hInputTokens = "ephemeral_1h_input_tokens"
        }
        var total: Int { (ephemeral5mInputTokens ?? 0) + (ephemeral1hInputTokens ?? 0) }
    }

    enum CodingKeys: String, CodingKey {
        case model
        case workspaceId = "workspace_id"
        case apiKeyId = "api_key_id"
        case uncachedInputTokens = "uncached_input_tokens"
        case cacheReadInputTokens = "cache_read_input_tokens"
        case cacheCreation = "cache_creation"
        case outputTokens = "output_tokens"
    }

    var cacheCreationInputTokens: Int { cacheCreation?.total ?? 0 }
    var totalInput: Int { (uncachedInputTokens ?? 0) + (cacheReadInputTokens ?? 0) + cacheCreationInputTokens }
}

// MARK: - Friendly workspace naming (workspace_id -> automation name)
// Persisted in UserDefaults so "spend by automation" reads in plain English.

enum WorkspaceNaming {
    private static let key = "workspaceNames"

    static func all() -> [String: String] {
        (UserDefaults.standard.dictionary(forKey: key) as? [String: String]) ?? [:]
    }

    static func name(for workspaceId: String?) -> String {
        let id = workspaceId ?? "default"
        return all()[id] ?? (workspaceId == nil ? "Default workspace" : id)
    }

    static func set(_ name: String, for workspaceId: String?) {
        var map = all()
        map[workspaceId ?? "default"] = name
        UserDefaults.standard.set(map, forKey: key)
    }
}
