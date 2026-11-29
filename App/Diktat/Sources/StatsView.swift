import Charts
import DiktatCore
import SwiftUI

struct StatsView: View {
    let dictation: Dictation
    private let store = HistoryStore(directory: Paths.history)
    // Computed once per reload, not per body pass: hovering a chart re-renders this view.
    @State private var stats = HistoryStats([])
    @State private var days: [DayStats] = []
    @State private var loadError: String?
    @State private var selectedDay: Date?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if let loadError { Text(loadError).foregroundStyle(.red) }
                HStack(alignment: .top, spacing: 12) {
                    Tile(title: "Diktování", value: "\(stats.count)", caption: duration(stats.totalDuration) + " zvuku")
                    Tile(title: "Ověřeno", value: "\(stats.verifiedCount) z \(stats.count)",
                         caption: duration(stats.verifiedDuration) + " k tréninku (cíl 5 h)")
                    Tile(title: "Chybovost modelu (WER)", value: percent(stats.errors.rate),
                         caption: stats.errors.referenceWords > 0
                            ? errorsText(stats.errors)
                            : "Ověř pár nahrávek a ukáže se.")
                }
                Text("Chybovost se počítá jen z ověřených nahrávek: porovnává přepis modelu (před slovníkem) s tvým opraveným textem po slovech, bez ohledu na velká písmena a interpunkci.")
                    .font(.callout).foregroundStyle(.secondary)

                if days.isEmpty {
                    Text("Zatím žádná data.").foregroundStyle(.secondary)
                } else {
                    chartSection("Diktování za den") {
                        Chart(days, id: \.day) { d in
                            BarMark(x: .value("Den", d.day, unit: .day), y: .value("Diktování", d.count))
                                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                                .foregroundStyle(Color.accentColor)
                            if let selectedDay, Calendar.current.isDate(selectedDay, inSameDayAs: d.day) {
                                RuleMark(x: .value("Den", d.day, unit: .day))
                                    .foregroundStyle(.secondary.opacity(0.3))
                                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                                        callout(d.day, "\(d.count) diktování")
                                    }
                            }
                        }
                        .chartXSelection(value: $selectedDay)
                    }
                    let measured = days.filter { $0.errors.rate != nil }
                    chartSection("Chybovost modelu podle dne") {
                        if measured.isEmpty {
                            Text("Zatím žádné ověřené nahrávky.").foregroundStyle(.secondary)
                        } else {
                            Chart(measured, id: \.day) { d in
                                let rate = d.errors.rate ?? 0
                                LineMark(x: .value("Den", d.day, unit: .day), y: .value("WER", rate))
                                    .lineStyle(StrokeStyle(lineWidth: 2))
                                    .foregroundStyle(Color.accentColor)
                                PointMark(x: .value("Den", d.day, unit: .day), y: .value("WER", rate))
                                    .symbolSize(64)
                                    .foregroundStyle(Color.accentColor)
                                if let selectedDay, Calendar.current.isDate(selectedDay, inSameDayAs: d.day) {
                                    RuleMark(x: .value("Den", d.day, unit: .day))
                                        .foregroundStyle(.secondary.opacity(0.3))
                                        .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                                            callout(d.day, "\(percent(d.errors.rate)) · \(errorsText(d.errors))")
                                        }
                                }
                            }
                            .chartYAxis { AxisMarks { v in
                                AxisGridLine().foregroundStyle(.secondary.opacity(0.2))
                                AxisValueLabel { if let x = v.as(Double.self) { Text(percent(x)) } }
                            } }
                            .chartYScale(domain: 0...max(0.1, (measured.compactMap(\.errors.rate).max() ?? 0) * 1.2))
                            .chartXSelection(value: $selectedDay)
                        }
                    }
                }
            }
            .padding(20)
        }
        .onAppear(perform: reload)
        .onChange(of: dictation.historyRevision) { reload() }
    }

    private func reload() {
        do {
            let recordings = try store.load()
            stats = HistoryStats(recordings)
            days = dailyStats(recordings)
            loadError = nil
        } catch {
            loadError = "Historii nejde načíst: \(error.localizedDescription)"
        }
    }

    private func chartSection(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            content().frame(height: 180)
        }
    }

    private func callout(_ day: Date, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(day.formatted(date: .abbreviated, time: .omitted)).font(.caption).foregroundStyle(.secondary)
            Text(text).font(.callout.monospacedDigit())
        }
        .padding(6)
        .background(.background, in: RoundedRectangle(cornerRadius: 6))
        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.separator))
    }

    private func errorsText(_ e: WordErrors) -> String {
        czechCount(e.errors, "chyba", "chyby", "chyb") + " na " + czechCount(e.referenceWords, "slovo", "slova", "slov")
    }

    private func percent(_ rate: Double?) -> String {
        rate.map { $0.formatted(.percent.precision(.fractionLength(1))) } ?? "–"
    }

    private func duration(_ seconds: TimeInterval) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes, .seconds], width: .abbreviated, maximumUnitCount: 2))
    }
}

private struct Tile: View {
    let title: String
    let value: String
    let caption: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.callout).foregroundStyle(.secondary)
            Text(value).font(.title.weight(.semibold).monospacedDigit())
            Text(caption).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }
}
