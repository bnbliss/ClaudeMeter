import SwiftUI
import Combine

/// The label displayed in the macOS menu bar — shows the chosen rolling metric's
/// API-equivalent value, color-coded against the budget when one is set.
struct MenuBarLabel: View {

    @EnvironmentObject var appState: AppState
    @ObservedObject private var settings = AppSettings.shared
    @State private var state = MonitorState()

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.system(size: 12))
            Text(text)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
        .foregroundColor(color)
        .onReceive(statePublisher) { self.state = $0 }
    }

    private var statePublisher: AnyPublisher<MonitorState, Never> {
        guard let monitor = appState.monitor else {
            return Just(MonitorState()).eraseToAnyPublisher()
        }
        return monitor.$state.eraseToAnyPublisher()
    }

    private var fraction: Double? {
        state.rolling.budgetFraction(for: settings.menuBarMetric, monthlyBudget: settings.monthlyBudget)
    }

    private var text: String {
        guard appState.hasAccess else { return "Setup" }
        guard state.hasData else { return "…" }
        return MetricFormatter.currency(state.rolling.value(for: settings.menuBarMetric))
    }

    private var iconName: String {
        guard appState.hasAccess else { return "lock" }
        if let fraction { return ColorHelper.iconForUsage(fraction * 100) }
        return "bolt.fill"
    }

    private var color: Color {
        guard appState.hasAccess else { return .orange }
        if let fraction { return ColorHelper.colorForUsage(fraction * 100) }
        return .primary
    }
}

#Preview {
    MenuBarLabel()
        .environmentObject(AppState.shared)
        .padding()
}
