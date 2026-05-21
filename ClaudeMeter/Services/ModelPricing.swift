import Foundation

/// Per-model price points and cost estimation for Claude models.
///
/// Figures are public list prices (USD per million tokens) and are intended as
/// estimates for budgeting — they may differ from your actual invoiced amount.
struct ModelPricing {

    struct Price {
        let input: Double
        let output: Double
        let cacheWrite5m: Double
        let cacheWrite1h: Double
        let cacheRead: Double
    }

    // USD per 1M tokens. Source: anthropic.com/pricing
    private static let opus   = Price(input: 15, output: 75, cacheWrite5m: 18.75, cacheWrite1h: 30, cacheRead: 1.5)
    private static let sonnet = Price(input: 3,  output: 15, cacheWrite5m: 3.75,  cacheWrite1h: 6,  cacheRead: 0.3)
    private static let haiku  = Price(input: 1,  output: 5,  cacheWrite5m: 1.25,  cacheWrite1h: 2,  cacheRead: 0.1)

    /// Returns the price table for a model id (matched on family substring).
    static func price(for model: String) -> Price {
        let m = model.lowercased()
        if m.contains("opus") { return opus }
        if m.contains("haiku") { return haiku }
        if m.contains("sonnet") { return sonnet }
        return sonnet  // sensible default for unknown ids
    }

    /// Short, human-friendly family name for a model id (e.g. "Opus").
    static func displayName(for model: String) -> String {
        let m = model.lowercased()
        if m.contains("opus") { return "Opus" }
        if m.contains("haiku") { return "Haiku" }
        if m.contains("sonnet") { return "Sonnet" }
        if m.isEmpty { return "Unknown" }
        return model
    }

    /// Estimated USD cost for a single usage entry.
    static func cost(for entry: UsageEntry) -> Double {
        let p = price(for: entry.model)
        let perMillion = 1_000_000.0

        // Prefer the 5m/1h cache-write breakdown when present; otherwise treat all
        // cache-creation tokens as 5-minute writes.
        let write5m: Int
        let write1h: Int
        if entry.cacheCreation5mTokens + entry.cacheCreation1hTokens > 0 {
            write5m = entry.cacheCreation5mTokens
            write1h = entry.cacheCreation1hTokens
        } else {
            write5m = entry.cacheCreationTokens
            write1h = 0
        }

        return Double(entry.inputTokens)     / perMillion * p.input
             + Double(entry.outputTokens)    / perMillion * p.output
             + Double(write5m)               / perMillion * p.cacheWrite5m
             + Double(write1h)               / perMillion * p.cacheWrite1h
             + Double(entry.cacheReadTokens) / perMillion * p.cacheRead
    }
}
