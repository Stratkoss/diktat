import AppKit
import DiktatCore

/// Translates raw keyboard events into `HotkeyGate` events. Global monitors receive nothing without Accessibility.
@MainActor
final class HotkeyMonitor {
    private let onAction: (HotkeyAction) -> Void
    private var gate = HotkeyGate()
    private var controlHeld = false
    private var monitors: [Any] = []
    private var timer: Timer?

    init(onAction: @escaping (HotkeyAction) -> Void) {
        self.onAction = onAction
    }

    func start() {
        guard monitors.isEmpty else { return }
        // Clicks and scrolls count as "another key", so Ctrl+click and Ctrl+scroll never record.
        let mask: NSEvent.EventTypeMask = [.flagsChanged, .keyDown, .leftMouseDown, .rightMouseDown, .otherMouseDown, .scrollWheel]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
        }) { monitors.append(global) }
        // The global monitor never sees events sent to our own windows.
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
            return event
        }) { monitors.append(local) }
    }

    func stop() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        stopTimer()
    }

    private func handle(_ event: NSEvent) {
        if event.type != .flagsChanged { return send(.otherKeyDown) }
        let flags = event.modifierFlags
        let control = flags.contains(.control)
        if control && !controlHeld {
            controlHeld = true
            send(.controlDown(at: ProcessInfo.processInfo.systemUptime))
            startTimer()
        } else if !control && controlHeld {
            controlReleased()
        }
        if control && !flags.isDisjoint(with: [.shift, .option, .command, .function]) {
            send(.otherModifierDown)
        }
    }

    private func controlReleased() {
        controlHeld = false
        stopTimer()
        send(.controlUp(at: ProcessInfo.processInfo.systemUptime))
    }

    private func send(_ event: HotkeyEvent) {
        guard let action = gate.handle(event) else { return }
        onAction(action)
    }

    // Runs while Control is held, recording included: a missed flagsChanged must not keep the mic on until the cap.
    private func tick() {
        guard NSEvent.modifierFlags.contains(.control) else { return controlReleased() }
        send(.tick(at: ProcessInfo.processInfo.systemUptime))
    }

    private func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)  // keeps ticking while a menu is open
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
