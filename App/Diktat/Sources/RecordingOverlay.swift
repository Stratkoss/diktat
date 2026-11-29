import AppKit
import SwiftUI

/// Pill at the bottom center of the screen while dictating. A non-activating panel, so focus stays in the app the text goes to.
@MainActor
final class RecordingOverlay {
    private var panel: NSPanel?

    func update(_ phase: Dictation.Phase) {
        guard phase != .idle else { panel?.orderOut(nil); return }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        let host = NSHostingView(rootView: OverlayPill(phase: phase))
        panel.contentView = host
        let size = host.fittingSize
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.minY + 40, width: size.width, height: size.height), display: true)
        panel.orderFrontRegardless()
    }

    private func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        return panel
    }
}

private struct OverlayPill: View {
    let phase: Dictation.Phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        HStack(spacing: 8) {
            if phase == .recording {
                Circle().fill(.red).frame(width: 10, height: 10)
                    .opacity(pulse ? 0.35 : 1)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: pulse)
                    .onAppear { pulse = !reduceMotion }
                Text("Diktuji…")
            } else {
                ProgressView().controlSize(.small)
                Text("Přepisuji…")
            }
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(.white)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.black.opacity(0.78), in: Capsule())
        .environment(\.colorScheme, .dark)
        .padding(4)
        .accessibilityElement(children: .combine)
    }
}
