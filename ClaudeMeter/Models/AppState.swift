import Foundation
import SwiftUI

/// Central app state manager
@MainActor
class AppState: ObservableObject {

    static let shared = AppState()

    @Published var pollingManager: PollingManager
    @Published var isSetupComplete: Bool = false
    @Published var subscriptionType: String = "unknown"
    @Published var setupError: String?

    init() {
        pollingManager = PollingManager()
        checkSetup()
    }

    /// Verify Claude Code credentials are available
    private func checkSetup() {
        do {
            let credentials = try KeychainService.shared.readCredentials()
            subscriptionType = credentials.claudeAiOauth.subscriptionType ?? "pro"
            isSetupComplete = true
            setupError = nil
        } catch let error as KeychainError {
            isSetupComplete = false
            setupError = error.localizedDescription
        } catch {
            isSetupComplete = false
            setupError = error.localizedDescription
        }
    }

    /// Retry setup check
    func retrySetup() {
        checkSetup()
        if isSetupComplete {
            Task {
                await pollingManager.refresh()
            }
        }
    }
}
