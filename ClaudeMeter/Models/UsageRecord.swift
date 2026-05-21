import Foundation

/// A single assistant message's token usage, parsed from a Claude Code session log.
struct UsageEntry: Codable, Equatable {
    let timestamp: Date
    let model: String
    /// The working directory recorded in the log (`cwd`).
    let projectPath: String
    let gitBranch: String?
    let sessionId: String
    /// Message identifier, used to de-duplicate entries across log files.
    let messageId: String?

    let inputTokens: Int
    let outputTokens: Int
    let cacheCreationTokens: Int
    let cacheReadTokens: Int
    let cacheCreation5mTokens: Int
    let cacheCreation1hTokens: Int

    /// Project display name (last path component of the working directory).
    var projectName: String {
        let name = (projectPath as NSString).lastPathComponent
        return name.isEmpty ? "Unknown" : name
    }

    /// Total tokens across all categories.
    var totalTokens: Int {
        inputTokens + outputTokens + cacheCreationTokens + cacheReadTokens
    }

    /// Estimated USD cost for this entry (list-price estimate).
    var estimatedCost: Double {
        ModelPricing.cost(for: self)
    }
}

// MARK: - Aggregations

/// Aggregated usage for a single calendar day.
struct DailyUsage: Identifiable, Equatable {
    let date: Date
    var cost: Double
    var tokens: Int
    var messageCount: Int
    var id: Date { date }
}

/// Aggregated usage grouped by a single dimension (project, model, or branch).
struct GroupedUsage: Identifiable, Equatable {
    let key: String
    var cost: Double
    var tokens: Int
    var messageCount: Int
    var id: String { key }
}

/// Forward-looking spend estimates derived from the active range.
struct UsageForecast: Equatable {
    let dailyAverageCost: Double
    let todayCost: Double
    let projectedMonthlyCost: Double
    let activeDayCount: Int

    static let zero = UsageForecast(dailyAverageCost: 0, todayCost: 0, projectedMonthlyCost: 0, activeDayCount: 0)
}

/// Time window the dashboard aggregates over.
enum UsageRange: String, CaseIterable, Identifiable {
    case week = "7 Days"
    case month = "30 Days"
    case all = "All Time"

    var id: String { rawValue }

    /// Number of days the range spans, or `nil` for all-time.
    var days: Int? {
        switch self {
        case .week: return 7
        case .month: return 30
        case .all: return nil
        }
    }
}

// MARK: - Summary

/// The fully aggregated result the dashboard renders.
struct UsageSummary: Equatable {
    let entries: [UsageEntry]
    let daily: [DailyUsage]
    let byProject: [GroupedUsage]
    let byModel: [GroupedUsage]
    let byBranch: [GroupedUsage]

    let totalCost: Double
    let totalTokens: Int
    let messageCount: Int
    let sessionCount: Int

    let rangeStart: Date
    let rangeEnd: Date
    let forecast: UsageForecast

    static let empty = UsageSummary(
        entries: [], daily: [], byProject: [], byModel: [], byBranch: [],
        totalCost: 0, totalTokens: 0, messageCount: 0, sessionCount: 0,
        rangeStart: Date(), rangeEnd: Date(), forecast: .zero
    )

    /// Builds an aggregated summary from raw entries for the given range.
    static func build(from entries: [UsageEntry], range: UsageRange, now: Date = Date()) -> UsageSummary {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)

        let rangeStart: Date
        if let days = range.days {
            rangeStart = cal.date(byAdding: .day, value: -(days - 1), to: today) ?? today
        } else {
            rangeStart = entries.map(\.timestamp).min().map { cal.startOfDay(for: $0) } ?? today
        }

        let filtered = entries.filter { $0.timestamp >= rangeStart && $0.timestamp <= now }

        // Daily aggregation
        var dailyMap: [Date: DailyUsage] = [:]
        for e in filtered {
            let day = cal.startOfDay(for: e.timestamp)
            var d = dailyMap[day] ?? DailyUsage(date: day, cost: 0, tokens: 0, messageCount: 0)
            d.cost += e.estimatedCost
            d.tokens += e.totalTokens
            d.messageCount += 1
            dailyMap[day] = d
        }
        // Fill empty days so bounded ranges render a continuous chart.
        if range.days != nil {
            var cursor = rangeStart
            while cursor <= today {
                if dailyMap[cursor] == nil {
                    dailyMap[cursor] = DailyUsage(date: cursor, cost: 0, tokens: 0, messageCount: 0)
                }
                guard let next = cal.date(byAdding: .day, value: 1, to: cursor) else { break }
                cursor = next
            }
        }
        let daily = dailyMap.values.sorted { $0.date < $1.date }

        // Dimension grouping
        func group(_ key: (UsageEntry) -> String) -> [GroupedUsage] {
            var map: [String: GroupedUsage] = [:]
            for e in filtered {
                let k = key(e)
                var g = map[k] ?? GroupedUsage(key: k, cost: 0, tokens: 0, messageCount: 0)
                g.cost += e.estimatedCost
                g.tokens += e.totalTokens
                g.messageCount += 1
                map[k] = g
            }
            return map.values.sorted { $0.cost > $1.cost }
        }

        let byProject = group { $0.projectName }
        let byModel = group { ModelPricing.displayName(for: $0.model) }
        let byBranch = group { ($0.gitBranch?.isEmpty == false) ? $0.gitBranch! : "—" }

        let totalCost = filtered.reduce(0) { $0 + $1.estimatedCost }
        let totalTokens = filtered.reduce(0) { $0 + $1.totalTokens }
        let sessionCount = Set(filtered.map(\.sessionId)).count

        // Forecast
        let todayCost = filtered
            .filter { cal.isDate($0.timestamp, inSameDayAs: now) }
            .reduce(0) { $0 + $1.estimatedCost }
        let elapsedDays = max(1, (cal.dateComponents([.day], from: rangeStart, to: today).day ?? 0) + 1)
        let dailyAverage = totalCost / Double(elapsedDays)
        let forecast = UsageForecast(
            dailyAverageCost: dailyAverage,
            todayCost: todayCost,
            projectedMonthlyCost: dailyAverage * 30,
            activeDayCount: dailyMap.values.filter { $0.cost > 0 }.count
        )

        return UsageSummary(
            entries: filtered,
            daily: daily,
            byProject: byProject,
            byModel: byModel,
            byBranch: byBranch,
            totalCost: totalCost,
            totalTokens: totalTokens,
            messageCount: filtered.count,
            sessionCount: sessionCount,
            rangeStart: rangeStart,
            rangeEnd: now,
            forecast: forecast
        )
    }
}
