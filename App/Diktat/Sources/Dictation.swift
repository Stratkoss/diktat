import AppKit
import DiktatCore
import FluidAudio
import Foundation
import Observation

/// Hotkey action → recording → local transcription → paste → history.
@MainActor @Observable
final class Dictation {
    enum Phase { case idle, recording, transcribing }

    var phase: Phase = .idle
    var lastNotice: String?
    /// Bumped whenever the history changes outside the History window, so it can reload.
    private(set) var historyRevision = 0

    private let models: ModelManager
    @ObservationIgnored private let recorder = Recorder()
    @ObservationIgnored private var capTask: Task<Void, Never>?

    init(models: ModelManager) {
        self.models = models
    }

    func handle(_ action: HotkeyAction) {
        switch action {
        case .start: start()
        case .cancel:
            guard phase == .recording else { return }
            capTask?.cancel()
            _ = try? recorder.stop()
            phase = .idle
        case .finish: finish()
        }
    }

    func historyDidChange() { historyRevision += 1 }

    /// Microphone loudness (RMS) right now; not observed, the overlay polls it every frame.
    var audioLevel: Float { recorder.level }

    private func start() {
        guard phase == .idle else { return }
        // Same keys as the @AppStorage settings; empty UID = system default microphone.
        let uid = UserDefaults.standard.string(forKey: "micUID")
        do {
            try recorder.start(deviceUID: uid?.isEmpty == false ? uid : nil)
        } catch {
            lastNotice = "Mikrofon nejde spustit: \(error.localizedDescription)"
            return
        }
        phase = .recording
        capTask = Task { [weak self] in
            guard (try? await Task.sleep(for: .seconds(Recorder.maxDuration))) != nil else { return }
            self?.finish()
        }
    }

    private func finish() {
        guard phase == .recording else { return }
        capTask?.cancel()
        let samples: [Float]
        do {
            samples = try recorder.stop()
        } catch {
            lastNotice = "Přepis selhal: \(error.localizedDescription)"
            phase = .idle
            return
        }
        // Below the model's minimum there is nothing to transcribe; the model would only throw.
        guard let asr = models.asr,
              samples.count >= ASRConstants.minimumRequiredSamples(forSampleRate: 16_000)
        else {
            phase = .idle
            return
        }
        phase = .transcribing
        Task {
            defer { phase = .idle }
            do {
                var state = TdtDecoderState.make(decoderLayers: await asr.decoderLayerCount)
                let raw = try await asr.transcribe(samples, decoderState: &state, language: .czech).text
                deliver(raw: raw, samples: samples)
            } catch {
                lastNotice = "Přepis selhal: \(error.localizedDescription)"
            }
        }
    }

    private func deliver(raw: String, samples: [Float]) {
        let read = try? readJSONReportingBackup([VocabularyEntry].self, from: Paths.vocabulary, default: [])
        guard let text = finalText(raw: raw, vocabulary: read?.value ?? []) else { return }

        let saveHistory = UserDefaults.standard.object(forKey: "saveHistory") as? Bool ?? true
        switch Paster.paste(text) {
        case .pasted: lastNotice = nil
        case .blockedSecureInput where saveHistory:
            lastNotice = "Zabezpečené pole – text nevložen, je v historii."
        case .blockedSecureInput:
            // Nowhere else to keep it, so the clipboard is deliberately not restored.
            Paster.putOnClipboard(text)
            lastNotice = "Zabezpečené pole – text nevložen, je ve schránce."
        case .noAccessibility:
            lastNotice = "Chybí oprávnění Zpřístupnění – text je ve schránce."
        case .noTextField:
            lastNotice = "Nenašel jsem textové pole – text je ve schránce."
        }
        // Appended, so a "text je ve schránce" notice is not lost.
        if let backup = read?.backup {
            lastNotice = [lastNotice, "Soubor byl poškozený, záloha: \(backup.lastPathComponent)"].compactMap { $0 }.joined(separator: " ")
        }

        guard saveHistory else { return }
        let recording = Recording(
            id: UUID(), date: Date(), duration: Double(samples.count) / 16_000,
            rawText: raw, text: text, verified: false, model: ModelManager.modelName)
        do {
            try HistoryStore(directory: Paths.history).add(recording, wav: wavData(samples: samples))
            historyDidChange()
        } catch {
            lastNotice = "Historie se neuložila: \(error.localizedDescription)"
        }
    }
}
