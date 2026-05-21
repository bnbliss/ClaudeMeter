import SwiftUI

/// First-run gate: asks the user to grant read access to their `~/.claude` folder.
/// The app is fully local — no tokens, no API keys, no network.
struct SetupView: View {

    @EnvironmentObject var appState: AppState

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.shield")
                .font(.system(size: 40))
                .foregroundColor(.accentColor)

            Text("Welcome to TokenMeter")
                .font(.headline)

            Text("TokenMeter reads your local Claude Code logs in \u{201C}~/.claude\u{201D} to show your usage and its API-equivalent value. Nothing leaves your Mac — macOS just needs your permission to read that folder.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Button {
                appState.grantAccess()
            } label: {
                Text("Select \u{201C}.claude\u{201D} Folder…")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Button("Explore with sample data") {
                appState.enableDemoMode()
            }
            .buttonStyle(.link)
            .font(.caption)

            Spacer()

            Text("Not affiliated with, or endorsed by, Anthropic.")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(16)
        .frame(width: 300, height: 340)
    }
}

#Preview {
    SetupView()
        .environmentObject(AppState.shared)
}
