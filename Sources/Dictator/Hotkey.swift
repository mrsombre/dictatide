import AppKit
import Carbon.HIToolbox

/// One key held during dictation: a modifier or a function key.
struct Hotkey: Equatable {
    let keyCode: Int

    static let rightCommand = Hotkey(keyCode: kVK_RightCommand)

    // The mask is the bit of the event flags that belongs to this one physical key
    // (NX_DEVICE…KEYMASK of IOLLEvent.h); the public flags don't tell left from right.
    private static let modifiers: [Int: (name: String, mask: UInt64)] = [
        kVK_Command: ("Left ⌘", 0x08),
        kVK_RightCommand: ("Right ⌘", 0x10),
        kVK_Shift: ("Left ⇧", 0x02),
        kVK_RightShift: ("Right ⇧", 0x04),
        kVK_Option: ("Left ⌥", 0x20),
        kVK_RightOption: ("Right ⌥", 0x40),
        kVK_Control: ("Left ⌃", 0x01),
        kVK_RightControl: ("Right ⌃", 0x2000),
        kVK_Function: ("fn", CGEventFlags.maskSecondaryFn.rawValue),
    ]

    private static let functionKeys = [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ]

    /// nil for a key that text input needs.
    init?(supported keyCode: Int) {
        guard Self.modifiers[keyCode] != nil || Self.functionKeys.contains(keyCode) else { return nil }
        self.keyCode = keyCode
    }

    private init(keyCode: Int) { self.keyCode = keyCode }

    var name: String {
        Self.modifiers[keyCode]?.name ?? "F\(Self.functionKeys.firstIndex(of: keyCode)! + 1)"
    }

    /// nil for a function key.
    var modifierMask: UInt64? { Self.modifiers[keyCode]?.mask }
}
