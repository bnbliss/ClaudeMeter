import Foundation
import SwiftUI

/// Drives the usage analytics dashboard: loads entries, recomputes summaries on
/// range changes, and tracks folder-access state.
@MainActor
final class DashboardViewModel: ObservableObject {

    @Published var summary: UsageSummary = .empty
    @Published var range: UsageRange = .week {
        didSet { recompute() }
    }
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var hasAccess: Bool
    @Published var hasLoaded = false
    /// True when showing illustrative sample data (no real logs found).
    @Published var isSample = false
    /// Rolling totals over fixed windows (independent of the selected range).
    @Published var rolling: RollingUsage = .zero

    private var allEntries: [UsageEntry] = []
    private let access = LogAccessManager.shared

    init() {
        hasAccess = access.hasAccess
    }

    /// Prompts the user to grant folder access, then loads.
    func grantAccess() {
        if access.requestAccess() {
            hasAccess = true
            errorMessage = nil
            Task { await reload() }
        }
    }

    /// Lets the user pick a different folder.
    func changeFolder() {
        grantAccess()
    }

    /// Re-reads logs from disk and recomputes the active summary. Falls back to
    /// sample data when no real logs are found, so the dashboard is never empty.
    func reload() async {
        isLoading = true
        errorMessage = nil
        hasAccess = access.hasAccess

        var entries: [UsageEntry] = []
        if let root = access.rootURL {
            entries = (try? await UsageLogParser.shared.loadEntries(rootURL: root)) ?? []
        }

        if entries.isEmpty {
            allEntries = SampleData.entries()
            isSample = true
        } else {
            allEntries = entries
            isSample = false
        }

        recompute()
        hasLoaded = true
        isLoading = false
    }

    private func recompute() {
        summary = UsageSummary.build(from: allEntries, range: range)
        rolling = RollingUsage.compute(from: allEntries)
    }
}
