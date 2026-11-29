import DiktatCore
import SwiftUI

/// Dashboard: totals at a glance and the way into everything else.
struct OverviewView: View {
    let dictation: Dictation
    let navigation: MainNavigation
    private let store = HistoryStore(directory: Paths.history)
    @Environment(\.openSettings) private var openSettings
    @State private var stats = HistoryStats([])
    @State private var today: DayStats?
    @State private var recent: [Recording] = []
    @State private var vocabularyCount: Int?
    @State private var loadError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Přehled").font(.largeTitle.bold())
                    Text("Podrž Control, mluv a pusť. Text se vloží tam, kde píšeš.")
                        .foregroundStyle(.secondary)
                }
                if let loadError { Text(loadError).foregroundStyle(.red) }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 12) {
                        Tile(title: "Celkem použito", value: stats.count.formatted(), caption: "dnes \(today?.count ?? 0)×")
                        Tile(title: "Minut mluveno", value: minutes(stats.totalDuration), caption: "dnes \(minutes(today?.duration ?? 0)) min")
                        Tile(title: "Slov namluveno", value: stats.words.formatted(), caption: "dnes \((today?.words ?? 0).formatted())")
                    }
                    Text(summary).font(.callout).foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Co dál").font(.headline)
                    Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                        GridRow {
                            ActionCard(icon: "checkmark.seal", title: "Ověřit nahrávky",
                                       detail: pending == 0 ? "Všechno je ověřené" : czechCount(pending, "nahrávka čeká", "nahrávky čekají", "nahrávek čeká") + " na ověření") {
                                navigation.section = .verify
                            }
                            ActionCard(icon: "character.book.closed", title: "Slovník",
                                       detail: vocabularyCount.map { czechCount($0, "náhrada", "náhrady", "náhrad") } ?? "Jména, firmy, termíny") {
                                navigation.section = .vocabulary
                            }
                        }
                        GridRow {
                            ActionCard(icon: "chart.bar", title: "Statistiky",
                                       detail: stats.errors.rate.map { "Chybovost modelu \($0.formatted(.percent.precision(.fractionLength(1))))" }
                                           ?? "Chybovost a diktování po dnech") {
                                navigation.section = .stats
                            }
                            ActionCard(icon: "gearshape", title: "Nastavení", detail: "Mikrofon, ukládání historie") {
                                openSettings()
                            }
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Poslední diktování").font(.headline)
                    if recent.isEmpty {
                        Text("Zatím nic. Podrž Control a zkus to.").foregroundStyle(.secondary)
                    } else {
                        ForEach(recent) { r in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(r.date.formatted(date: .omitted, time: .shortened))
                                    .font(.callout.monospacedDigit()).foregroundStyle(.secondary)
                                    .frame(width: 48, alignment: .leading)
                                Text(r.text).lineLimit(2)
                                Spacer(minLength: 0)
                                if r.verified {
                                    Image(systemName: "checkmark.seal.fill").foregroundStyle(.green)
                                        .accessibilityLabel("ověřeno")
                                }
                            }
                            Divider()
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: 820, alignment: .leading)
        }
        .onAppear(perform: reload)
        .onChange(of: dictation.historyRevision) { reload() }
    }

    private var pending: Int { stats.count - stats.verifiedCount }

    private var summary: String {
        guard stats.totalDuration >= 1 else { return "Zatím žádná data." }
        let wpm = Int((Double(stats.words) / (stats.totalDuration / 60)).rounded())
        return "Mluvíš průměrně " + czechCount(wpm, "slovo", "slova", "slov") + " za minutu."
    }

    private func minutes(_ seconds: TimeInterval) -> String {
        (seconds / 60).formatted(.number.precision(.fractionLength(0...1)))
    }

    private func reload() {
        do {
            let recordings = try store.load()
            stats = HistoryStats(recordings)
            today = dailyStats(recordings).last { Calendar.current.isDateInToday($0.day) }
            recent = Array(recordings.prefix(5))
            loadError = nil
        } catch {
            loadError = "Historii nejde načíst: \(error.localizedDescription)"
        }
        vocabularyCount = (try? readJSONReportingBackup([VocabularyEntry].self, from: Paths.vocabulary, default: []))?
            .value.filter { !$0.from.isEmpty }.count
    }
}

private struct ActionCard: View {
    let icon: String
    let title: String
    let detail: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(detail).font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}
