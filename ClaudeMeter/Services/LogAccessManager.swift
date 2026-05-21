import Foundation
import AppKit

/// Manages sandbox-compliant, persistent read access to the user's `~/.claude`
/// folder via a security-scoped bookmark.
///
/// App Store apps run sandboxed and cannot read arbitrary home-directory paths.
/// The user grants access once through a folder picker; we persist a
/// security-scoped bookmark so access survives relaunches. The folder is read
/// only — nothing is written to it and nothing leaves the device.
@MainActor
final class LogAccessManager: ObservableObject {

    static let shared = LogAccessManager()

    private let bookmarkKey = "claudeFolderBookmark"

    /// The granted root folder (typically `~/.claude`), or `nil` if not yet granted.
    @Published private(set) var rootURL: URL?

    var hasAccess: Bool { rootURL != nil }

    private init() {
        resolveBookmark()
    }

    /// Default location of the Claude Code data folder.
    static var defaultClaudeDirectory: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude", isDirectory: true)
    }

    /// Presents a folder picker so the user can grant access to their `.claude` folder.
    /// - Returns: `true` if access was granted and persisted.
    @discardableResult
    func requestAccess() -> Bool {
        NSApp.activate(ignoringOtherApps: true)

        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = "Grant Access"
        panel.message = "Select your \u{201C}.claude\u{201D} folder so ClaudeMeter can read your local usage history. It is read only and never leaves your Mac."

        // Pre-navigate into ~/.claude when it exists; clicking Open then selects it.
        let claudeDir = Self.defaultClaudeDirectory
        if FileManager.default.fileExists(atPath: claudeDir.path) {
            panel.directoryURL = claudeDir
        } else {
            panel.directoryURL = FileManager.default.homeDirectoryForCurrentUser
        }

        guard panel.runModal() == .OK, let url = panel.url else { return false }
        return store(url: normalize(url))
    }

    /// Forgets the granted folder, returning the app to the access-gate state.
    func revokeAccess() {
        UserDefaults.standard.removeObject(forKey: bookmarkKey)
        rootURL = nil
    }

    // MARK: - Bookmark persistence

    @discardableResult
    private func store(url: URL) -> Bool {
        do {
            let data = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            UserDefaults.standard.set(data, forKey: bookmarkKey)
            rootURL = url
            return true
        } catch {
            return false
        }
    }

    private func resolveBookmark() {
        guard let data = UserDefaults.standard.data(forKey: bookmarkKey) else { return }
        var isStale = false
        do {
            let url = try URL(
                resolvingBookmarkData: data,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            rootURL = url
            if isStale { store(url: url) }
        } catch {
            rootURL = nil
        }
    }

    /// Normalizes a user selection so the root always sits at `.claude`.
    /// Accepts the user choosing `.claude` itself or its `projects` subfolder.
    private func normalize(_ url: URL) -> URL {
        if url.lastPathComponent == "projects" {
            return url.deletingLastPathComponent()
        }
        return url
    }
}
