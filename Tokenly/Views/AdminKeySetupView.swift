import SwiftUI

/// Shown in the dashboard when no Admin API key is stored yet.
struct AdminKeySetupView: View {
    @ObservedObject var state: CostDashboardState
    @State private var key: String = ""
    @State private var saveError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Connect your Anthropic API spend", systemImage: "dollarsign.circle")
                .font(.headline)

            Text("This tracks pay-per-token **API** cost (your automations, reports, the article writer) — separate from the Claude Code subscription gauge in the menu bar.")
                .font(.callout)
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 6) {
                Text("To enable:").font(.subheadline).bold()
                Text("1. Console → Settings → Organization (free; the Cost API is unavailable on individual accounts)")
                Text("2. Console → Settings → Admin keys → create a key (starts with sk-ant-admin)")
                Text("3. Paste it below. For per-automation breakdown, put each project in its own Workspace.")
            }
            .font(.callout)
            .foregroundColor(.secondary)

            SecureField("sk-ant-admin-…", text: $key)
                .textFieldStyle(.roundedBorder)
                .frame(maxWidth: 420)

            HStack {
                Button("Save & Load") {
                    do {
                        try AdminKeyStorage.shared.save(key)
                        saveError = nil
                        Task { await state.load() }
                    } catch {
                        saveError = error.localizedDescription
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(key.trimmingCharacters(in: .whitespaces).isEmpty)

                Link("Open Console", destination: URL(string: "https://console.anthropic.com/settings/admin-keys")!)
                    .font(.callout)
            }

            if let e = saveError {
                Text(e).font(.caption).foregroundColor(.red)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
