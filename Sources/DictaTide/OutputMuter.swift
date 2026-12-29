import AudioToolbox
import CoreAudio

/// Silences the default output device and later puts back its earlier state.
final class OutputMuter {
    private var restore: (() -> Void)?

    /// Returns false when the device has neither a mute switch nor a volume control.
    func mute() -> Bool {
        if restore != nil { return true }
        guard let device = defaultOutput() else { return false }

        let muteAddress = address(kAudioDevicePropertyMute)
        if let muted: UInt32 = get(device, muteAddress), set(device, muteAddress, UInt32(1)) {
            restore = { [self] in _ = set(device, muteAddress, muted) }
            return true
        }
        let volumeAddress = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        if let volume: Float32 = get(device, volumeAddress), set(device, volumeAddress, Float32(0)) {
            restore = { [self] in _ = set(device, volumeAddress, volume) }
            return true
        }
        return false
    }

    func unmute() {
        restore?()
        restore = nil
    }

    private func defaultOutput() -> AudioDeviceID? {
        let address = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain)
        let device: AudioDeviceID? = get(AudioObjectID(kAudioObjectSystemObject), address)
        return device == kAudioObjectUnknown ? nil : device
    }

    private func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
    }

    private func get<T: Numeric & BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> T? {
        var address = address
        var value: T = 0
        var size = UInt32(MemoryLayout<T>.size)
        return AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value) == noErr ? value : nil
    }

    private func set<T: Numeric & BitwiseCopyable>(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress, _ value: T) -> Bool {
        var address = address
        var value = value
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(object, &address, &settable) == noErr, settable.boolValue else { return false }
        return AudioObjectSetPropertyData(object, &address, 0, nil, UInt32(MemoryLayout<T>.size), &value) == noErr
    }
}
