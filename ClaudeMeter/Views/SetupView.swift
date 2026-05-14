import SwiftUI
import AppKit

/// Setup view for first-time token configuration
struct SetupView: View {

    @EnvironmentObject var appState: AppState
    @State private var tokenInput: String = ""
    @State private var showingError: Bool = false
    @State private var errorMessage: String = ""
    @State private var commandCopied: Bool = false

    // Command that extracts token and copies to clipboard
    private let extractCommand = """
    security find-generic-password -s "Claude Code-credentials" -w | python3 -c "import sys,json; print(json.load(sys.stdin)['claudeAiOauth']['accessToken'])" | tr -d '\\n' | pbcopy && echo "✅ Token copied to clipboard!"
    """

    var body: some View {
        VStack(spacing: 16) {
            // Header
            Image(systemName: "key.fill")
                .font(.system(size: 40))
                .foregroundColor(.accentColor)

            Text("Setup Required")
                .font(.headline)

            Text("ClaudeMeter needs your Claude Code OAuth token to display usage data.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Divider()

            // Step 1: Get Token
            VStack(alignment: .leading, spacing: 8) {
                Label("Step 1: Get your token", systemImage: "1.circle.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Button {
                    copyCommandAndOpenTerminal()
                } label: {
                    HStack {
                        Image(systemName: commandCopied ? "checkmark.circle.fill" : "terminal.fill")
                        Text(commandCopied ? "Command Copied! Open Terminal" : "Get My Token")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Text("Opens Terminal with command copied. Paste (⌘V) and press Enter.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }

            // Step 2: Paste Token
            VStack(alignment: .leading, spacing: 8) {
                Label("Step 2: Paste your token", systemImage: "2.circle.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)

                HStack {
                    SecureField("Paste token here...", text: $tokenInput)
                        .textFieldStyle(.roundedBorder)

                    Button {
                        pasteFromClipboard()
                    } label: {
                        Image(systemName: "doc.on.clipboard")
                    }
                    .buttonStyle(.bordered)
                    .help("Paste from clipboard")
                }

                Button {
                    saveToken()
                } label: {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Save Token")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .disabled(tokenInput.isEmpty)
            }

            if showingError {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }

            Spacer()

            // Help link
            Link(destination: URL(string: "https://github.com/bnbliss/ClaudeMeter")!) {
                Label("Need help?", systemImage: "questionmark.circle")
                    .font(.caption)
            }
        }
        .padding(16)
        .frame(width: 300, height: 420)
    }

    private func copyCommandAndOpenTerminal() {
        // Copy command to clipboard
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(extractCommand, forType: .string)

        commandCopied = true

        // Open Terminal
        if let terminalURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Terminal") {
            NSWorkspace.shared.openApplication(at: terminalURL, configuration: NSWorkspace.OpenConfiguration())
        }

        // Reset the copied state after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            commandCopied = false
        }
    }

    private func pasteFromClipboard() {
        if let clipboardString = NSPasteboard.general.string(forType: .string) {
            tokenInput = clipboardString.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func saveToken() {
        // Validate token format (should be a long string starting with specific prefix or just alphanumeric)
        let trimmedToken = tokenInput.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedToken.isEmpty else {
            showError("Please enter a token")
            return
        }

        guard trimmedToken.count > 50 else {
            showError("Token appears too short. Please try again.")
            return
        }

        // Save to app's Keychain
        do {
            try TokenStorage.shared.saveToken(trimmedToken)
            appState.completeSetup(withToken: trimmedToken)
        } catch {
            showError("Failed to save token: \(error.localizedDescription)")
        }
    }

    private func showError(_ message: String) {
        errorMessage = message
        showingError = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            showingError = false
        }
    }
}

#Preview {
    SetupView()
        .environmentObject(AppState.shared)
}
