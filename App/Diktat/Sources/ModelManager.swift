import FluidAudio
import Foundation
import Observation

@MainActor @Observable
final class ModelManager {
    static let version: AsrModelVersion = .ultra  // docs/model-choice.md
    /// Stored with every recording; change together with `version`.
    static let modelName = "parakeet-ultra"

    enum State: Equatable {
        case missing, downloading(Double), loading, ready, failed(String)
    }

    var state: State = .missing
    private(set) var asr: AsrManager?

    private static var directory: URL { AsrModels.defaultCacheDirectory(for: version) }

    /// Loads the model from the local cache only; never touches the network.
    func loadIfPresent() async {
        if state == .loading || state == .ready { return }
        guard AsrModels.modelsExist(at: Self.directory, version: Self.version) else {
            state = .missing
            return
        }
        state = .loading
        do {
            // loadLocal, not load: load re-downloads bundles it cannot open.
            let (directory, version) = (Self.directory, Self.version)
            let models = try await Task.detached { try AsrModels.loadLocal(from: directory, version: version) }.value
            let asr = AsrManager(config: .default)
            try await asr.loadModels(models)
            self.asr = asr
            state = .ready
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    /// Called only from the onboarding button.
    func download() async {
        // Files present but we are downloading = loading them failed, so they are broken: replace them.
        let force = AsrModels.modelsExist(at: Self.directory, version: Self.version)
        state = .downloading(0)
        do {
            _ = try await AsrModels.download(force: force, version: Self.version) { progress in
                Task { @MainActor in
                    if case .downloading = self.state { self.state = .downloading(progress.fractionCompleted) }
                }
            }
        } catch {
            state = .failed(error.localizedDescription)
            return
        }
        await loadIfPresent()
    }
}
