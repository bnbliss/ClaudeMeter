import Foundation

/// Parses Claude Code session logs (`*.jsonl`) into `UsageEntry` values.
///
/// Parsing runs off the main thread (the type is an `actor`). Results are cached
/// per file by size and modification time, so only new or changed logs are
/// re-read on subsequent loads.
actor UsageLogParser {

    static let shared = UsageLogParser()

    private let cache = UsageCache()

    /// Reads every usage entry under `rootURL`, de-duplicated across files.
    /// `progress` is called as files are processed, with (filesDone, filesTotal).
    func loadEntries(rootURL: URL, progress: ((Int, Int) -> Void)? = nil) throws -> [UsageEntry] {
        let didStart = rootURL.startAccessingSecurityScopedResource()
        defer { if didStart { rootURL.stopAccessingSecurityScopedResource() } }

        let files = jsonlFiles(under: rootURL)
        let total = files.count
        progress?(0, total)
        var all: [UsageEntry] = []
        var seen = Set<String>()
        var freshRecords: [String: UsageCache.FileRecord] = [:]

        for (index, file) in files.enumerated() {
            let attrs = try? FileManager.default.attributesOfItem(atPath: file.path)
            let size = (attrs?[.size] as? Int) ?? 0
            let mtime = (attrs?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0

            let entries: [UsageEntry]
            if let cached = cache.record(for: file.path),
               cached.size == size, Int(cached.mtime) == Int(mtime) {
                entries = cached.entries
            } else {
                entries = parseFile(file)
            }
            freshRecords[file.path] = UsageCache.FileRecord(size: size, mtime: mtime, entries: entries)

            for e in entries {
                let key = e.messageId ?? "\(e.sessionId)|\(e.timestamp.timeIntervalSince1970)|\(e.outputTokens)|\(e.inputTokens)"
                if seen.insert(key).inserted {
                    all.append(e)
                }
            }

            if (index + 1) % 5 == 0 || index + 1 == total {
                progress?(index + 1, total)
            }
        }

        cache.replace(with: freshRecords)
        cache.persist()
        return all
    }

    // MARK: - File discovery

    private func jsonlFiles(under root: URL) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }

        var files: [URL] = []
        for case let url as URL in enumerator where url.pathExtension == "jsonl" {
            files.append(url)
        }
        return files
    }

    // MARK: - Line parsing

    private func parseFile(_ url: URL) -> [UsageEntry] {
        guard let contents = try? String(contentsOf: url, encoding: .utf8) else { return [] }

        var entries: [UsageEntry] = []
        let decoder = JSONDecoder()

        contents.enumerateLines { line, _ in
            // Cheap pre-filter before the full JSON decode.
            guard line.contains("\"usage\""), line.contains("\"assistant\"") else { return }
            guard let data = line.data(using: .utf8),
                  let log = try? decoder.decode(LogLine.self, from: data) else { return }

            guard log.type == "assistant" || log.message?.role == "assistant" else { return }
            guard let message = log.message,
                  let usage = message.usage,
                  let model = message.model,
                  model != "<synthetic>" else { return }

            let entry = UsageEntry(
                timestamp: Self.parseDate(log.timestamp) ?? Date(),
                model: model,
                projectPath: log.cwd ?? "",
                gitBranch: log.gitBranch,
                sessionId: log.sessionId ?? "",
                messageId: message.id,
                inputTokens: usage.input_tokens ?? 0,
                outputTokens: usage.output_tokens ?? 0,
                cacheCreationTokens: usage.cache_creation_input_tokens ?? 0,
                cacheReadTokens: usage.cache_read_input_tokens ?? 0,
                cacheCreation5mTokens: usage.cache_creation?.ephemeral_5m_input_tokens ?? 0,
                cacheCreation1hTokens: usage.cache_creation?.ephemeral_1h_input_tokens ?? 0
            )

            // Skip rows with no billable activity (e.g. metadata-only assistant rows).
            if entry.totalTokens > 0 {
                entries.append(entry)
            }
        }

        return entries
    }

    // MARK: - Date parsing

    private static let isoFractional: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let iso: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static func parseDate(_ string: String?) -> Date? {
        guard let string else { return nil }
        return isoFractional.date(from: string) ?? iso.date(from: string)
    }
}

// MARK: - Log line shape

/// Minimal decodable mirror of the fields ClaudeMeter reads from a log line.
private struct LogLine: Decodable {
    let type: String?
    let timestamp: String?
    let cwd: String?
    let gitBranch: String?
    let sessionId: String?
    let message: Message?

    struct Message: Decodable {
        let id: String?
        let model: String?
        let role: String?
        let usage: Usage?
    }

    struct Usage: Decodable {
        let input_tokens: Int?
        let output_tokens: Int?
        let cache_creation_input_tokens: Int?
        let cache_read_input_tokens: Int?
        let cache_creation: CacheCreation?
    }

    struct CacheCreation: Decodable {
        let ephemeral_5m_input_tokens: Int?
        let ephemeral_1h_input_tokens: Int?
    }
}

// MARK: - Incremental cache

/// On-disk cache of parsed entries keyed by file path, invalidated by size + mtime.
/// Lives in the app's sandbox container; safe to delete at any time.
final class UsageCache {

    struct FileRecord: Codable {
        let size: Int
        let mtime: TimeInterval
        let entries: [UsageEntry]
    }

    private var records: [String: FileRecord]
    private let fileURL: URL?

    init() {
        fileURL = Self.cacheURL()
        if let url = fileURL,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: FileRecord].self, from: data) {
            records = decoded
        } else {
            records = [:]
        }
    }

    func record(for path: String) -> FileRecord? {
        records[path]
    }

    func replace(with newRecords: [String: FileRecord]) {
        records = newRecords
    }

    func persist() {
        guard let url = fileURL,
              let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: url, options: .atomic)
    }

    private static func cacheURL() -> URL? {
        let fm = FileManager.default
        guard let support = try? fm.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        ) else { return nil }
        let dir = support.appendingPathComponent("ClaudeMeter", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("usage-cache.json")
    }
}
