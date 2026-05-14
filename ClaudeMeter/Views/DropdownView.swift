import SwiftUI

/// The dropdown panel shown when clicking the menu bar icon
struct DropdownView: View {

    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            headerSection

            Divider()

            // Main content
            if !appState.isSetupComplete {
                setupRequiredSection
            } else if let usage = appState.pollingManager.usageData {
                usageSection(usage)
            } else if appState.pollingManager.error != nil {
                errorSection
            } else {
                loadingSection
            }

            Divider()

            // Actions
            actionsSection
        }
        .padding(12)
        .frame(width: 280)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            Image(systemName: "bolt.fill")
                .foregroundColor(.accentColor)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text("ClaudeMeter")
                    .font(.headline)

                Text("Claude \(appState.subscriptionType.capitalized)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if appState.pollingManager.isLoading {
                ProgressView()
                    .scaleEffect(0.7)
            }
        }
    }

    // MARK: - Usage Section

    private func usageSection(_ usage: UsageData) -> some View {
        VStack(spacing: 12) {
            UsageRowView(
                title: "Session (5h)",
                percentage: usage.sessionUtilization,
                resetAt: usage.sessionResetAt
            )

            UsageRowView(
                title: "Weekly (7d)",
                percentage: usage.weeklyUtilization,
                resetAt: usage.weeklyResetAt
            )

            // Status indicator for throttled state
            if usage.status == .throttled {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Rate Limited")
                        .font(.caption)
                        .foregroundColor(.orange)
                    Spacer()
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(6)
            }

            // Last updated
            if let lastFetch = appState.pollingManager.lastSuccessfulFetch {
                Text("Updated \(TimeFormatter.relativeTime(from: lastFetch))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
    }

    // MARK: - Setup Required

    private var setupRequiredSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "key.slash")
                .font(.largeTitle)
                .foregroundColor(.orange)

            Text("Claude Code Not Found")
                .font(.headline)

            Text("Please install Claude Code and log in with your Pro or Max subscription.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            if let error = appState.setupError {
                Text(error)
                    .font(.caption2)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }

            Button("Retry") {
                appState.retrySetup()
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - Error Section

    private var errorSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title2)
                .foregroundColor(.red)

            Text(appState.pollingManager.error?.localizedDescription ?? "Unknown error")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button("Retry") {
                Task {
                    await appState.pollingManager.refresh()
                }
            }
            .buttonStyle(.bordered)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        VStack(spacing: 12) {
            ProgressView()
                .scaleEffect(1.2)

            Text("Loading usage data...")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    // MARK: - Actions Section

    private var actionsSection: some View {
        HStack {
            Button {
                Task {
                    await appState.pollingManager.refresh()
                }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .disabled(appState.pollingManager.isLoading)

            Spacer()

            Button {
                NSApplication.shared.terminate(nil)
            } label: {
                Label("Quit", systemImage: "xmark.circle")
            }
            .buttonStyle(.borderless)
        }
    }
}

#Preview {
    DropdownView()
        .environmentObject(AppState.shared)
}
