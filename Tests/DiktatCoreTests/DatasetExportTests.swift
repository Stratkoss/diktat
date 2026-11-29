import Testing
import Foundation
@testable import DiktatCore

private func makeStore() throws -> (HistoryStore, URL) {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return (HistoryStore(directory: dir.appending(path: "history")), dir)
}

private func rec(_ seconds: TimeInterval, text: String = "opraveno", verified: Bool = true) -> Recording {
    Recording(id: UUID(), date: Date(timeIntervalSince1970: seconds), duration: 1.5, rawText: "surový", text: text, verified: verified, model: "m")
}

private func manifestLines(_ dest: URL) throws -> [String] {
    try String(contentsOf: dest.appending(path: "manifest.jsonl"), encoding: .utf8)
        .split(separator: "\n").map(String.init)
}

@Test func exportsOnlyVerifiedWithCorrectedText() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let a = rec(1000, text: "první"), b = rec(2000, text: "druhý"), c = rec(3000, verified: false)
    for r in [a, b, c] { try store.add(r, wav: Data([1, 2, 3])) }
    let dest = dir.appending(path: "export")

    let result = try exportVerified([a, b, c], store: store, to: dest)

    #expect(result == ExportResult(exported: 2, skippedMissingAudio: 0))
    let lines = try manifestLines(dest)
    #expect(lines.count == 2)
    let first = try JSONSerialization.jsonObject(with: Data(lines[0].utf8)) as? [String: Any]
    #expect(Set(first?.keys ?? [:].keys) == ["audio_filepath", "duration", "text"])
    #expect(first?["audio_filepath"] as? String == "audio/\(a.id.uuidString).wav")
    #expect(first?["text"] as? String == "první")
    #expect(first?["duration"] as? Double == 1.5)
    #expect(try Data(contentsOf: dest.appending(path: "audio/\(a.id.uuidString).wav")) == Data([1, 2, 3]))
    #expect(!FileManager.default.fileExists(atPath: dest.appending(path: "audio/\(c.id.uuidString).wav").path))
}

@Test func keepsCzechUnescaped() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let r = rec(1000, text: "Příliš žluťoučký kůň")
    try store.add(r, wav: Data())
    let dest = dir.appending(path: "export")
    _ = try exportVerified([r], store: store, to: dest)
    let content = try String(contentsOf: dest.appending(path: "manifest.jsonl"), encoding: .utf8)
    #expect(content.contains("Příliš žluťoučký kůň"))
    #expect(content.hasSuffix("\n"))
}

@Test func skipsMissingAudio() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let dest = dir.appending(path: "export")
    let result = try exportVerified([rec(1000)], store: store, to: dest)
    #expect(result == ExportResult(exported: 0, skippedMissingAudio: 1))
    #expect(try String(contentsOf: dest.appending(path: "manifest.jsonl"), encoding: .utf8) == "")
}

@Test func refusesExistingDestination() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    #expect(throws: ExportError.destinationExists) {
        try exportVerified([], store: store, to: dir)
    }
}
