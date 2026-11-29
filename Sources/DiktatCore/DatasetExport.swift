import Foundation

public struct ExportResult: Equatable, Sendable {
    public let exported: Int
    public let skippedMissingAudio: Int
}

public enum ExportError: Error, Equatable {
    case destinationExists
}

private struct ManifestLine: Encodable {
    let audio_filepath: String
    let duration: TimeInterval
    let text: String
}

/// Exportuje ověřené nahrávky jako NeMo dataset: `destination/audio/<uuid>.wav` + `destination/manifest.jsonl`.
/// Manifest se zapisuje jako poslední, takže při chybě kopírování nevznikne zdánlivě úplný.
@discardableResult
public func exportVerified(_ recordings: [Recording], store: HistoryStore, to destination: URL) throws -> ExportResult {
    let fm = FileManager.default
    guard !fm.fileExists(atPath: destination.path) else { throw ExportError.destinationExists }
    let audioDir = destination.appending(path: "audio")
    try fm.createDirectory(at: audioDir, withIntermediateDirectories: true)

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    var manifest = ""
    var exported = 0, skipped = 0
    for r in recordings where r.verified {
        let source = store.audioURL(for: r.id)
        guard fm.fileExists(atPath: source.path) else { skipped += 1; continue }
        let name = "\(r.id.uuidString).wav"
        try fm.copyItem(at: source, to: audioDir.appending(path: name))
        let line = ManifestLine(audio_filepath: "audio/\(name)", duration: r.duration, text: r.text)
        manifest += String(decoding: try encoder.encode(line), as: UTF8.self) + "\n"
        exported += 1
    }
    try Data(manifest.utf8).write(to: destination.appending(path: "manifest.jsonl"), options: .atomic)
    return ExportResult(exported: exported, skippedMissingAudio: skipped)
}
