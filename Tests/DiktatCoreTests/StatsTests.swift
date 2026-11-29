import Testing
import Foundation
@testable import DiktatCore

@Test func werIdenticalIgnoresCaseAndPunctuation() {
    let r = wordErrors(reference: "Zdravím, testuju jestli to funguje.", hypothesis: "zdravím testuju, jestli to FUNGUJE")
    #expect(r == WordErrors(errors: 0, referenceWords: 5))
}

@Test func werCountsSubstitutionInsertionDeletion() {
    // substitution: testů→testuju; deletion: "jak"; insertion: "si"
    let r = wordErrors(reference: "zdravím testuju jak to všechno funguje", hypothesis: "zdravím testů to si všechno funguje")
    #expect(r == WordErrors(errors: 3, referenceWords: 6))
    #expect(r.rate == 0.5)
}

@Test func werEmptyReference() {
    #expect(wordErrors(reference: "", hypothesis: "něco navíc") == WordErrors(errors: 2, referenceWords: 0))
    #expect(WordErrors(errors: 2, referenceWords: 0).rate == nil)
}

@Test func werKeepsDigitsAndDiacritics() {
    #expect(wordErrors(reference: "verze 2.0 je čeština", hypothesis: "verze 20 je cestina").errors == 2)
}

private func rec(_ day: Int, _ raw: String, _ text: String, verified: Bool, duration: TimeInterval = 10) -> Recording {
    Recording(id: UUID(), date: Date(timeIntervalSince1970: TimeInterval(day) * 86_400 + 3_600), duration: duration,
              rawText: raw, text: text, verified: verified, model: "m")
}

@Test func statsCountOnlyVerifiedForErrorRate() {
    let recordings = [
        rec(0, "a b c d", "a b c d", verified: true),
        rec(0, "a x", "a b", verified: true),
        rec(1, "úplně špatně", "něco jiného úplně", verified: false),
    ]
    let s = HistoryStats(recordings)
    #expect(s.count == 3)
    #expect(s.verifiedCount == 2)
    #expect(s.totalDuration == 30)
    #expect(s.verifiedDuration == 20)
    #expect(s.errors == WordErrors(errors: 1, referenceWords: 6))
    #expect(s.words == 4 + 2 + 3)
}

@Test func dailyStatsGroupByDayOldestFirst() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    let recordings = [
        rec(1, "a", "a", verified: true),
        rec(0, "a x", "a b", verified: true),
        rec(0, "c", "c", verified: false),
    ]
    let days = dailyStats(recordings, calendar: calendar)
    #expect(days.map(\.count) == [2, 1])
    #expect(days.map(\.words) == [3, 1])
    #expect(days.map(\.duration) == [20, 10])
    #expect(days.map(\.day) == [Date(timeIntervalSince1970: 0), Date(timeIntervalSince1970: 86_400)])
    #expect(days[0].errors == WordErrors(errors: 1, referenceWords: 2))
    #expect(days[1].errors == WordErrors(errors: 0, referenceWords: 1))
}

@Test func czechPlurals() {
    #expect([0, 1, 2, 4, 5, 22].map { czechCount($0, "chyba", "chyby", "chyb") }
        == ["0 chyb", "1 chyba", "2 chyby", "4 chyby", "5 chyb", "22 chyb"])
}

@Test func wordDiffShowsReplacement() {
    #expect(wordDiff(from: "Zdravím testů, jak to funguje.", to: "Zdravím testuju, jak to funguje.") == [
        DiffToken("Zdravím", .same), DiffToken("testů,", .removed), DiffToken("testuju,", .added),
        DiffToken("jak", .same), DiffToken("to", .same), DiffToken("funguje.", .same),
    ])
}

@Test func wordDiffPunctuationOnlyChangeIsSameShownCorrected() {
    #expect(wordDiff(from: "ahoj jak se máš", to: "Ahoj, jak se máš?") == [
        DiffToken("Ahoj,", .same), DiffToken("jak", .same), DiffToken("se", .same), DiffToken("máš?", .same),
    ])
}

@Test func wordDiffInsertAndDelete() {
    #expect(wordDiff(from: "jest tu jestli", to: "testuju jestli to") == [
        DiffToken("jest", .removed), DiffToken("tu", .removed), DiffToken("testuju", .added),
        DiffToken("jestli", .same), DiffToken("to", .added),
    ])
    #expect(wordDiff(from: "", to: "") == [])
}
