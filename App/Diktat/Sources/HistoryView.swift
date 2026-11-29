import AVFoundation
import AppKit
import DiktatCore
import SwiftUI

/// Verification: listen, correct, confirm. Verified recordings are the training data.
struct HistoryView: View {
    let dictation: Dictation
    private let store = HistoryStore(directory: Paths.history)
    @State private var recordings: [Recording] = []
    @State private var selection: UUID?
    @State private var notice: (title: String, text: String)?
    @State private var showAll = false

    private var visible: [Recording] { showAll ? recordings : recordings.filter { !$0.verified } }
    private var verifiedCount: Int { recordings.count(where: \.verified) }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            // Plain HStack with a fixed list width; NavigationSplitView cannot nest inside the main window's split view.
            HStack(spacing: 0) {
                List(visible, selection: $selection) { RecordingRow(recording: $0) }
                    .overlay {
                        if recordings.isEmpty {
                            ContentUnavailableView("Zatím žádné nahrávky", systemImage: "mic",
                                                   description: Text("Podrž Control a nadiktuj něco."))
                        } else if visible.isEmpty {
                            ContentUnavailableView("Všechno je ověřené", systemImage: "checkmark.seal",
                                                   description: Text("Nová diktování se objeví tady."))
                        }
                    }
                    .frame(width: 280)
                Divider()
                Group {
                    if let recording = recordings.first(where: { $0.id == selection }) {
                        // .id resets the draft (and player) when the selection changes.
                        RecordingDetail(recording: recording, store: store, onSave: save, onDelete: delete)
                            .id(recording.id)
                    } else if !visible.isEmpty {
                        Text("Vyber nahrávku vlevo.").foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)
        }
        .toolbar {
            Picker("Zobrazit", selection: $showAll) {
                Text("Neověřené").tag(false)
                Text("Vše").tag(true)
            }
            .pickerStyle(.segmented)
            Button("Exportovat ověřené…", action: export)
        }
        .onAppear(perform: reload)
        .onChange(of: dictation.historyRevision) { reload() }
        .onChange(of: showAll) { selectFirstIfNeeded() }
        .alert(notice?.title ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
        } message: {
            Text(notice?.text ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ověřování").font(.title2.bold())
                Text("Poslechni si nahrávku, oprav chyby v textu a potvrď. Ověřené nahrávky slouží k tréninku a k výpočtu chybovosti.")
                    .font(.callout).foregroundStyle(.secondary)
                    .lineLimit(2)  // never fixedSize here: measured narrow, it grew ~1400 pt and pushed the window content off screen
            }
            Spacer(minLength: 12)
            if !recordings.isEmpty {
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Ověřeno \(verifiedCount) z \(recordings.count)")
                        .font(.callout.monospacedDigit())
                    ProgressView(value: Double(verifiedCount), total: Double(recordings.count))
                        .frame(width: 160)
                        .accessibilityLabel("Postup ověřování")
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private func fail(_ error: Error) { notice = ("Chyba", error.localizedDescription) }

    private func reload() {
        do {
            let loaded = try store.loadReportingBackup()
            recordings = loaded.recordings
            if let backup = loaded.backup {
                notice = ("Historie", "Soubor byl poškozený, záloha: \(backup.lastPathComponent)")
            }
        } catch { fail(error) }
        selectFirstIfNeeded()
    }

    /// Always have something selected, so it is obvious where to start.
    private func selectFirstIfNeeded() {
        if !visible.contains(where: { $0.id == selection }) { selection = visible.first?.id }
    }

    /// With `advance`, or when the saved recording left the filtered list, selects its neighbor (next older first).
    private func save(_ r: Recording, advance: Bool) {
        let before = visible
        do { try store.update(r) } catch { return fail(error) }
        reload()
        let now = Set(visible.map(\.id))
        guard advance || !now.contains(r.id), let i = before.firstIndex(where: { $0.id == r.id }) else { return }
        let next = before[(i + 1)...].first { now.contains($0.id) } ?? before[..<i].last { now.contains($0.id) }
        selection = next?.id
    }

    private func delete(_ id: UUID) {
        let before = visible
        do { try store.delete(id: id) } catch { fail(error) }
        if let i = before.firstIndex(where: { $0.id == id }) {
            selection = (before[(i + 1)...].first ?? before[..<i].last)?.id
        }
        reload()
    }

    private func export() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Exportovat"
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyyMMdd-HHmmss"
        let target = folder.appending(path: "diktat-export-\(fmt.string(from: Date()))", directoryHint: .isDirectory)
        do {
            let result = try exportVerified(try store.load(), store: store, to: target)
            notice = ("Export", "Exportováno \(result.exported), přeskočeno \(result.skippedMissingAudio) (chybí zvuk)")
        } catch {
            fail(error)
        }
    }
}

private struct RecordingRow: View {
    let recording: Recording

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: recording.verified ? "checkmark.seal.fill" : "circle.fill")
                .font(recording.verified ? .body : .system(size: 8))
                .foregroundStyle(recording.verified ? .green : .orange)
                .frame(width: 16)
                .accessibilityLabel(recording.verified ? "ověřeno" : "čeká na ověření")
            VStack(alignment: .leading, spacing: 2) {
                Text(recording.text).lineLimit(2)
                Text(recording.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}

private struct RecordingDetail: View {
    let recording: Recording
    let store: HistoryStore
    let onSave: (Recording, _ advance: Bool) -> Void
    let onDelete: (UUID) -> Void

    @State private var text: String
    @State private var player: AVAudioPlayer?
    @State private var confirmDelete = false
    @State private var playError: String?

    init(recording: Recording, store: HistoryStore, onSave: @escaping (Recording, _ advance: Bool) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.recording = recording
        self.store = store
        self.onSave = onSave
        self.onDelete = onDelete
        _text = State(initialValue: recording.text)  // one-time seed; .id(recording.id) recreates the view per recording
    }

    private var edited: Bool { text != recording.text }
    /// Differs from what the model wrote (the saved text may already hold an earlier correction).
    private var corrected: Bool { text != recording.rawText }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .firstTextBaseline) {
                    Text(recording.date.formatted(date: .long, time: .shortened)).font(.headline)
                    Text("· \(seconds(recording.duration)) · model \(recording.model)")
                        .font(.callout).foregroundStyle(.secondary)
                    Spacer()
                    StatusBadge(verified: recording.verified)
                }

                Step(number: 1, title: "Poslechni si nahrávku") {
                    HStack(spacing: 12) {
                        Button(action: togglePlay) {
                            Label(player?.isPlaying == true ? "Zastavit" : "Přehrát",
                                  systemImage: player?.isPlaying == true ? "stop.fill" : "play.fill")
                                .frame(minWidth: 90)
                        }
                        .controlSize(.large)
                        if let playError { Text(playError).foregroundStyle(.red).font(.callout) }
                    }
                }

                Step(number: 2, title: "Zkontroluj text a oprav chyby") {
                    VStack(alignment: .leading, spacing: 8) {
                        TextEditor(text: $text)
                            .font(.title3)
                            .scrollContentBackground(.hidden)
                            .padding(8)
                            .frame(minHeight: 96)
                            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(.separator))
                            .accessibilityLabel("Opravený text")
                        if corrected {
                            changes
                        } else {
                            Label("Beze změny oproti modelu. Pokud text sedí, jen ho potvrď.", systemImage: "info.circle")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                    }
                }

                Step(number: 3, title: recording.verified ? "Hotovo" : "Potvrď") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 10) {
                            if recording.verified {
                                Button { save(verified: true, advance: false) } label: {
                                    Label("Uložit změny", systemImage: "square.and.arrow.down")
                                }
                                .buttonStyle(.borderedProminent)
                                .keyboardShortcut(.return, modifiers: .command)
                                .disabled(!edited)
                                Button("Zrušit ověření") { save(verified: false, advance: false) }
                            } else {
                                Button { save(verified: true, advance: true) } label: {
                                    Label(corrected ? "Uložit opravu a ověřit" : "Text je správně, ověřit",
                                          systemImage: "checkmark.circle.fill")
                                        .padding(.horizontal, 6)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(.green)
                                .keyboardShortcut(.return, modifiers: .command)
                                Button("Přeskočit") { save(verified: false, advance: true) }
                                    .help("Uloží případné úpravy bez ověření a přejde na další nahrávku")
                            }
                            Spacer()
                            Button("Smazat nahrávku", role: .destructive) { confirmDelete = true }
                                .buttonStyle(.borderless)
                                .foregroundStyle(.red)
                        }
                        .controlSize(.large)
                        Text(recording.verified ? "⌘↩ uloží změny." : "⌘↩ ověří a přejde na další nahrávku.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(20)
        }
        .onDisappear { player?.stop() }
        .confirmationDialog("Smazat tuto nahrávku?", isPresented: $confirmDelete) {
            Button("Smazat", role: .destructive) {
                player?.stop()  // before the file goes away
                player = nil
                onDelete(recording.id)
            }
        } message: {
            Text("Text i zvuk se nenávratně smažou.")
        }
    }

    /// The model's words struck through, your replacements highlighted; plus the error rate this correction implies.
    private var changes: some View {
        let e = wordErrors(reference: text, hypothesis: recording.rawText)
        let rate = e.rate.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "–"
        let detail = czechCount(e.errors, "chyba", "chyby", "chyb") + " na " + czechCount(e.referenceWords, "slovo", "slova", "slov")
        return VStack(alignment: .leading, spacing: 6) {
            Text("Tvoje opravy oproti modelu").font(.callout.weight(.semibold))
            Text(diffText).textSelection(.enabled)
            Text("Chybovost modelu u této nahrávky: \(rate) (\(detail))")
                .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8))
    }

