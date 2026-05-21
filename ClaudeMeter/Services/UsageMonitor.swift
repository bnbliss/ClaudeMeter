import Foundation
import SwiftUI
import WidgetKit

/// Everything the menu bar / dropdown need, published as a single value so views
/// observe one publisher (and pick up progress during the first parse).
struct MonitorState: Equatable {
    var rolling: RollingUsage = .zero
    var isLoading = false
    var hasData = false
    var lastUpdated: Date?
    /// True when showing illustrative sample data (no real logs found).
    var isSample = false
    /// First-run indexing progress (files done / total).
    var indexed = 0
    var total = 0
}

/// Periodically re-reads local logs, publishes rolling usage to the menu bar /
/// dropdown, updates the widget snapshot, and triggers budget alerts.
/// Fully local — there are no API calls.
@MainActor
final class UsageMonitor: ObservableObject {

    @Published var state = MonitorState()

    private var timer: Timer?
    private let interval: TimeInterval = 60
    private let access = LogAccessManager.shared
    private let settings = AppSettings.shared

    init() {
        NotificationManager.shared.requestAuthorization()
        Task { await refresh() }
        start()
    }

    deinit {
        timer?.invalidate()
    }

    func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// Re-reads logs and recomputes rolling usage. Falls back to sample data when
    /// no real logs are found, so the UI is never empty.
    func refresh() async {
        state.isLoading = true
        if !state.hasData {
            state.indexed = 0
            state.total = 0
        }

        let handler: (Int, Int) -> Void = { [weak self] done, total in
            Task { @MainActor in
                self?.state.indexed = done
                self?.state.total = total
            }
        }

        var entries: [UsageEntry] = []
        if let root = access.rootURL {
            entries = (try? await UsageLogParser.shared.loadEntries(rootURL: root, progress: handler)) ?? []
        }

        let isSample = entries.isEmpty
        let usage = RollingUsage.compute(from: isSample ? SampleData.entries() : entries)
        state.rolling = usage
        state.isSample = isSample
        state.lastUpdated = usage.lastUpdated
        state.hasData = true
        publishSnapshot(usage, isSample: isSample)

        if !isSample {
            NotificationManager.shared.evaluate(usage: usage, settings: settings)
        }

        state.isLoading = false
    }

    private func publishSnapshot(_ usage: RollingUsage, isSample: Bool) {
        let snapshot = UsageSnapshot(
            todayValue: usage.todayValue,
            weekValue: usage.weekValue,
            monthValue: usage.monthValue,
            monthlyBudget: settings.monthlyBudget,
            updatedAt: usage.lastUpdated,
            isSample: isSample
        )
        SharedStore.saveSnapshot(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
