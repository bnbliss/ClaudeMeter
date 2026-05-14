import Foundation
import Security

enum KeychainError: Error, LocalizedError {
    case itemNotFound
    case unexpectedData
    case unhandledError(status: OSStatus)
    case permissionDenied
    case parseError(String)

    var errorDescription: String? {
        switch self {
        case .itemNotFound:
            return "Claude Code credentials not found. Please log in to Claude Code first."
        case .unexpectedData:
            return "Could not parse credentials data"
        case .unhandledError(let status):
            return "Keychain error: \(status)"
        case .permissionDenied:
            return "Permission denied to access Keychain"
        case .parseError(let message):
            return "Parse error: \(message)"
        }
    }
}

/// Service for reading Claude Code OAuth token from macOS Keychain
class KeychainService {

    static let shared = KeychainService()

    private let serviceName = "Claude Code-credentials"

    /// Reads OAuth access token from Claude Code's keychain entry
    func readOAuthToken() throws -> String {
        let credentials = try readCredentials()
        return credentials.claudeAiOauth.accessToken
    }

    /// Gets full credentials including subscription type
    func readCredentials() throws -> TokenCredentials {
        // Try Security framework first
        if let jsonString = try? readUsingSecurityFramework() {
            return try parseCredentials(from: jsonString)
        }

        // Fallback to security CLI
        let jsonString = try readUsingSecurityCLI()
        return try parseCredentials(from: jsonString)
    }

    private func readUsingSecurityFramework() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess else {
            if status == errSecItemNotFound {
                throw KeychainError.itemNotFound
            }
            throw KeychainError.unhandledError(status: status)
        }

        guard let data = result as? Data,
              let jsonString = String(data: data, encoding: .utf8) else {
            throw KeychainError.unexpectedData
        }

        return jsonString
    }

    private func readUsingSecurityCLI() throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = [
            "find-generic-password",
            "-s", serviceName,
            "-w"
        ]

        let pipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = pipe
        process.standardError = errorPipe

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            throw KeychainError.unhandledError(status: -1)
        }

        guard process.terminationStatus == 0 else {
            throw KeychainError.itemNotFound
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let jsonString = String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) else {
            throw KeychainError.unexpectedData
        }

        return jsonString
    }

    private func parseCredentials(from jsonString: String) throws -> TokenCredentials {
        guard let data = jsonString.data(using: .utf8) else {
            throw KeychainError.unexpectedData
        }

        do {
            let credentials = try JSONDecoder().decode(TokenCredentials.self, from: data)
            return credentials
        } catch {
            throw KeychainError.parseError(error.localizedDescription)
        }
    }
}
