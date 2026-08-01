import SwiftUI

/// The Cache Advisor — Tokenly's differentiating feature versus every other
/// Claude-API monitor. Shows per-API-key prompt-cache efficiency so users can
/// see where they're paying full input price for tokens that could be served
/// from cache at ~10% of the cost.
struct CacheAdvisorSection: View {
    let insights: [CacheInsight]
    let summary: CacheSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header
            if insights.isEmpty {
                Text("No usage data in this range.")
                    .font(.callout).foregroundColor(.secondary)
            } else {
                summaryCard
                ForEach(insights) { CacheInsightRow(insight: $0) }
                footnote
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Image(systemName: "bolt.badge.checkmark")
                .foregroundColor(.accentColor)
            Text("Cache Advisor").font(.headline)
            Text("per API key · ranked by savings opportunity")
                .font(.caption).foregroundColor(.secondary)
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 16) {
            metric(
                label: "Cache hit ratio",
                value: percentString(summary.hitRatio),
                tint: ratioTint(summary.hitRatio)
            )
            Divider().frame(height: 32)
            metric(
                label: "Uncached input spend",
                value: currencyString(summary.totalUncachedCost),
                tint: .secondary
            )
            Divider().frame(height: 32)
            metric(
                label: "Ceiling savings",
                value: currencyString(summary.totalCeilingSavings),
                tint: summary.totalCeilingSavings > 1 ? .green : .secondary
            )
            Spacer()
        }
        .padding(12)
        .background(Color.accentColor.opacity(0.06))
        .cornerRadius(8)
    }

    private func metric(label: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundColor(.secondary)
            Text(value).font(.system(size: 17, weight: .semibold, design: .rounded)).foregroundColor(tint)
        }
    }

    private var footnote: some View {
        Text("Ceiling savings = if every uncached token had been a cache hit instead. Real savings depend on which prompt prefixes you can stabilize. Cache writes cost ~1.25× input, so a cached prefix breaks even after the second hit.")
            .font(.caption2).foregroundColor(.secondary)
            .padding(.top, 4)
    }
}

private struct CacheInsightRow: View {
    let insight: CacheInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(insight.label).font(.callout).fontWeight(.medium)
                Text("·").foregroundColor(.secondary)
                Text(insight.dominantModel).font(.caption).foregroundColor(.secondary)
                Spacer()
                tierBadge
            }

            HStack(spacing: 14) {
                inline(label: "Hit", value: percentString(insight.hitRatio), tint: ratioTint(insight.hitRatio))
                inline(label: "Uncached", value: currencyString(insight.uncachedInputCost), tint: .secondary)
                inline(label: "Could save",
                       value: currencyString(insight.ceilingSavings),
                       tint: insight.ceilingSavings > 0.5 ? .green : .secondary)
            }

            ratioBar

            Text(insight.advice)
                .font(.caption).foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .background(Color.secondary.opacity(0.05))
        .cornerRadius(8)
    }

    private var tierBadge: some View {
        let (text, color): (String, Color) = {
            switch insight.tier {
            case .noCache:      return ("No cache", .red)
            case .lowCache:     return ("Low cache", .orange)
            case .partialCache: return ("Partial", .yellow)
            case .goodCache:    return ("Optimized", .green)
            case .negligible:   return ("Low spend", .secondary)
            }
        }()
        return Text(text)
            .font(.caption2).fontWeight(.medium)
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .cornerRadius(6)
    }

    private func inline(label: String, value: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Text(label).font(.caption2).foregroundColor(.secondary)
            Text(value).font(.caption).fontWeight(.medium).foregroundColor(tint).monospacedDigit()
        }
    }

    private var ratioBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.secondary.opacity(0.12)).frame(height: 5)
                Capsule().fill(ratioTint(insight.hitRatio))
                    .frame(width: max(2, geo.size.width * insight.hitRatio), height: 5)
            }
        }
        .frame(height: 5)
    }
}

// MARK: - Shared formatters

private func percentString(_ ratio: Double) -> String {
    String(format: "%.0f%%", ratio * 100)
}

private func currencyString(_ amount: Double) -> String {
    let f = NumberFormatter()
    f.numberStyle = .currency
    f.currencyCode = "USD"
    f.maximumFractionDigits = amount < 1 ? 3 : 2
    return f.string(from: NSNumber(value: amount)) ?? "$0"
}

private func ratioTint(_ ratio: Double) -> Color {
    switch ratio {
    case ..<0.05:  return .red
    case ..<0.30:  return .orange
    case ..<0.70:  return .yellow
    default:       return .green
    }
}
