import Foundation

/// Which rolling window the menu bar displays.
enum MenuBarMetric: String, CaseIterable, Identifiable {
    case today
    case session
    case week
    case month

    var id: String { rawValue }

    var label: String {
        switch self {
        case .today: return "Today"
        case .session: return "Session (5h)"
        case .week: return "Week (7d)"
        case .month: return "This Month"
        }
    }

    /// Compact suffix used next to the menu bar value.
    var short: String {
        switch self {
        case .today: return "today"
        case .session: return "5h"
        case .week: return "7d"
        case .month: return "mo"
        }
    }
}

/// Rolling usage totals (API-equivalent value + tokens) over several windows,
/// computed entirely from local log entries — no network, no credentials.
struct RollingUsage: Equatable {
    let todayValue: Double
    let todayTokens: Int
    let sessionValue: Double
    let sessionTokens: Int
    let weekValue: Double
    let weekTokens: Int
    let monthValue: Double
    let monthTokens: Int
    let lastUpdated: Date

    static let zero = RollingUsage(
        todayValue: 0, todayTokens: 0,
        sessionValue: 0, sessionTokens: 0,
        weekValue: 0, weekTokens: 0,
        monthValue: 0, monthTokens: 0,
        lastUpdated: Date()
    )

    func value(for metric: MenuBarMetric) -> Double {
        switch metric {
        case .today: return todayValue
        case .session: return sessionValue
        case .week: return weekValue
        case .month: return monthValue
        }
    }

    func tokens(for metric: MenuBarMetric) -> Int {
        switch metric {
        case .today: return todayTokens
        case .session: return sessionTokens
        case .week: return weekTokens
        case .month: return monthTokens
        }
    }

    /// Fraction of the relevant budget window this metric represents, or nil if
    /// no monthly budget is configured. Daily/session compare against a pro-rated
    /// daily budget; week against a pro-rated week.
    func budgetFraction(for metric: MenuBarMetric, monthlyBudget: Double) -> Double? {
        guard monthlyBudget > 0 else { return nil }
        let perDay = monthlyBudget / 30.0
        switch metric {
        case .today: return todayValue / perDay
        case .session: return sessionValue / perDay
        case .week: return weekValue / (perDay * 7)
        case .month: return monthValue / monthlyBudget
        }
    }

    static func compute(from entries: [UsageEntry], now: Date = Date()) -> RollingUsage {
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: now)
        let startOfMonth = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? startOfToday
        let sessionStart = now.addingTimeInterval(-5 * 3600)
        let weekStart = now.addingTimeInterval(-7 * 24 * 3600)

        var tv = 0.0, tt = 0, sv = 0.0, st = 0, wv = 0.0, wt = 0, mv = 0.0, mt = 0

        for e in entries where e.timestamp <= now {
            let cost = e.estimatedCost
            let tok = e.totalTokens
            let ts = e.timestamp
            if ts >= startOfToday { tv += cost; tt += tok }
            if ts >= sessionStart { sv += cost; st += tok }
            if ts >= weekStart { wv += cost; wt += tok }
            if ts >= startOfMonth { mv += cost; mt += tok }
        }

        return RollingUsage(
            todayValue: tv, todayTokens: tt,
            sessionValue: sv, sessionTokens: st,
            weekValue: wv, weekTokens: wt,
            monthValue: mv, monthTokens: mt,
            lastUpdated: now
        )
    }
}
