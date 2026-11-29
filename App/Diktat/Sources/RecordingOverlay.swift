import AppKit
import SwiftUI

/// Circle at the bottom center of the screen that follows your voice while dictating.
/// A non-activating panel, so focus stays in the app the text goes to.
@MainActor
final class RecordingOverlay {
    private var panel: NSPanel?

    func update(_ phase: Dictation.Phase, level: @escaping @MainActor () -> Float) {
        guard phase != .idle else {
            panel?.orderOut(nil)
            panel?.contentView = nil  // stops the per-frame timeline
            return
        }
        let panel = self.panel ?? makePanel()
        self.panel = panel
        let host = NSHostingView(rootView: OverlayOrb(phase: phase, level: level))
        panel.contentView = host
        let size = host.fittingSize
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        panel.setFrame(NSRect(x: area.midX - size.width / 2, y: area.minY + 32, width: size.width, height: size.height), display: true)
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

private struct OverlayOrb: View {
    let phase: Dictation.Phase
    let level: @MainActor () -> Float
    @State private var meter = Meter()

    var body: some View {
        TimelineView(.animation) { context in
            ZStack {
                Circle().fill(.black.opacity(0.8))
                if phase == .recording {
                    let v = CGFloat(meter.next(level()))
                    Circle()
                        .fill(RadialGradient(colors: [.red, .red.opacity(0.5), .clear], center: .center, startRadius: 0, endRadius: 28))
                        .scaleEffect(0.45 + 0.65 * v)
                    Circle()
                        .stroke(.red.opacity(0.9), lineWidth: 2)
                        .scaleEffect(0.5 + 0.42 * v)
                    Circle().fill(.white).frame(width: 12, height: 12).scaleEffect(0.85 + 0.5 * v)
                } else {
                    Circle()
                        .trim(from: 0, to: 0.7)
                        .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 24, height: 24)
                        .rotationEffect(.degrees(context.date.timeIntervalSinceReferenceDate * 360))
                }
            }
            .frame(width: 56, height: 56)
        }
        .padding(4)
        .accessibilityElement()
        .accessibilityLabel(phase == .recording ? "Diktuji" : "Přepisuji")
    }
}

/// Maps RMS to 0…1 on a dB scale and smooths it: rises fast, falls slowly, so the circle breathes instead of flickering.
@MainActor
private final class Meter {
    private var value: Float = 0

    func next(_ rms: Float) -> Float {
        let db = 20 * log10(max(rms, 1e-6))
        let target = min(max((db + 55) / 40, 0), 1)  // -55 dB (silence) … -15 dB (loud speech)
        value += (target - value) * (target > value ? 0.45 : 0.12)
        return value
    }
}
