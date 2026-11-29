import Foundation

/// Word errors of a hypothesis (the model's transcript) against a reference (the user's corrected text).
public struct WordErrors: Equatable, Sendable {
    public var errors: Int
    public var referenceWords: Int

    public init(errors: Int, referenceWords: Int) {
        self.errors = errors
        self.referenceWords = referenceWords
    }

    /// WER: substitutions + deletions + insertions over reference words; nil without reference words.
    public var rate: Double? { referenceWords > 0 ? Double(errors) / Double(referenceWords) : nil }

    static func + (a: WordErrors, b: WordErrors) -> WordErrors {
        WordErrors(errors: a.errors + b.errors, referenceWords: a.referenceWords + b.referenceWords)
    }
}

/// Lowercased whitespace tokens with punctuation trimmed from their ends ("funguje." = "funguje", "2.0" stays).
func normalizedWords(_ text: String) -> [String] {
    text.lowercased()
        .split(whereSeparator: \.isWhitespace)
        .map { $0.trimmingCharacters(in: .punctuationCharacters.union(.symbols)) }
        .filter { !$0.isEmpty }
}

/// Word-level Levenshtein distance.
public func wordErrors(reference: String, hypothesis: String) -> WordErrors {
    let ref = normalizedWords(reference), hyp = normalizedWords(hypothesis)
    var previous = Array(0...hyp.count)
    for (i, r) in ref.enumerated() {
        var current = [i + 1] + Array(repeating: 0, count: hyp.count)
        for (j, h) in hyp.enumerated() {
            current[j + 1] = min(previous[j] + (r == h ? 0 : 1), previous[j + 1] + 1, current[j] + 1)
        }
        previous = current
    }
    return WordErrors(errors: previous[hyp.count], referenceWords: ref.count)
}

/// Totals over the history. The error rate counts only verified recordings: an unverified text may still be uncorrected.
public struct HistoryStats: Equatable, Sendable {
    public var count = 0
    public var verifiedCount = 0
    public var totalDuration: TimeInterval = 0
    public var verifiedDuration: TimeInterval = 0
    /// Words in the final (corrected) texts.
    public var words = 0
    public var errors = WordErrors(errors: 0, referenceWords: 0)

    public init(_ recordings: [Recording]) {
        for r in recordings {
            count += 1
            totalDuration += r.duration
            words += normalizedWords(r.text).count
            guard r.verified else { continue }
            verifiedCount += 1
            verifiedDuration += r.duration
            errors = errors + wordErrors(reference: r.text, hypothesis: r.rawText)
        }
    }
}

public struct DayStats: Equatable, Sendable {
    public var day: Date
    public var count: Int
    public var duration: TimeInterval
    public var words: Int
    public var errors: WordErrors
}

/// One entry per day that has recordings, oldest first.
public func dailyStats(_ recordings: [Recording], calendar: Calendar = .current) -> [DayStats] {
    Dictionary(grouping: recordings) { calendar.startOfDay(for: $0.date) }
        .map { day, group in
            let s = HistoryStats(group)
            return DayStats(day: day, count: s.count, duration: s.totalDuration, words: s.words, errors: s.errors)
        }
        .sorted { $0.day < $1.day }
}

/// Czech count phrase: 1 chyba, 2–4 chyby, 0 or 5+ chyb.
public func czechCount(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
    "\(n) " + (n == 1 ? one : (2...4).contains(n) ? few : many)
}
