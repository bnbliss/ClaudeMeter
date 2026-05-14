import SwiftUI
import Combine

/// The label displayed in the macOS menu bar
struct MenuBarLabel: View {

    @EnvironmentObject var appState: AppState
    @State private var usageData: UsageData?
    @State private var isLoading: Bool = false
    @State private var hasError: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.system(size: 12))

            Text(usageText)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
        .foregroundColor(usageColor)
        .onReceive(pollingPublisher) { data in
            self.usageData = data.usage
            self.isLoading = data.isLoading
            self.hasError = data.hasError
        }
    }

    private var pollingPublisher: AnyPublisher<(usage: UsageData?, isLoading: Bool, hasError: Bool), Never> {
        guard let pm = appState.pollingManager else {
            return Just((nil, false, false)).eraseToAnyPublisher()
        }
        return pm.$usageData
            .combineLatest(pm.$isLoading, pm.$error)
            .map { (usage: $0, isLoading: $1, hasError: $2 != nil) }
            .eraseToAnyPublisher()
    }

    private var usageText: String {
        guard appState.isSetupComplete else {
            return "Setup"
        }

        if isLoading && usageData == nil {
            return "..."
        }

        if hasError && usageData == nil {
            return "ERR"
        }

        guard let usage = usageData else {
            return "--"
        }

        return "\(Int(usage.sessionUtilization))%"
    }

    private var iconName: String {
        guard appState.isSetupComplete else {
            return "key"
        }

        if hasError && usageData == nil {
            return "exclamationmark.triangle"
        }

        guard let usage = usageData else {
            return "circle.dotted"
        }

        switch usage.status {
        case .throttled:
            return "exclamationmark.triangle.fill"
        case .normal, .unknown:
            return ColorHelper.iconForUsage(usage.sessionUtilization)
        }
    }

    private var usageColor: Color {
        guard appState.isSetupComplete else {
            return .orange
        }

        if hasError && usageData == nil {
            return .red
        }

        guard let usage = usageData else {
            return .secondary
        }

        if usage.status == .throttled {
            return .orange
        }

        return ColorHelper.colorForUsage(usage.sessionUtilization)
    }
}

#Preview {
    MenuBarLabel()
        .environmentObject(AppState.shared)
        .padding()
}
