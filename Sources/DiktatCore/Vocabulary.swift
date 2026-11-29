import Foundation

public struct VocabularyEntry: Codable, Equatable, Hashable, Sendable {
    public var from: String
    public var to: String

    public init(from: String, to: String) {
        self.from = from
        self.to = to
    }
}

/// Nahradí celá slova/fráze z `from` hodnotou `to` jedním průchodem, bez ohledu na velikost písmen.
/// Delší fráze mají přednost; `to` se vkládá doslova (žádné šablony `$1`).
public func applyVocabulary(_ entries: [VocabularyEntry], to text: String) -> String {
    var targets: [String: String] = [:]  // první záznam se stejným `from` vyhrává
    for entry in entries {
        let key = entry.from.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !key.isEmpty, targets[key] == nil { targets[key] = entry.to }
    }
    guard !targets.isEmpty else { return text }

    let alternatives = targets.keys
        .sorted { $0.count > $1.count }
        .map(NSRegularExpression.escapedPattern(for:))
        .joined(separator: "|")
    // Vlastní hranice místo \b: kvůli symbolům (C++) a diakritice.
    let pattern = "(?<![\\p{L}\\p{N}])(?:\(alternatives))(?![\\p{L}\\p{N}])"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }

    let source = text as NSString
    var result = ""
    var cursor = 0
    for match in regex.matches(in: text, range: NSRange(location: 0, length: source.length)) {
        result += source.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
        let matched = source.substring(with: match.range)
        result += targets[matched.lowercased()] ?? matched
        cursor = match.range.location + match.range.length
    }
    return result + source.substring(from: cursor)
}

/// Ořízne whitespace a aplikuje slovník; prázdný výsledek vrací jako `nil`.
public func finalText(raw: String, vocabulary: [VocabularyEntry]) -> String? {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmed.isEmpty ? nil : applyVocabulary(vocabulary, to: trimmed)
}
