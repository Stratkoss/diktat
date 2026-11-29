import Foundation

enum Paths {
    static let root = URL.applicationSupportDirectory.appending(path: "Diktat", directoryHint: .isDirectory)
    static var history: URL { root.appending(path: "history", directoryHint: .isDirectory) }
    static var vocabulary: URL { root.appending(path: "vocabulary.json") }
}
