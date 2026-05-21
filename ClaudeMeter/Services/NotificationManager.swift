import Foundation
import UserNotifications

/// Posts local notifications when usage crosses budget thresholds.
/// De-duplicates so each level fires at most once per day / per month.
@MainActor
final class NotificationManager {

    static let shared = NotificationManager()

    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard

    /// Requests notification permission (no-op if already decided).
    func requestAuthorization() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Evaluates current usage against the budget and fires alerts as needed.
    func evaluate(usage: RollingUsage, settings: AppSettings) {
        guard settings.alertsEnabled, settings.monthlyBudget > 0 else { return }

        let threshold = settings.alertThreshold
        let perDay = settings.monthlyBudget / 30.0

        if perDay > 0 {
            check(
                scope: "day",
                period: Self.dayKey(),
                fraction: usage.todayValue / perDay,
                threshold: threshold,
                title: "Daily usage alert",
                body: { pct in "You've reached \(pct)% of today's budget (\(MetricFormatter.currency(usage.todayValue)))." }
            )
        }

        check(
            scope: "month",
            period: Self.monthKey(),
            fraction: usage.monthValue / settings.monthlyBudget,
            threshold: threshold,
            title: "Monthly budget alert",
            body: { pct in "You've reached \(pct)% of this month's budget (\(MetricFormatter.currency(usage.monthValue)) of \(MetricFormatter.currency(settings.monthlyBudget)))." }
        )
    }

    // MARK: - Internals

    private func check(scope: String, period: String, fraction: Double, threshold: Double, title: String, body: (Int) -> String) {
        let levels: [(value: Double, tag: String)] = [(threshold, "warn"), (1.0, "over")]
        for level in levels where fraction >= level.value {
            let key = "alert.\(scope).\(period).\(level.tag)"
            if defaults.bool(forKey: key) { continue }
            defaults.set(true, forKey: key)
            fire(title: title, body: body(Int((level.value * 100).rounded())))
        }
    }

    private func fire(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        center.add(request)
    }

    private static func dayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    private static func monthKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM"
        return f.string(from: Date())
    }
}
