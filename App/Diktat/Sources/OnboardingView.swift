import SwiftUI

struct OnboardingView: View {
    let models: ModelManager
    @State private var microphone = Permissions.microphone
    @State private var accessibility = Permissions.accessibility
    @State private var openedAccessibilitySettings = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 14) {
                GridRow {
                    Text("Model").bold()
                    modelStatus
                    modelAction
                }
                GridRow {
                    Text("Mikrofon").bold()
                    status(microphone)
                    if !microphone {
                        Button("Povolit") {
                            Task {
                                microphone = await Permissions.requestMicrophone()
                                // Once denied, macOS never asks again; only System Settings can change it.
                                if !microphone { open("Privacy_Microphone") }
                            }
                        }
                    }
                }
                GridRow {
                    Text("Zpřístupnění").bold()
                    status(accessibility)
                    if !accessibility {
                        HStack {
                            Button("Otevřít nastavení") {
                                Permissions.requestAccessibility()
                                open("Privacy_Accessibility")
                                openedAccessibilitySettings = true
                            }
                            if openedAccessibilitySettings {
                                Button("Zkontrolovat") { accessibility = Permissions.accessibility }
                            }
                        }
                    }
                }
            }
            Text("Stahuje se jen model. Hlas ani text nikdy neopustí tento Mac.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 520)
    }

    @ViewBuilder private var modelStatus: some View {
        switch models.state {
        case .missing: Text("Není stažený")
        case .downloading(let fraction):
            ProgressView(value: fraction) { Text("Stahuji… \(Int(fraction * 100)) %") }
                .frame(width: 180)
        case .loading:
            HStack { ProgressView().controlSize(.small); Text("Načítám…") }
        case .ready: status(true, "Připraveno")
        case .failed(let message):
            Text(message).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var modelAction: some View {
        switch models.state {
        case .missing: Button("Stáhnout model (~630 MB)") { Task { await models.download() } }
        case .failed: Button("Stáhnout znovu") { Task { await models.download() } }
        default: EmptyView()
        }
    }

    private func status(_ ok: Bool, _ okText: String = "Povoleno") -> some View {
        Label(ok ? okText : "Nepovoleno", systemImage: ok ? "checkmark.circle.fill" : "xmark.circle")
            .foregroundStyle(ok ? .green : .secondary)
    }

    private func open(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }
}
