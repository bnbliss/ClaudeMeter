import Foundation
import SwiftUI

/// User preferences: monthly budget, alerts, and which metric the menu bar shows.
/// Persisted to `UserDefaults`; the budget is also published into snapshots.
@MainActor
final class AppSettings: ObservableObject {

    static let shared = AppSettings()

    private let defaults = UserDefaults.standard

    /// Monthly budget in API-equivalent USD. 0 means "no budget set".
    @Published var monthlyBudget: Double {
        didSet { defaults.set(monthlyBudget, forKey: Keys.monthlyBudget) }
    }

    @Published var alertsEnabled: Bool {
        didSet { defaults.set(alertsEnabled, forKey: Keys.alertsEnabled) }
    }

    /// Threshold (0–1) at which the first budget alert fires.
    @Published var alertThreshold: Double {
        didSet { defaults.set(alertThreshold, forKey: Keys.alertThreshold) }
    }

    @Published var menuBarMetric: MenuBarMetric {
        didSet { defaults.set(menuBarMetric.rawValue, forKey: Keys.menuBarMetric) }
    }

    private enum Keys {
        static let monthlyBudget = "monthlyBudget"
        static let alertsEnabled = "alertsEnabled"
        static let alertThreshold = "alertThreshold"
        static let menuBarMetric = "menuBarMetric"
    }

    private init() {
        monthlyBudget = defaults.double(forKey: Keys.monthlyBudget)
        alertsEnabled = defaults.object(forKey: Keys.alertsEnabled) as? Bool ?? true
        let storedThreshold = defaults.double(forKey: Keys.alertThreshold)
        alertThreshold = storedThreshold == 0 ? 0.8 : storedThreshold
        menuBarMetric = MenuBarMetric(rawValue: defaults.string(forKey: Keys.menuBarMetric) ?? "") ?? .today
    }
}
