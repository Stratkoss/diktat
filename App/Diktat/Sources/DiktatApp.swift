import SwiftUI

@main
struct DiktatApp: App {
    @State private var models: ModelManager
    @State private var dictation: Dictation

    init() {
        let models = ModelManager()
        _models = State(initialValue: models)
        _dictation = State(initialValue: Dictation(models: models))
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(dictation: dictation)
        } label: {
            MenuBarIcon(models: models, dictation: dictation)
        }

        Window("Diktat", id: "onboarding") { OnboardingView(models: models) }
            .windowResizability(.contentSize)
        Window("Historie", id: "history") { HistoryView(dictation: dictation) }
        Window("Slovník", id: "vocabulary") { VocabularyView() }
        Window("Nastavení", id: "settings") { SettingsView(dictation: dictation) }
            .windowResizability(.contentSize)
        Window("O aplikaci", id: "about") { AboutView() }
            .windowResizability(.contentSize)
    }
}

/// The menu bar label is rendered at launch, so it hosts the startup work.
private struct MenuBarIcon: View {
    let models: ModelManager
    let dictation: Dictation
    @Environment(\.openWindow) private var openWindow
    @State private var monitor: HotkeyMonitor?
    @State private var overlay = RecordingOverlay()

    var body: some View {
        icon
            .accessibilityLabel("Diktat")
            .onChange(of: dictation.phase) { [dictation] _, phase in overlay.update(phase) { dictation.audioLevel } }
            .task {
                if monitor == nil {
                    let monitor = HotkeyMonitor { [models, dictation, openWindow] action in
                        // Without Accessibility the cancel keys may not arrive and the paste would be dropped.
                        if action == .start, models.state != .ready || !Permissions.accessibility {
                            openWindow(id: "onboarding")
                            NSApp.activate()
                        } else {
                            dictation.handle(action)
                        }
                    }
                    monitor.start()
                    self.monitor = monitor
                }
                await models.loadIfPresent()
                if models.state != .ready || !Permissions.microphone || !Permissions.accessibility {
                    openWindow(id: "onboarding")
                    NSApp.activate()
                }
            }
    }

    private var icon: Image {
        switch dictation.phase {
        case .idle: return Image(systemName: "mic")
        case .transcribing: return Image(systemName: "waveform")
        case .recording:
            // Menu bar labels are template images (monochrome); only a non-template NSImage stays red.
            if let red = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Diktat")?
                .withSymbolConfiguration(.init(paletteColors: [.systemRed])) {
                red.isTemplate = false
                return Image(nsImage: red)
            }
            return Image(systemName: "mic.fill")
        }
    }
}

private struct MenuContent: View {
    let dictation: Dictation
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let notice = dictation.lastNotice {
            Text(notice)
            Divider()
        }
        Button("Historie…") { show("history") }
        Button("Slovník…") { show("vocabulary") }
        Button("Nastavení…") { show("settings") }
        Button("Nastavení oprávnění…") { show("onboarding") }
        Button("O aplikaci") { show("about") }
        Divider()
        Button("Ukončit") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }

    private func show(_ id: String) {
        openWindow(id: id)
        NSApp.activate()
    }
}
