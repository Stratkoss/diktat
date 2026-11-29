import SwiftUI

enum MainSection: Hashable {
    case overview, verify, stats, vocabulary
}

/// Which section the main window shows; shared so the menu bar can open a specific one.
@MainActor @Observable
final class MainNavigation {
    var section: MainSection? = .overview
}

/// The window behind the Dock icon.
struct MainView: View {
    let dictation: Dictation
    @Bindable var navigation: MainNavigation

    var body: some View {
        NavigationSplitView {
            List(selection: $navigation.section) {
                Label("Přehled", systemImage: "square.grid.2x2").tag(MainSection.overview)
                Label("Ověřování", systemImage: "checkmark.seal").tag(MainSection.verify)
                Label("Statistiky", systemImage: "chart.bar").tag(MainSection.stats)
                Label("Slovník", systemImage: "character.book.closed").tag(MainSection.vocabulary)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 240)
        } detail: {
            switch navigation.section ?? .overview {
            case .overview: OverviewView(dictation: dictation, navigation: navigation)
            case .verify: HistoryView(dictation: dictation)
            case .stats: StatsView(dictation: dictation)
            case .vocabulary: VocabularyView()
            }
        }
        .frame(minWidth: 880, minHeight: 540)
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
