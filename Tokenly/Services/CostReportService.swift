import Foundation

enum CostAPIError: Error, LocalizedError {
    case noAdminKey
    case http(Int, String?)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .noAdminKey:
            return "No Admin API key set. Add one in the dashboard (Console → Settings → Admin keys; key starts with sk-ant-admin)."
        case .http(let code, let msg):
            if code == 401 || code == 403 {
                return "Admin key rejected (HTTP \(code)). The Cost API needs an organization admin key, and is unavailable on individual accounts."
            }
            return "Cost API HTTP \(code): \(msg ?? "request failed")"
        case .invalidResponse:
            return "Could not parse the Cost API response."
        }
    }
}

/// Calls the Anthropic Usage & Cost Admin API and aggregates spend.
/// Docs: https://platform.claude.com/docs/en/api/usage-cost-api
final class CostReportService {

    static let shared = CostReportService()

    private let base = "https://api.anthropic.com/v1/organizations"
    private let version = "2023-06-01"

    private func adminKey() throws -> String {
        do { return try AdminKeyStorage.shared.read() }
        catch { throw CostAPIError.noAdminKey }
    }

    private func request(_ url: URL, key: String) -> URLRequest {
        var r = URLRequest(url: url)
        r.httpMethod = "GET"
        r.setValue(version, forHTTPHeaderField: "anthropic-version")
        r.setValue(key, forHTTPHeaderField: "x-api-key")
        r.setValue("Tokenly/1.0", forHTTPHeaderField: "User-Agent")
        r.timeoutInterval = 30
        return r
    }

    private static func iso(_ d: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f.string(from: d)
    }

    // MARK: - Cost report (USD)

    /// Fetches daily cost grouped by workspace + description, then returns spend
    /// aggregated two ways: by automation (workspace) and by model — both sorted
    /// most-expensive first — plus the grand total.
    func fetchSpend(from start: Date, to end: Date) async throws
        -> (byAutomation: [SpendGroup], byModel: [SpendGroup], total: Double) {

        let key = try adminKey()
        var results: [CostResult] = []
        var page: String? = nil

        repeat {
            var comps = URLComponents(string: "\(base)/cost_report")!
            var items = [
                URLQueryItem(name: "starting_at", value: Self.iso(start)),
                URLQueryItem(name: "ending_at", value: Self.iso(end)),
                URLQueryItem(name: "group_by[]", value: "workspace_id"),
                URLQueryItem(name: "group_by[]", value: "description"),
            ]
            if let p = page { items.append(URLQueryItem(name: "page", value: p)) }
            comps.queryItems = items

            let (data, resp) = try await URLSession.shared.data(for: request(comps.url!, key: key))
            guard let http = resp as? HTTPURLResponse else { throw CostAPIError.invalidResponse }
            guard http.statusCode == 200 else {
                throw CostAPIError.http(http.statusCode, String(data: data, encoding: .utf8))
            }
            guard let decoded = try? JSONDecoder().decode(CostReportResponse.self, from: data) else {
                throw CostAPIError.invalidResponse
            }
            results.append(contentsOf: decoded.data.flatMap { $0.results })
            page = (decoded.hasMore == true) ? decoded.nextPage : nil
        } while page != nil

        // Aggregate by workspace
        var ws: [String: Double] = [:]
        for r in results { ws[r.workspaceId ?? "default", default: 0] += r.dollars }
        let byAutomation = ws.map { SpendGroup(id: $0.key, label: WorkspaceNaming.name(for: $0.key == "default" ? nil : $0.key), amount: $0.value) }
            .filter { $0.amount > 0 }
            .sorted { $0.amount > $1.amount }

        // Aggregate by model (parsed from description when present)
        var md: [String: Double] = [:]
        for r in results {
            let m = r.model ?? Self.modelFromDescription(r.description) ?? "other"
            md[m, default: 0] += r.dollars
        }
        let byModel = md.map { SpendGroup(id: $0.key, label: Self.prettyModel($0.key), amount: $0.value) }
            .filter { $0.amount > 0 }
            .sorted { $0.amount > $1.amount }

        let total = results.reduce(0) { $0 + $1.dollars }
        return (byAutomation, byModel, total)
    }

    // MARK: - Spend by automation (per API key)

    /// Maps API-key id → friendly name (the names you set in the Console, e.g.
    /// "Pharoah", "pin studio"). Used to label per-automation spend.
    func fetchAPIKeyNames() async throws -> [String: String] {
        let key = try adminKey()
        var comps = URLComponents(string: "\(base)/api_keys")!
        comps.queryItems = [URLQueryItem(name: "limit", value: "100")]
        let (data, resp) = try await URLSession.shared.data(for: request(comps.url!, key: key))
        guard let http = resp as? HTTPURLResponse else { throw CostAPIError.invalidResponse }
        guard http.statusCode == 200 else { throw CostAPIError.http(http.statusCode, String(data: data, encoding: .utf8)) }
        guard let decoded = try? JSONDecoder().decode(APIKeyListResponse.self, from: data) else { throw CostAPIError.invalidResponse }
        var map: [String: String] = [:]
        for k in decoded.data { map[k.id] = k.name ?? k.id }
        return map
    }

