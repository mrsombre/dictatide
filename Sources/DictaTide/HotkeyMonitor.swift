import AppKit

/// Watches the hotkey in every app. Needs the Accessibility permission.
final class HotkeyMonitor {
    /// Marks the events this app posts, so the monitor ignores them.
    static let ownEventMark: Int64 = 0x4449_4354

    var hotkey: Hotkey
    var isActive = true { didSet { if !isActive { isHeld = false } } }
    var onPress: () -> Void = {}
    var onRelease: () -> Void = {}
    /// Another key was pressed while the hotkey was held: the user typed a shortcut.
    var onCancel: () -> Void = {}

    private var tap: CFMachPort?
    private var isHeld = false

    init(hotkey: Hotkey) { self.hotkey = hotkey }

    /// Returns false while the Accessibility permission is missing.
    func start() -> Bool {
        if tap != nil { return true }
        let types: [CGEventType] = [.flagsChanged, .keyDown, .keyUp]
        tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: types.reduce(0) { $0 | 1 << $1.rawValue },
            callback: { _, type, event, context in
                let monitor = Unmanaged<HotkeyMonitor>.fromOpaque(context!).takeUnretainedValue()
                return monitor.handle(type, event) ? nil : Unmanaged.passUnretained(event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque())
        guard let tap else { return false }
        CFRunLoopAddSource(CFRunLoopGetMain(), CFMachPortCreateRunLoopSource(nil, tap, 0), .commonModes)
        return true
    }

    /// Returns true to hide the event from other apps.
    private func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            // The release can be lost while the tap was off.
            if isHeld, !CGEventSource.keyState(.combinedSessionState, key: CGKeyCode(hotkey.keyCode)) { release() }
            return false
        }
        guard isActive, event.getIntegerValueField(.eventSourceUserData) != Self.ownEventMark else { return false }

        let isHotkey = event.getIntegerValueField(.keyboardEventKeycode) == hotkey.keyCode
        if let mask = hotkey.modifierMask {
            if type == .flagsChanged, isHotkey {
                event.flags.rawValue & mask != 0 ? press() : release()
            } else if type == .keyDown {
                cancel()
            }
            return false
        }

        if isHotkey, type == .keyDown { press() }
        if isHotkey, type == .keyUp { release() }
        if !isHotkey, type == .keyDown { cancel() }
        return isHotkey
    }

    private var isRepeat = false

    private func press() {
        guard !isHeld, !isRepeat else { return }
        isHeld = true
        isRepeat = true
        onPress()
    }

    private func release() {
        isRepeat = false
        guard isHeld else { return }
        isHeld = false
        onRelease()
    }

    private func cancel() {
        guard isHeld else { return }
        isHeld = false
        onCancel()
    }
}
