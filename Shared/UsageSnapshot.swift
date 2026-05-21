import Foundation

/// A small, self-contained usage summary shared from the app to the widget
/// through the App Group container. Kept dependency-free so both targets compile it.
struct UsageSnapshot: Codable, Equatable {
    let todayValue: Double
    let weekValue: Double
    let monthValue: Double
    /// The user's monthly budget in API-equivalent USD (0 means unset).
    let monthlyBudget: Double
    let updatedAt: Date
    /// True when the values are illustrative sample data, not the user's real usage.
    /// Optional for forward/backward compatibility of cached snapshots.
    let isSample: Bool?

    /// Fraction of the monthly budget consumed so far (nil if no budget set).
    var monthFraction: Double? {
        guard monthlyBudget > 0 else { return nil }
        return monthValue / monthlyBudget
    }

    var showsSampleBadge: Bool { isSample == true }

    static let placeholder = UsageSnapshot(
        todayValue: 4.20, weekValue: 38.50, monthValue: 142.00,
        monthlyBudget: 300, updatedAt: Date(), isSample: true
    )
}

/// Reads and writes shared data through the App Group container.
enum SharedStore {
    static let appGroupID = "group.com.bnbliss.claudemeter"
    private static let snapshotKey = "usageSnapshot"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    static func saveSnapshot(_ snapshot: UsageSnapshot) {
        guard let defaults, let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func loadSnapshot() -> UsageSnapshot? {
        guard let defaults, let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(UsageSnapshot.self, from: data)
    }
}
