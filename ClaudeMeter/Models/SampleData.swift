import Foundation

/// Deterministic, realistic sample usage — shown when no real logs are available
/// (e.g. on a fresh machine or during App Review) so the full UI can be evaluated.
/// Generated entries flow through the same aggregation pipeline as real data.
enum SampleData {

    static func entries(now: Date = Date()) -> [UsageEntry] {
        var rng = SeededGenerator(seed: 42)
        let cal = Calendar.current

        let projects = ["web-app", "api-server", "ios-client", "data-pipeline", "docs-site"]
        let branches = ["main", "feature/auth", "feature/payments", "bugfix/cache-ttl"]
        // (model id, selection weight)
        let models: [(String, Double)] = [
            ("claude-opus-4-20250514", 0.22),
            ("claude-sonnet-4-20250514", 0.63),
            ("claude-haiku-4-5-20251001", 0.15),
        ]

        var result: [UsageEntry] = []

        for dayOffset in 0..<30 {
            guard let day = cal.date(byAdding: .day, value: -dayOffset, to: now) else { continue }
            let sessionsToday = Int.random(in: 1...4, using: &rng)

            for session in 0..<sessionsToday {
                let project = projects.randomElement(using: &rng) ?? "web-app"
                let branch = branches.randomElement(using: &rng) ?? "main"
                let sessionId = "sample-\(dayOffset)-\(session)"
                let messageCount = Int.random(in: 3...12, using: &rng)

                for message in 0..<messageCount {
                    let model = weightedModel(models, &rng)
                    let hour = Int.random(in: 8...22, using: &rng)
                    let minute = Int.random(in: 0...59, using: &rng)
                    let timestamp = cal.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day

                    result.append(
                        UsageEntry(
                            timestamp: timestamp,
                            model: model,
                            projectPath: "/Users/dev/\(project)",
                            gitBranch: branch,
                            sessionId: sessionId,
                            messageId: "\(sessionId)-\(message)",
                            inputTokens: Int.random(in: 200...2200, using: &rng),
                            outputTokens: Int.random(in: 120...1600, using: &rng),
                            cacheCreationTokens: Int.random(in: 0...9000, using: &rng),
                            cacheReadTokens: Int.random(in: 0...45000, using: &rng),
                            cacheCreation5mTokens: 0,
                            cacheCreation1hTokens: 0
                        )
                    )
                }
            }
        }

        return result
    }

    private static func weightedModel(_ models: [(String, Double)], _ rng: inout SeededGenerator) -> String {
        let roll = Double.random(in: 0..<1, using: &rng)
        var cumulative = 0.0
        for (model, weight) in models {
            cumulative += weight
            if roll < cumulative { return model }
        }
        return models.first?.0 ?? "claude-sonnet-4-20250514"
    }
}

/// Small seedable PRNG (splitmix64) so sample data is identical across launches.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed != 0 ? seed : 0x9E37_79B9_7F4A_7C15
    }

    mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
