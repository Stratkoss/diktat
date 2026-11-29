import AppKit
import Carbon.HIToolbox

enum PasteOutcome { case pasted, blockedSecureInput }

/// Pastes through the clipboard with a synthetic ⌘V, then puts the user's clipboard back.
@MainActor
enum Paster {
    static func paste(_ text: String) -> PasteOutcome {
        // A password field is focused: synthetic keystrokes would be swallowed or land somewhere unexpected.
        guard !IsSecureEventInputEnabled() else { return .blockedSecureInput }

        let pasteboard = NSPasteboard.general
        let saved = (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        let ours = pasteboard.changeCount

        // shortcut: key code 9 is the physical V position (QWERTY/QWERTZ); Dvorak-style layouts won't paste, map via the layout if users ask
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: keyDown)
            event?.flags = .maskCommand  // exactly ⌘, so a modifier still held by the user can't leak in
            event?.post(tap: .cghidEventTap)
        }

        Task {
            try? await Task.sleep(for: .milliseconds(500))
            // Someone else wrote to the clipboard meanwhile: theirs wins.
            guard pasteboard.changeCount == ours else { return }
            pasteboard.clearContents()
            pasteboard.writeObjects(saved)
        }
        return .pasted
    }
}
