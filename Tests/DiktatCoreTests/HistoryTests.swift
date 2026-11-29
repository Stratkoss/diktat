import Testing
import Foundation
@testable import DiktatCore

private func makeStore() throws -> (HistoryStore, URL) {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return (HistoryStore(directory: dir), dir)
}

private func rec(_ seconds: TimeInterval, text: String = "ahoj") -> Recording {
    Recording(id: UUID(), date: Date(timeIntervalSince1970: seconds), duration: 1.5, rawText: "ahoj", text: text, verified: false, model: "m")
}

@Test func addLoadRoundTrip() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let older = rec(1000), newer = rec(2000)
    try store.add(older, wav: Data([1]))
    try store.add(newer, wav: Data([2]))
    #expect(try store.load().map(\.id) == [newer.id, older.id])
    #expect(try store.load().first == newer)
    #expect(try Data(contentsOf: store.audioURL(for: newer.id)) == Data([2]))
}

@Test func updatePersists() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    var r = rec(1000)
    try store.add(r, wav: Data())
    r.text = "opraveno"
    r.verified = true
    try store.update(r)
    #expect(try store.load().first == r)
}

@Test func deleteRemovesAudio() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let a = rec(1000), b = rec(2000)
    try store.add(a, wav: Data([1]))
    try store.add(b, wav: Data([2]))
    try store.delete(id: a.id)
    #expect(try store.load().map(\.id) == [b.id])
    #expect(!FileManager.default.fileExists(atPath: store.audioURL(for: a.id).path))
}

@Test func deleteUnknownIsNoOp() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let a = rec(1000)
    try store.add(a, wav: Data())
    try store.delete(id: UUID())
    #expect(try store.load() == [a])
}

@Test func deleteToleratesMissingWav() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let a = rec(1000)
    try store.add(a, wav: Data())
    try FileManager.default.removeItem(at: store.audioURL(for: a.id))
    try store.delete(id: a.id)
    #expect(try store.load() == [])
}

@Test func deleteAllEmpties() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    try store.add(rec(1000), wav: Data([1]))
    try store.add(rec(2000), wav: Data([2]))
    try store.deleteAll()
    #expect(try store.load() == [])
    #expect(!FileManager.default.fileExists(atPath: dir.appending(path: "audio").path))
}

@Test func deleteAllKeepsOtherFiles() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    try store.add(rec(1000), wav: Data())
    let backup = dir.appending(path: "index.corrupt-20260101-000000.json")
    try Data("x".utf8).write(to: backup)
    try store.deleteAll()
    #expect(FileManager.default.fileExists(atPath: backup.path))
    try store.deleteAll() // nic k mazání: nesmí vyhodit
}

@Test func updateUnknownIdThrows() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    try store.add(rec(1000), wav: Data())
    #expect(throws: HistoryError.notFound) { try store.update(rec(3000)) }
}

@Test func addDuplicateIdThrowsAndKeepsOriginal() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let a = rec(1000)
    try store.add(a, wav: Data([1]))
    #expect(throws: HistoryError.duplicateID) { try store.add(a, wav: Data([9])) }
    #expect(try store.load() == [a])
    #expect(try Data(contentsOf: store.audioURL(for: a.id)) == Data([1]))
}

@Test func corruptIndexKeepsBackup() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    try Data("garbage".utf8).write(to: dir.appending(path: "index.json"))
    #expect(try store.load() == [])
    let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
    #expect(names.contains { $0.hasPrefix("index.corrupt-") && $0.hasSuffix(".json") })
}

@Test func recordingWithoutModelDecodesAsLegacyModel() throws {
    let json = #"[{"id":"3F2C0000-0000-0000-0000-000000000000","date":0,"duration":1,"rawText":"a","text":"a","verified":true}]"#
    let r = try JSONDecoder().decode([Recording].self, from: Data(json.utf8))
    #expect(r.first?.model == "parakeet-ultra")
}

@Test func modelSurvivesRoundTrip() throws {
    let (store, dir) = try makeStore()
    defer { try? FileManager.default.removeItem(at: dir) }
    let r = Recording(id: UUID(), date: Date(timeIntervalSince1970: 1), duration: 1, rawText: "a", text: "a", verified: false, model: "whisper-x")
    try store.add(r, wav: Data())
    #expect(try store.load().first?.model == "whisper-x")
}
