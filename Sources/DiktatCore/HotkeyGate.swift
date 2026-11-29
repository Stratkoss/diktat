import Foundation

public enum HotkeyEvent: Sendable {
    case controlDown(at: TimeInterval)
    case controlUp(at: TimeInterval)
    case otherKeyDown
    case otherModifierDown
    case tick(at: TimeInterval)
}

public enum HotkeyAction: Equatable, Sendable {
    case start, finish, cancel
}

/// Push-to-talk automat pro samotný Control: nahrávání začne až po `holdDelay`
/// a jakákoli další klávesa nebo modifikátor (Ctrl+C, Ctrl+Shift…) ho znehodnotí.
public struct HotkeyGate: Sendable {
    public static let holdDelay: TimeInterval = 0.3

    private enum State: Sendable {
        case idle
        case pending(since: TimeInterval)
        case recording
        case poisoned // do puštění Control se ignoruje vše
    }

    private var state = State.idle

    public init() {}

    public mutating func handle(_ e: HotkeyEvent) -> HotkeyAction? {
        switch (state, e) {
        case (.idle, .controlDown(let t)):
            state = .pending(since: t)
        case (.pending(let since), .tick(let t)) where t - since >= Self.holdDelay:
            state = .recording
            return .start
        case (.pending, .otherKeyDown), (.pending, .otherModifierDown):
            state = .poisoned
        case (.recording, .otherKeyDown), (.recording, .otherModifierDown):
            state = .poisoned
            return .cancel
        case (.recording, .controlUp):
            state = .idle
            return .finish
        case (.pending, .controlUp), (.poisoned, .controlUp):
            state = .idle
        default:
            break
        }
        return nil
    }
}
