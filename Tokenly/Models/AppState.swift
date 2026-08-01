import Foundation
import SwiftUI

/// Central app state manager
@MainActor
class AppState: ObservableObject {

    static let shared = AppState()

    @Published var pollingManager: PollingManager?
    @Published var isSetupComplete: Bool = false
    @Published var subscriptionType: String = "Pro/Max"
    @Published var setupError: String?

    init() {
        checkSetup()
    }

    /// Check if token is configured
    private func checkSetup() {
        // First, try reading directly from Claude Code's keychain (works when not sandboxed)
        do {
            _ = try KeychainService.shared.readOAuthToken()
            isSetupComplete = true
            setupError = nil
            startPolling()
            return
        } catch {
            // Claude Code not installed or not logged in - fall through
        }

        // Next, check if we have a manually stored token
        if TokenStorage.shared.hasToken() {
            isSetupComplete = true
            setupError = nil
            startPolling()
        } else {
            // No token available - show setup
            isSetupComplete = false
        }
    }

    /// Complete setup with provided token
    func completeSetup(withToken token: String) {
        isSetupComplete = true
        setupError = nil
        startPolling()
    }

    /// Start the polling manager
    private func startPolling() {
        if pollingManager == nil {
            pollingManager = PollingManager()
        }
    }

    /// Reset and show setup again
    func resetSetup() {
        pollingManager?.stopPolling()
        pollingManager = nil
        TokenStorage.shared.deleteToken()
        isSetupComplete = false
    }

    /// Retry setup check
    func retrySetup() {
        checkSetup()
    }
}
