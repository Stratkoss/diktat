import SwiftUI

@main
struct DiktatApp: App {
    @State private var models = ModelManager()

    var body: some Scene {
        MenuBarExtra {
            MenuContent()
        } label: {
            MenuBarIcon(models: models)
        }

        Window("Diktat", id: "onboarding") { OnboardingView(models: models) }
            .windowResizability(.contentSize)
        Window("Historie", id: "history") { Text("…").padding() }
        Window("Slovník", id: "vocabulary") { Text("…").padding() }
        Window("Nastavení", id: "settings") { Text("…").padding() }
        Window("O aplikaci", id: "about") { Text("…").padding() }
    }
}

/// The menu bar label is rendered at launch, so it hosts the startup work.
private struct MenuBarIcon: View {
    let models: ModelManager
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Image(systemName: "mic")
            .accessibilityLabel("Diktat")
            .task {
                await models.loadIfPresent()
                if models.state != .ready || !Permissions.microphone || !Permissions.accessibility {
                    openWindow(id: "onboarding")
                    NSApp.activate()
                }
            }
    }
}

private struct MenuContent: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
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
