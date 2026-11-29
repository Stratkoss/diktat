import Foundation

private func makeEncoder() -> JSONEncoder {
    let e = JSONEncoder()
    e.outputFormatting = [.prettyPrinted, .sortedKeys]
    e.dateEncodingStrategy = .iso8601
    return e
}

private func makeDecoder() -> JSONDecoder {
    let d = JSONDecoder()
    d.dateDecodingStrategy = .iso8601
    return d
}

/// Chybějící soubor vrátí `default`. Nečitelný soubor se přejmenuje na `<jméno>.corrupt-<čas>.json` (nikdy se nepřepíše) a vrátí se `default`.
public func readJSON<T: Decodable>(_ type: T.Type, from url: URL, default fallback: T) throws -> T {
    try readJSONReportingBackup(type, from: url, default: fallback).value
}

/// Jako `readJSON`, navíc vrátí URL zálohy, pokud byl soubor poškozený (jinak `nil`).
public func readJSONReportingBackup<T: Decodable>(_ type: T.Type, from url: URL, default fallback: T) throws -> (value: T, backup: URL?) {
    guard FileManager.default.fileExists(atPath: url.path) else { return (fallback, nil) }
    let data = try Data(contentsOf: url)
    do {
        return (try makeDecoder().decode(type, from: data), nil)
    } catch is DecodingError {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "en_US_POSIX")
        fmt.dateFormat = "yyyyMMdd-HHmmss"
        let base = "\(url.deletingPathExtension().lastPathComponent).corrupt-\(fmt.string(from: Date()))"
        var backup = url.deletingLastPathComponent().appending(path: base + ".json")
        var n = 0
        while FileManager.default.fileExists(atPath: backup.path) {
            n += 1
            backup = url.deletingLastPathComponent().appending(path: "\(base)-\(n).json")
        }
        try FileManager.default.moveItem(at: url, to: backup)
        return (fallback, backup)
    }
}

public func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
    try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    try makeEncoder().encode(value).write(to: url, options: .atomic)
}