    /// Per-automation spend AND per-key cache-efficiency insights in a single
    /// pass over the Usage API. Spend is estimated from tokens × price table
    /// grouped by api_key_id; cache insights surface where uncached input is
    /// dominating spend so the user can add cache_control to the right prompts.
    func fetchUsageAnalytics(from start: Date, to end: Date) async throws
        -> (byAPIKey: [SpendGroup], cacheInsights: [CacheInsight], cacheSummary: CacheSummary) {

        let key = try adminKey()
        let names = (try? await fetchAPIKeyNames()) ?? [:]

        struct KeyAccumulator {
            var spend: Double = 0
            var uncachedTokens: Int = 0
            var cacheReadTokens: Int = 0
            var cacheWriteTokens: Int = 0
            var uncachedCost: Double = 0
            var ceilingSavings: Double = 0
            var inputTokensByModel: [String: Int] = [:]
        }
        var acc: [String: KeyAccumulator] = [:]
        var page: String? = nil

        repeat {
            var comps = URLComponents(string: "\(base)/usage_report/messages")!
            var items = [
                URLQueryItem(name: "starting_at", value: Self.iso(start)),
                URLQueryItem(name: "ending_at", value: Self.iso(end)),
                URLQueryItem(name: "bucket_width", value: "1d"),
                URLQueryItem(name: "limit", value: "31"),
                URLQueryItem(name: "group_by[]", value: "api_key_id"),
                URLQueryItem(name: "group_by[]", value: "model"),
            ]
            if let p = page { items.append(URLQueryItem(name: "page", value: p)) }
            comps.queryItems = items

            let (data, resp) = try await URLSession.shared.data(for: request(comps.url!, key: key))
            guard let http = resp as? HTTPURLResponse else { throw CostAPIError.invalidResponse }
            guard http.statusCode == 200 else {
                throw CostAPIError.http(http.statusCode, String(data: data, encoding: .utf8))
            }
            guard let decoded = try? JSONDecoder().decode(UsageReportResponse.self, from: data) else {
                throw CostAPIError.invalidResponse
            }
            for bucket in decoded.data {
                for r in bucket.results {
                    let keyId = r.apiKeyId ?? "unattributed"
                    let model = r.model ?? ""
                    let uncached = r.uncachedInputTokens ?? 0
                    let cacheRead = r.cacheReadInputTokens ?? 0
                    let cacheWrite = r.cacheCreationInputTokens

                    let cost = Pricing.estimatedCost(
                        model: model,
                        inputTokens: uncached,
                        outputTokens: r.outputTokens ?? 0,
                        cacheReadTokens: cacheRead,
                        cacheWriteTokens: cacheWrite)

                    let price = Pricing.price(for: model)
                    let perMTok = 1_000_000.0
                    let uncachedCost = price.map { Double(uncached) / perMTok * $0.input } ?? 0
                    // Ceiling: if every uncached token had been served from cache instead.
                    // Honest upper bound; real savings depend on which prompts are reusable.
                    let ceiling = price.map { Double(uncached) / perMTok * ($0.input - $0.cacheRead) } ?? 0

                    var entry = acc[keyId] ?? KeyAccumulator()
                    entry.spend += cost
                    entry.uncachedTokens += uncached
                    entry.cacheReadTokens += cacheRead
                    entry.cacheWriteTokens += cacheWrite
                    entry.uncachedCost += uncachedCost
                    entry.ceilingSavings += ceiling
                    entry.inputTokensByModel[model, default: 0] += uncached + cacheRead + cacheWrite
                    acc[keyId] = entry
                }
            }
            page = (decoded.hasMore == true) ? decoded.nextPage : nil
        } while page != nil

        let byAPIKey = acc.map { (keyId, entry) in
            SpendGroup(id: keyId,
                       label: names[keyId] ?? (keyId == "unattributed" ? "Unattributed (Console / no key)" : keyId),
                       amount: entry.spend)
        }
        .filter { $0.amount > 0.0005 }
        .sorted { $0.amount > $1.amount }

        let insights = acc.compactMap { (keyId, entry) -> CacheInsight? in
            let inputTotal = entry.uncachedTokens + entry.cacheReadTokens + entry.cacheWriteTokens
            guard inputTotal > 0 else { return nil }
            let dominant = entry.inputTokensByModel.max { $0.value < $1.value }?.key ?? ""
            let hit = Double(entry.cacheReadTokens) / Double(inputTotal)
            return CacheInsight(
                id: keyId,
                label: names[keyId] ?? (keyId == "unattributed" ? "Unattributed (Console / no key)" : keyId),
                dominantModel: Self.prettyModel(dominant),
                hitRatio: hit,
                inputTokens: inputTotal,
                uncachedInputCost: entry.uncachedCost,
                ceilingSavings: entry.ceilingSavings
            )
        }
        .sorted { $0.ceilingSavings > $1.ceilingSavings }

        var summary = CacheSummary()
        for (_, e) in acc {
            summary.totalInputTokens += e.uncachedTokens + e.cacheReadTokens + e.cacheWriteTokens
            summary.totalCacheReadTokens += e.cacheReadTokens
            summary.totalCacheWriteTokens += e.cacheWriteTokens
            summary.totalUncachedCost += e.uncachedCost
            summary.totalCeilingSavings += e.ceilingSavings
        }

        return (byAPIKey, insights, summary)
    }

    // MARK: - Helpers

    private struct APIKeyListResponse: Decodable { let data: [APIKeyInfo] }
    private struct APIKeyInfo: Decodable {
        let id: String
        let name: String?
    }

    private static func modelFromDescription(_ desc: String?) -> String? {
        guard let d = desc else { return nil }
        // Descriptions look like "claude-sonnet-4-6 … input tokens" — grab the model token.
        return d.split(separator: " ").first { $0.hasPrefix("claude-") }.map(String.init)
    }

    private static func prettyModel(_ id: String) -> String {
        if id.hasPrefix("claude-opus-4") { return "Opus 4.x" }
        if id.hasPrefix("claude-sonnet-4") { return "Sonnet 4.x" }
        if id.hasPrefix("claude-haiku-4") { return "Haiku 4.5" }
        if id.hasPrefix("claude-haiku-3") { return "Haiku 3.5" }
        return id
    }
}
