import Foundation
import Security

/// Manages token storage in the app's own Keychain (sandboxed)
class TokenStorage {

    static let shared = TokenStorage()

    private let serviceName = "com.bnbliss.claudemeter"
    private let accountName = "oauth-token"

    /// Save token to app's Keychain
    func saveToken(_ token: String) throws {
        // Delete existing item first
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName
        ]
        SecItemDelete(deleteQuery as CFDictionary)

        // Add new item
        guard let tokenData = token.data(using: .utf8) else {
            throw TokenStorageError.invalidToken
        }

        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName,
            kSecValueData as String: tokenData,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw TokenStorageError.saveFailed(status)
        }
    }

    /// Read token from app's Keychain
    func readToken() throws -> String {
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
            if status == errSecItemNotFound {
                throw TokenStorageError.notFound
            }
            throw TokenStorageError.readFailed(status)
        }

        guard let data = result as? Data,
              let token = String(data: data, encoding: .utf8) else {
            throw TokenStorageError.invalidData
        }

        return token
    }

    /// Check if token exists
    func hasToken() -> Bool {
        do {
            _ = try readToken()
            return true
        } catch {
            return false
        }
    }

    /// Delete stored token
    func deleteToken() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: accountName
        ]
        SecItemDelete(query as CFDictionary)
    }
}

enum TokenStorageError: Error, LocalizedError {
    case invalidToken
    case saveFailed(OSStatus)
    case readFailed(OSStatus)
    case notFound
    case invalidData

    var errorDescription: String? {
        switch self {
        case .invalidToken:
            return "Invalid token format"
        case .saveFailed(let status):
            return "Failed to save token (error \(status))"
        case .readFailed(let status):
            return "Failed to read token (error \(status))"
        case .notFound:
            return "No token found"
        case .invalidData:
            return "Token data is corrupted"
        }
    }
}
