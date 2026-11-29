import Testing
import Foundation
@testable import DiktatCore

private func makeTempDir() throws -> URL {
    let dir = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
}

@Test func readMissingReturnsDefault() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    #expect(try readJSON([String].self, from: dir.appending(path: "x.json"), default: []) == [])
}
@Test func roundTrip() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "sub/x.json")
    try writeJSON(["a"], to: url)
    #expect(try readJSON([String].self, from: url, default: []) == ["a"])
}
@Test func corruptIsBackedUpNotLost() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "x.json")
    try Data("garbage".utf8).write(to: url)
    #expect(try readJSON([String].self, from: url, default: []) == [])
    let names = try FileManager.default.contentsOfDirectory(atPath: dir.path)
    #expect(names.contains { $0.hasPrefix("x.corrupt-") && $0.hasSuffix(".json") })
    #expect(!FileManager.default.fileExists(atPath: url.path))
}
@Test func repeatedCorruptionDoesNotOverwriteBackup() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "x.json")
    for _ in 0..<2 {
        try Data("garbage".utf8).write(to: url)
        _ = try readJSON([String].self, from: url, default: [])
    }
    let backups = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasPrefix("x.corrupt-") }
    #expect(backups.count == 2)
}
@Test func datesUseISO8601() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "d.json")
    let d = Date(timeIntervalSince1970: 1_700_000_000)
    try writeJSON([d], to: url)
    #expect(String(decoding: try Data(contentsOf: url), as: UTF8.self).contains("2023-11-14T22:13:20Z"))
    #expect(try readJSON([Date].self, from: url, default: []) == [d])
}
@Test func reportsBackupOfCorruptFile() throws {
    let dir = try makeTempDir()
    defer { try? FileManager.default.removeItem(at: dir) }
    let url = dir.appending(path: "x.json")
    let original = Data("garbage".utf8)
    try original.write(to: url)
    let corrupt = try readJSONReportingBackup([String].self, from: url, default: [])
    #expect(corrupt.value == [])
    let backup = try #require(corrupt.backup)
    #expect(try Data(contentsOf: backup) == original)
    let missing = try readJSONReportingBackup([String].self, from: dir.appending(path: "y.json"), default: ["d"])
    #expect(missing.value == ["d"])
    #expect(missing.backup == nil)
}
