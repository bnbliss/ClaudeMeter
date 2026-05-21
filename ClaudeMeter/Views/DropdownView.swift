import SwiftUI
import Combine

/// The dropdown panel shown when clicking the menu bar icon.
struct DropdownView: View {

    @EnvironmentObject var appState: AppState
    @ObservedObject private var settings = AppSettings.shared
    @Environment(\.openWindow) private var openWindow

    @State private var state = MonitorState()

    var body: some View {
        Group {
            if !appState.isActive {
                SetupView()
                    .environmentObject(appState)
            } else {
                mainView
            }
        }
        .onReceive(statePublisher) { self.state = $0 }
    }

    private var statePublisher: AnyPublisher<MonitorState, Never> {
        guard let monitor = appState.monitor else {
            return Just(MonitorState()).eraseToAnyPublisher()
        }
        return monitor.$state.eraseToAnyPublisher()
    }

    private var mainView: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if state.isSample {
                sampleBanner
            }

            Divider()

            if state.hasData {
                metricsSection
                if settings.monthlyBudget > 0 {
                    budgetSection
                }
            } else {
                loadingSection
            }

            if state.hasData, let lastUpdated = state.lastUpdated {
                Text("Updated \(TimeFormatter.relativeTime(from: lastUpdated))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            Divider()
            actionsSection
        }
        .padding(12)
        .frame(width: 300)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack {
            Image(systemName: "bolt.fill")
                .foregroundColor(.accentColor)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text("TokenMeter")
                    .font(.headline)
                Text("Usage for Claude Code")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if state.isLoading {
                ProgressView().scaleEffect(0.7)
            }

            Menu {
                Button {
                    openWindow(id: SettingsWindow.id)
                    NSApplication.shared.activate(ignoringOtherApps: true)
                } label: {
                    Label("Settings…", systemImage: "gearshape")
                }
                Button {
                    appState.grantAccess()
                } label: {
                    Label("Change Folder…", systemImage: "folder")
                }
                Divider()
                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Label("Quit TokenMeter", systemImage: "xmark.circle")
                }
            } label: {
                Image(systemName: "gearshape")
                    .foregroundColor(.secondary)
            }
            .menuStyle(.borderlessButton)
            .frame(width: 20)
        }
    }

    // MARK: - Sample banner

    private var sampleBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "wand.and.stars")
                .foregroundColor(.accentColor)
            Text("Sample data")
                .font(.caption)
                .fontWeight(.medium)
            Spacer()
            Button("Use my usage") {
                appState.grantAccess()
            }
            .buttonStyle(.borderless)
            .font(.caption2)
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(Color.accentColor.opacity(0.1))
        .cornerRadius(6)
    }

    // MARK: - Metrics

    private var metricsSection: some View {
        VStack(spacing: 8) {
            metricRow(.today)
            metricRow(.session)
            metricRow(.week)
            metricRow(.month)
        }
    }

    private func metricRow(_ metric: MenuBarMetric) -> some View {
        HStack {
            Text(metric.label)
                .font(.subheadline)
            Spacer()
            Text(MetricFormatter.tokens(state.rolling.tokens(for: metric)))
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(MetricFormatter.currency(state.rolling.value(for: metric)))
                .font(.system(.subheadline, design: .monospaced))
                .fontWeight(.semibold)
                .frame(minWidth: 64, alignment: .trailing)
        }
    }

    // MARK: - Budget

    private var budgetSection: some View {
        let used = state.rolling.monthValue
        let budget = settings.monthlyBudget
        let fraction = min(max(used / budget, 0), 1)
        let pct = Int((used / budget * 100).rounded())
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Monthly Budget")
                    .font(.caption)
                    .fontWeight(.medium)
                Spacer()
                Text("\(MetricFormatter.currency(used)) / \(MetricFormatter.currency(budget))")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4).fill(Color.secondary.opacity(0.2))
                    RoundedRectangle(cornerRadius: 4)
                        .fill(ColorHelper.colorForUsage(Double(pct)))
                        .frame(width: max(0, geo.size.width * CGFloat(fraction)))
                }
            }
            .frame(height: 8)
            if used > budget {
                Label("Over budget for this month", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption2)
                    .foregroundColor(.red)
            }
        }
    }

    // MARK: - Loading (first run)

    private var loadingSection: some View {
        VStack(spacing: 10) {
            ProgressView().scaleEffect(1.2)
            Text("Reading your history for the first time —\nthis can take a moment…")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            if state.total > 0 {
                Text("Indexed \(state.indexed) of \(state.total) sessions…")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    // MARK: - Actions

    private var actionsSection: some View {
        HStack {
            Button {
                Task { await appState.monitor?.refresh() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .disabled(state.isLoading)

            Spacer()

            Button {
                openWindow(id: DashboardWindow.id)
                NSApplication.shared.activate(ignoringOtherApps: true)
            } label: {
                Label("Usage Analytics", systemImage: "chart.bar.xaxis")
            }
            .buttonStyle(.borderless)
        }
    }
}

#Preview {
    DropdownView()
        .environmentObject(AppState.shared)
}
