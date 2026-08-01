import Foundation
import Combine

/// Manages periodic polling of Claude Code usage data
@MainActor
class PollingManager: ObservableObject {

    @Published var usageData: UsageData?
    @Published var error: APIError?
    @Published var isLoading: Bool = false
    @Published var lastSuccessfulFetch: Date?

    private var timer: Timer?
    private let pollingInterval: TimeInterval = 60.0  // 60 seconds
    private let apiService = AnthropicAPIService.shared

    init() {
        // Initial fetch on startup
        Task {
            await fetchUsage()
        }
        startPolling()
    }

    deinit {
        timer?.invalidate()
    }

    /// Start the polling timer
    func startPolling() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: pollingInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.fetchUsage()
            }
        }
    }

    /// Stop the polling timer
    func stopPolling() {
        timer?.invalidate()
        timer = nil
    }

    /// Fetch usage data from the API
    func fetchUsage() async {
        isLoading = true
        error = nil

        do {
            usageData = try await apiService.fetchUsageData()
            lastSuccessfulFetch = Date()
            error = nil
        } catch let apiError as APIError {
            error = apiError
        } catch {
            self.error = .networkError(error)
        }

        isLoading = false
    }

    /// Force immediate refresh
    func refresh() async {
        await fetchUsage()
    }

    /// Pause polling (e.g., when app is not visible)
    func pause() {
        stopPolling()
    }

    /// Resume polling
    func resume() {
        startPolling()
        Task {
            await fetchUsage()
        }
    }
}
