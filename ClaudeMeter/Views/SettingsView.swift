import SwiftUI

/// App preferences: budget, menu-bar metric, alerts, data folder, and about info.
struct SettingsView: View {

    @EnvironmentObject var appState: AppState
    @ObservedObject private var settings = AppSettings.shared
    @State private var budgetText: String = ""

    var body: some View {
        Form {
            Section("Monthly Budget") {
                HStack {
                    Text("$")
                    TextField("e.g. 300", text: $budgetText)
                        .onChange(of: budgetText) { _, newValue in
                            settings.monthlyBudget = Double(newValue.filter { "0123456789.".contains($0) }) ?? 0
                        }
                }
                Text("Your target in API-equivalent value. Used to color the menu bar and to trigger alerts. Leave blank for no budget.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Section("Menu Bar") {
                Picker("Show", selection: $settings.menuBarMetric) {
                    ForEach(MenuBarMetric.allCases) { metric in
                        Text(metric.label).tag(metric)
                    }
                }
            }

            Section("Alerts") {
                Toggle("Notify me as I approach the budget", isOn: $settings.alertsEnabled)
                if settings.alertsEnabled {
                    HStack {
                        Text("First alert at \(Int(settings.alertThreshold * 100))%")
                        Slider(value: $settings.alertThreshold, in: 0.5...0.95, step: 0.05)
                    }
                    Text("A second alert fires at 100%. Requires a budget to be set.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("Data") {
                LabeledContent("Folder") {
                    Text(LogAccessManager.shared.rootURL?.path ?? "Not selected")
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                Button("Change Folder…") { appState.grantAccess() }
            }

            Section("About") {
                LabeledContent("App", value: "TokenMeter — Usage for Claude Code")
                Text("Not affiliated with, or endorsed by, Anthropic. \u{201C}Claude\u{201D} and \u{201C}Claude Code\u{201D} are trademarks of Anthropic.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440, height: 500)
        .onAppear {
            budgetText = settings.monthlyBudget > 0 ? String(format: "%.0f", settings.monthlyBudget) : ""
        }
    }
}

#Preview {
    SettingsView()
        .environmentObject(AppState.shared)
}
