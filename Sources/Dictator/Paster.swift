import AppKit
import Carbon.HIToolbox

/// Inserts text at the caret of the focused app: puts it on the clipboard, sends ⌘V, puts the old clipboard back.
/// Use it on the main queue.
enum Paster {
    /// The focused app reads the clipboard some time after ⌘V, and gives no signal when it is done.
    private static let readTime = 0.7
    /// The shortest time between two pastes, so the app reads the first text before the second replaces it.
    private static let interval = 0.25

    private static var pending = ""
    private static var lastPaste = Date.distantPast
    /// The user's clipboard while the clipboard holds dictated text.
    private static var saved: [NSPasteboardItem]?
    /// The clipboard state after the last write of this app.
    private static var ownChange = 0

    static func paste(_ text: String) {
        guard !text.isEmpty else { return }
        let isScheduled = !pending.isEmpty
        pending += text
        guard !isScheduled else { return }
        let delay = interval - Date.now.timeIntervalSince(lastPaste)
        if delay > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { pastePending() }
        } else {
            pastePending()
        }
    }

    private static func pastePending() {
        let pasteboard = NSPasteboard.general
        // The clipboard can still hold the previous dictated text, which must not replace the user's content.
        if saved == nil || pasteboard.changeCount != ownChange { saved = copyItems(of: pasteboard) }

        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(pending, forType: .string)
        // Clipboard managers skip items with this type (nspasteboard.org).
        item.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        pasteboard.writeObjects([item])
        let change = pasteboard.changeCount
        ownChange = change
        pending = ""
        lastPaste = .now

        sendCommandV()

        DispatchQueue.main.asyncAfter(deadline: .now() + readTime) {
            // A later paste restores the clipboard itself.
            guard ownChange == change else { return }
            if pasteboard.changeCount == change, let saved {
                pasteboard.clearContents()
                pasteboard.writeObjects(saved)
            }
            saved = nil
        }
    }

    private static func copyItems(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }
    }

    private static func sendCommandV() {
        // A private source: the user can hold the hotkey, and its modifier must not join the shortcut.
        let source = CGEventSource(stateID: .privateState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: isDown)
            event?.flags = .maskCommand
            event?.setIntegerValueField(.eventSourceUserData, value: HotkeyMonitor.ownEventMark)
            event?.post(tap: .cghidEventTap)
        }
    }
}
