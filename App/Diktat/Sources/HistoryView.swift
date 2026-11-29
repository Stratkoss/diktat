import AVFoundation
import AppKit
import DiktatCore
import SwiftUI

struct HistoryView: View {
    let dictation: Dictation
    private let store = HistoryStore(directory: Paths.history)
    @State private var recordings: [Recording] = []
    @State private var selection: UUID?
    @State private var notice: (title: String, text: String)?

    var body: some View {
        NavigationSplitView {
            List(recordings, selection: $selection) { r in
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(r.date.formatted(date: .abbreviated, time: .shortened)).font(.caption)
                        if r.verified {
                            Label("ověřeno", systemImage: "checkmark.seal.fill")
                                .labelStyle(.titleAndIcon).font(.caption).foregroundStyle(.green)
                        }
                    }
                    Text(r.text).lineLimit(2)
                }
            }
            .overlay { if recordings.isEmpty { Text("Historie je prázdná.").foregroundStyle(.secondary) } }
            .navigationSplitViewColumnWidth(min: 220, ideal: 280)
        } detail: {
            if let recording = recordings.first(where: { $0.id == selection }) {
                // .id resets the draft (and player) when the selection changes.
                RecordingDetail(recording: recording, store: store, onSave: save, onDelete: delete)
                    .id(recording.id)
            } else {
                Text("Vyber nahrávku.").foregroundStyle(.secondary)
            }
        }
        .toolbar {
            Button("Exportovat ověřené…", action: export)
        }
        .frame(minWidth: 700, minHeight: 420)
        .onAppear(perform: reload)
        .onChange(of: dictation.historyRevision) { reload() }
        .alert(notice?.title ?? "", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
        } message: {
            Text(notice?.text ?? "")
        }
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
    }

    private func save(_ r: Recording) {
        do { try store.update(r) } catch { fail(error) }
        reload()
    }

    private func delete(_ id: UUID) {
        do { try store.delete(id: id) } catch { fail(error) }
        selection = nil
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

private struct RecordingDetail: View {
    let recording: Recording
    let store: HistoryStore
    let onSave: (Recording) -> Void
    let onDelete: (UUID) -> Void

    @State private var text: String
    @State private var verified: Bool
    @State private var player: AVAudioPlayer?
    @State private var confirmDelete = false
    @State private var playError: String?

    init(recording: Recording, store: HistoryStore, onSave: @escaping (Recording) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.recording = recording
        self.store = store
        self.onSave = onSave
        self.onDelete = onDelete
        _text = State(initialValue: recording.text)
        _verified = State(initialValue: recording.verified)
    }

    private var changed: Bool { text != recording.text || verified != recording.verified }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button(player?.isPlaying == true ? "Zastavit" : "Přehrát", action: togglePlay)
                if let playError { Text(playError).foregroundStyle(.red).font(.caption) }
            }
            Text("Původní přepis").font(.headline)
            Text(recording.rawText).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Opravený text").font(.headline)
            TextEditor(text: $text)
                .font(.body)
                .frame(minHeight: 120)
                .border(Color.secondary.opacity(0.4))
            Toggle("Ověřeno", isOn: $verified)
            HStack {
                Button("Uložit") {
                    var updated = recording
                    updated.text = text
                    updated.verified = verified
                    onSave(updated)
                }
                .disabled(!changed)
                Button("Smazat", role: .destructive) { confirmDelete = true }
            }
        }
        .padding()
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
