import SwiftUI

enum MainSection: Hashable {
    case overview, verify, stats, vocabulary
}

/// Which section the main window shows; shared so the menu bar can open a specific one.
/// Remembers where you came from, so "Zpět" works like in Finder.
@MainActor @Observable
final class MainNavigation {
    var section: MainSection? = .overview {
        didSet {
            guard !goingBack, let oldValue, oldValue != section else { return }
            history = Array((history + [oldValue]).suffix(50))
        }
    }
    private var history: [MainSection] = []
    @ObservationIgnored private var goingBack = false

    var canGoBack: Bool { !history.isEmpty }

    func goBack() {
        guard let previous = history.popLast() else { return }
        goingBack = true
        section = previous
        goingBack = false
    }
}

/// The window behind the Dock icon.
struct MainView: View {
    let dictation: Dictation
    @Bindable var navigation: MainNavigation

    var body: some View {
        // The sidebar always stays visible: hidden, it left no way out of a section.
        NavigationSplitView(columnVisibility: .constant(.all)) {
            List(selection: $navigation.section) {
                Label("Přehled", systemImage: "square.grid.2x2").tag(MainSection.overview)
                Label("Ověřování", systemImage: "checkmark.seal").tag(MainSection.verify)
                Label("Statistiky", systemImage: "chart.bar").tag(MainSection.stats)
                Label("Slovník", systemImage: "character.book.closed").tag(MainSection.vocabulary)
            }
            .navigationSplitViewColumnWidth(min: 160, ideal: 180, max: 240)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            switch navigation.section ?? .overview {
            case .overview: OverviewView(dictation: dictation, navigation: navigation)
            case .verify: HistoryView(dictation: dictation)
            case .stats: StatsView(dictation: dictation)
            case .vocabulary: VocabularyView()
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button { navigation.goBack() } label: {
                    Label("Zpět", systemImage: "chevron.backward")
                }
                .disabled(!navigation.canGoBack)
                .keyboardShortcut("[", modifiers: .command)
                .help("Zpět (⌘[)")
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
