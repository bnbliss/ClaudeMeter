import Foundation
import SwiftUI

/// Central app state. The app is fully local: "setup" means the user has granted
/// read access to their `~/.claude` folder — there are no tokens or API calls.
@MainActor
class AppState: ObservableObject {

    static let shared = AppState()

    @Published var monitor: UsageMonitor?
    @Published var hasAccess: Bool = false
    /// Lets the user (or a reviewer) explore the UI with sample data before granting access.
    @Published var demoMode: Bool = false

    private let access = LogAccessManager.shared

    /// Whether to show the main UI (real or sample) vs. the first-run setup gate.
    var isActive: Bool { hasAccess || demoMode }

    init() {
        hasAccess = access.hasAccess
        if hasAccess {
            startMonitoring()
        }
    }

    /// Prompts the user to grant (or re-select) folder access, then starts monitoring.
    func grantAccess() {
        if access.requestAccess() {
            hasAccess = true
            startMonitoring()
            Task { await monitor?.refresh() }
        }
    }

    /// Enters sample-data mode without requesting any file access.
    func enableDemoMode() {
        demoMode = true
        startMonitoring()
        Task { await monitor?.refresh() }
    }

    private func startMonitoring() {
        if monitor == nil {
            monitor = UsageMonitor()
        }
    }

    /// Forgets folder access and stops monitoring.
    func revokeAccess() {
        monitor?.stop()
        monitor = nil
        access.revokeAccess()
        hasAccess = false
    }
}