    private var diffText: AttributedString {
        var out = AttributedString()
        for (i, token) in wordDiff(from: recording.rawText, to: text).enumerated() {
            if i > 0 { out += AttributedString(" ") }
            var part = AttributedString(token.text)
            switch token.kind {
            case .same: break
            case .removed:
                part.strikethroughStyle = .single
                part.foregroundColor = .red
            case .added:
                part.foregroundColor = .green
                part.underlineStyle = .single
            }
            out += part
        }
        return out
    }

    private func seconds(_ duration: TimeInterval) -> String {
        duration.formatted(.number.precision(.fractionLength(1))) + " s"
    }

    private func save(verified: Bool, advance: Bool) {
        player?.stop()
        var updated = recording
        updated.text = text
        updated.verified = verified
        onSave(updated, advance)
    }

    private func togglePlay() {
        if let player, player.isPlaying {
            player.stop()
            self.player = nil
            return
        }
        do {
            let p = try AVAudioPlayer(contentsOf: store.audioURL(for: recording.id))
            p.play()
            player = p
            playError = nil
        } catch {
            playError = "Zvuk nejde přehrát: \(error.localizedDescription)"
        }
    }
}

/// A numbered step, so the order of work is visible at a glance.
private struct Step<Content: View>: View {
    let number: Int
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.callout.bold().monospacedDigit())
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(Color.accentColor, in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.headline)
                content
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct StatusBadge: View {
    let verified: Bool

    var body: some View {
        Label(verified ? "Ověřeno" : "Čeká na ověření", systemImage: verified ? "checkmark.seal.fill" : "clock")
            .font(.callout.weight(.medium))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .foregroundStyle(verified ? .green : .orange)
            .background((verified ? Color.green : Color.orange).opacity(0.12), in: Capsule())
    }
}
