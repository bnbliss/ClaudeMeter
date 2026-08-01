import Foundation
import SwiftUI

/// Drives the Cost Dashboard window: loads spend from the Admin Cost API,
/// holds the aggregated breakdowns, and exposes loading/error state.
@MainActor
final class CostDashboardState: ObservableObject {

    enum Range: String, CaseIterable, Identifiable {
        case last7 = "7 days"
        case last30 = "30 days"
        case monthToDate = "Month to date"
        var id: String { rawValue }
    }

    @Published var range: Range = .last30
    @Published var byAutomation: [SpendGroup] = []
    @Published var byModel: [SpendGroup] = []
    @Published var total: Double = 0
    @Published var cacheInsights: [CacheInsight] = []
    @Published var cacheSummary: CacheSummary = CacheSummary()
    @Published var isLoading = false
    @Published var error: String?
    @Published var lastLoaded: Date?
    @Published var hasAdminKey: Bool = AdminKeyStorage.shared.has()

    func refreshKeyState() { hasAdminKey = AdminKeyStorage.shared.has() }

    private var dateRange: (Date, Date) {
        let now = Date()
        let cal = Calendar.current
        switch range {
        case .last7:  return (cal.date(byAdding: .day, value: -7, to: now)!, now)
        case .last30: return (cal.date(byAdding: .day, value: -30, to: now)!, now)
        case .monthToDate:
            let start = cal.date(from: cal.dateComponents([.year, .month], from: now))!
            return (start, now)
        }
    }

    func load() async {
        refreshKeyState()
        guard hasAdminKey else { error = nil; return }
        isLoading = true
        error = nil
        do {
            let (start, end) = dateRange
            // Authoritative dollars (by model + total) from the Cost API.
            let result = try await CostReportService.shared.fetchSpend(from: start, to: end)
            byModel = result.byModel
            total = result.total
            // Spend by automation + cache insights = one pass over the Usage API.
            // Falls back to the cost-endpoint workspace split if usage report fails.
            if let analytics = try? await CostReportService.shared.fetchUsageAnalytics(from: start, to: end),
               !analytics.byAPIKey.isEmpty {
                byAutomation = analytics.byAPIKey
                cacheInsights = analytics.cacheInsights
                cacheSummary = analytics.cacheSummary
            } else {
                byAutomation = result.byAutomation
                cacheInsights = []
                cacheSummary = CacheSummary()
            }
            lastLoaded = Date()
        } catch {
            self.error = (error as? CostAPIError)?.localizedDescription ?? error.localizedDescription
        }
        isLoading = false
    }
}
