import SwiftUI

/// The label displayed in the macOS menu bar
struct MenuBarLabel: View {

    @EnvironmentObject var pollingManager: PollingManager

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .font(.system(size: 12))

            Text(usageText)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
        }
        .foregroundColor(usageColor)
    }

    private var usageText: String {
        if pollingManager.isLoading && pollingManager.usageData == nil {
            return "..."
        }

        if pollingManager.error != nil && pollingManager.usageData == nil {
            return "ERR"
        }

        guard let usage = pollingManager.usageData else {
            return "--"
        }

        return "\(Int(usage.sessionUtilization))%"
    }

    private var iconName: String {
        if pollingManager.error != nil && pollingManager.usageData == nil {
            return "exclamationmark.triangle"
        }

        guard let usage = pollingManager.usageData else {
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
        if pollingManager.error != nil && pollingManager.usageData == nil {
            return .red
        }

        guard let usage = pollingManager.usageData else {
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
        .environmentObject(PollingManager())
        .padding()
}
