import SwiftUI

/// The window behind the Dock icon: verifying transcripts and statistics.
struct MainView: View {
    let dictation: Dictation

    var body: some View {
        TabView {
            HistoryView(dictation: dictation)
                .tabItem { Label("Ověřování", systemImage: "checkmark.seal") }
            StatsView(dictation: dictation)
                .tabItem { Label("Statistiky", systemImage: "chart.bar") }
        }
        .frame(minWidth: 760, minHeight: 480)
    }
}

/// Clicking the Dock icon with no window open shows the main window.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var openMain: (() -> Void)?

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { openMain?() }
        return true
    }
}
