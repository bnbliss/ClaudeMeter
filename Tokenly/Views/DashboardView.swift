import SwiftUI

/// The full window opened from the menu bar's "Open Dashboard…".
/// Shows API spend by automation (most expensive first) and by model.
struct DashboardView: View {
    @StateObject private var state = CostDashboardState()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            content
        }
        .frame(minWidth: 560, minHeight: 480)
        .task { await state.load() }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "chart.bar.xaxis").font(.title2).foregroundColor(.accentColor)
            VStack(alignment: .leading, spacing: 1) {
                Text("API Cost").font(.headline)
                if let t = state.lastLoaded {
                    Text("Updated \(TimeFormatter.relativeTime(from: t))")
                        .font(.caption2).foregroundColor(.secondary)
                }
            }
            Spacer()
            if state.hasAdminKey {
                Picker("", selection: $state.range) {
                    ForEach(CostDashboardState.Range.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 300)
                .onChange(of: state.range) { Task { await state.load() } }

                Button { Task { await state.load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .disabled(state.isLoading)
            }
        }
        .padding(12)
    }

    // MARK: Content

    @ViewBuilder private var content: some View {
        if !state.hasAdminKey {
            AdminKeySetupView(state: state)
        } else if state.isLoading && state.byAutomation.isEmpty {
            VStack { Spacer(); ProgressView("Loading spend…"); Spacer() }
                .frame(maxWidth: .infinity)
        } else if let e = state.error {
            errorView(e)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    totalCard
                    SpendSection(title: "Spend by automation", subtitle: "by API key · est. · most expensive first",
                                 groups: state.byAutomation, renamable: false)
                    CacheAdvisorSection(insights: state.cacheInsights, summary: state.cacheSummary)
                    SpendSection(title: "Spend by model", subtitle: "billed",
                                 groups: state.byModel, renamable: false)
                }
                .padding(16)
            }
        }
    }

    private var totalCard: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Total — \(state.range.rawValue)").font(.caption).foregroundColor(.secondary)
                Text(state.total, format: .currency(code: "USD")).font(.system(size: 30, weight: .semibold, design: .rounded))
            }
            Spacer()
        }
        .padding(16)
        .background(Color.accentColor.opacity(0.08))
        .cornerRadius(10)
    }

    private func errorView(_ msg: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle").font(.title).foregroundColor(.orange)
            Text(msg).font(.callout).foregroundColor(.secondary)
                .multilineTextAlignment(.center).frame(maxWidth: 440)
            HStack {
                Button("Retry") { Task { await state.load() } }
                Button("Change Admin Key") { AdminKeyStorage.shared.delete(); state.refreshKeyState() }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(24)
    }
}

// MARK: - Sections & rows

private struct SpendSection: View {
    let title: String
    let subtitle: String?
    let groups: [SpendGroup]
    let renamable: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(title).font(.headline)
                if let s = subtitle { Text(s).font(.caption).foregroundColor(.secondary) }
            }
            if groups.isEmpty {
                Text("No spend in this period.").font(.callout).foregroundColor(.secondary)
            } else {
                let maxAmount = groups.map(\.amount).max() ?? 1
                ForEach(groups) { g in
                    SpendRow(group: g, fraction: maxAmount > 0 ? g.amount / maxAmount : 0, renamable: renamable)
                }
            }
        }
    }
}

private struct SpendRow: View {
    let group: SpendGroup
    let fraction: Double
    let renamable: Bool
    @State private var editedName: String = ""
    @State private var editing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                if editing {
                    TextField("name", text: $editedName, onCommit: commit)
                        .textFieldStyle(.roundedBorder).frame(maxWidth: 240)
                    Button("Save", action: commit).font(.caption)
                } else {
                    Text(group.label).font(.callout).fontWeight(.medium)
                    if renamable {
                        Button { editedName = group.label; editing = true } label: {
                            Image(systemName: "pencil").font(.caption2)
                        }
                        .buttonStyle(.borderless).foregroundColor(.secondary)
                    }
                }
                Spacer()
                Text(group.amount, format: .currency(code: "USD"))
                    .font(.callout).monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.12)).frame(height: 6)
                    Capsule().fill(Color.accentColor)
                        .frame(width: max(2, geo.size.width * fraction), height: 6)
                }
            }
            .frame(height: 6)
        }
    }

    private func commit() {
        let trimmed = editedName.trimmingCharacters(in: .whitespaces)
        if !trimmed.isEmpty {
            let wsId = group.id == "default" ? nil : group.id
            WorkspaceNaming.set(trimmed, for: wsId)
        }
        editing = false
    }
}
