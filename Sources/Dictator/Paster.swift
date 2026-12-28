import AppKit
import Carbon.HIToolbox

/// Inserts text at the caret of the focused app: puts it on the clipboard, sends ⌘V, puts the old clipboard back.
enum Paster {
    static func paste(_ text: String) {
        let pasteboard = NSPasteboard.general
        let saved = (pasteboard.pasteboardItems ?? []).map { item in
            let copy = NSPasteboardItem()
            for type in item.types {
                if let data = item.data(forType: type) { copy.setData(data, forType: type) }
            }
            return copy
        }

        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        // Clipboard managers skip items with this type (nspasteboard.org).
        item.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.TransientType"))
        pasteboard.writeObjects([item])
        let change = pasteboard.changeCount

        let source = CGEventSource(stateID: .privateState)
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: isDown)
            event?.flags = .maskCommand
            event?.setIntegerValueField(.eventSourceUserData, value: HotkeyMonitor.ownEventMark)
            event?.post(tap: .cghidEventTap)
        }

        // The focused app reads the clipboard some time after ⌘V, and gives no signal when it is done.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            guard pasteboard.changeCount == change else { return }
            pasteboard.clearContents()
            pasteboard.writeObjects(saved)
        }
    }
}
