import Foundation

public struct Recording: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let date: Date
    public let duration: TimeInterval
    public let rawText: String
    public var text: String
    public var verified: Bool
    /// The model that produced `rawText`, so error rates of different models never mix.
    public let model: String

    /// Recordings saved before `model` existed were all transcribed by this model; the app never used another.
    public static let legacyModel = "parakeet-ultra"

    public init(id: UUID, date: Date, duration: TimeInterval, rawText: String, text: String, verified: Bool, model: String) {
        self.id = id
        self.date = date
        self.duration = duration
        self.rawText = rawText
        self.text = text
        self.verified = verified
        self.model = model
    }

    private enum CodingKeys: String, CodingKey { case id, date, duration, rawText, text, verified, model }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        date = try c.decode(Date.self, forKey: .date)
        duration = try c.decode(TimeInterval.self, forKey: .duration)
        rawText = try c.decode(String.self, forKey: .rawText)
        text = try c.decode(String.self, forKey: .text)
        verified = try c.decode(Bool.self, forKey: .verified)
        model = try c.decodeIfPresent(String.self, forKey: .model) ?? Self.legacyModel
    }
}

public enum HistoryError: Error, Equatable {
    case notFound
    case duplicateID
}

/// Historie na disku: `<directory>/index.json` (pole `Recording`) a `<directory>/audio/<uuid>.wav`.
public struct HistoryStore: Sendable {
    private let directory: URL
    private var indexURL: URL { directory.appending(path: "index.json") }
    private var audioDir: URL { directory.appending(path: "audio") }

    public init(directory: URL) { self.directory = directory }

    /// Od nejnovějšího.
    public func load() throws -> [Recording] {
        try loadReportingBackup().recordings
    }

    /// Jako `load`, navíc URL zálohy, pokud byl `index.json` poškozený.
    public func loadReportingBackup() throws -> (recordings: [Recording], backup: URL?) {
        let r = try readJSONReportingBackup([Recording].self, from: indexURL, default: [])
        return (r.value.sorted { $0.date > $1.date }, r.backup)
    }

    /// WAV se zapíše dřív než index, aby index nikdy neodkazoval na neexistující audio.
    public func add(_ r: Recording, wav: Data) throws {
        var all = try load()
        guard !all.contains(where: { $0.id == r.id }) else { throw HistoryError.duplicateID }
        try FileManager.default.createDirectory(at: audioDir, withIntermediateDirectories: true)
        try wav.write(to: audioURL(for: r.id), options: .atomic)
        all.append(r)
        try writeJSON(all, to: indexURL)
    }

    public func update(_ r: Recording) throws {
        var all = try load()
        guard let i = all.firstIndex(where: { $0.id == r.id }) else { throw HistoryError.notFound }
        all[i] = r
        try writeJSON(all, to: indexURL)
    }

    /// Neznámé id je no-op; chybějící WAV není chyba. Index se přepíše dřív než se maže audio.
    public func delete(id: UUID) throws {
        let all = try load()
        guard all.contains(where: { $0.id == id }) else { return }
        try writeJSON(all.filter { $0.id != id }, to: indexURL)
        try? FileManager.default.removeItem(at: audioURL(for: id))
    }

    /// Maže jen `index.json` a `audio/`; ostatní soubory (např. `index.corrupt-*.json`) zůstanou.
    public func deleteAll() throws {
        for url in [indexURL, audioDir] where FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }

    public func audioURL(for id: UUID) -> URL {
        audioDir.appending(path: "\(id.uuidString).wav")
    }
}
