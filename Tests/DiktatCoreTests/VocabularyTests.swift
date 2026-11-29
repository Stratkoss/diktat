import Testing
@testable import DiktatCore

@Test func replacesWholeWordCaseInsensitive() {
    #expect(applyVocabulary([.init(from: "stratil", to: "Stratil")], to: "pan STRATIL přišel") == "pan Stratil přišel")
}
@Test func doesNotMatchInsideWord() {
    #expect(applyVocabulary([.init(from: "git", to: "Git")], to: "digitální git") == "digitální Git")
}
@Test func keepsDiacriticsDistinct() {
    #expect(applyVocabulary([.init(from: "byt", to: "BYT")], to: "být byt") == "být BYT")
}
@Test func multiWordLongestFirstSinglePass() {
    let v = [VocabularyEntry(from: "kód", to: "code"), .init(from: "vs kód", to: "VS Code")]
    #expect(applyVocabulary(v, to: "otevři vs kód a kód") == "otevři VS Code a code")
}
@Test func symbolsAtWordEdge() {
    #expect(applyVocabulary([.init(from: "c plus plus", to: "C++")], to: "píšu c plus plus.") == "píšu C++.")
}
@Test func replacementIsLiteral() {
    #expect(applyVocabulary([.init(from: "cena", to: "$1 \\cena")], to: "cena") == "$1 \\cena")
}
@Test func emptyFromIgnored() {
    #expect(applyVocabulary([.init(from: "  ", to: "x")], to: "ahoj") == "ahoj")
}
@Test func finalTextNilForBlank() {
    #expect(finalText(raw: "  \n", vocabulary: []) == nil)
    #expect(finalText(raw: " ahoj ", vocabulary: []) == "ahoj")
}
