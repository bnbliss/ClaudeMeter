import Foundation
import Security

/// Stores the Anthropic Admin API key (sk-ant-admin…) in the app's Keychain.
/// This is separate from the Claude Code OAuth token used by the menu-bar gauge —
/// the Cost/Usage Admin API requires an org admin key, created at
/// console.anthropic.com → Settings → Admin keys.
final class AdminKeyStorage {

    static let shared = AdminKeyStorage()

    private let serviceName = "com.bnbliss.claudemeter"
    private let accountName = "anthropic-admin-key"

    func save(_ key: String) throws {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        let delete: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName
        ]
        SecItemDelete(delete as CFDictionary)

        guard let data = trimmed.data(using: .utf8) else { throw TokenStorageError.invalidToken }
        let add: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else { throw TokenStorageError.saveFailed(status) }
    }

    func read() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else {
            throw status == errSecItemNotFound ? TokenStorageError.notFound : TokenStorageError.readFailed(status)
        }
        guard let data = result as? Data, let key = String(data: data, encoding: .utf8) else {
            throw TokenStorageError.invalidData
        }
        return key
    }

    func has() -> Bool { (try? read()) != nil }

    func delete() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName
        ]
        SecItemDelete(query as CFDictionary)
    }
}
