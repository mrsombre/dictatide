import AppKit
import AVFoundation
import Carbon.HIToolbox
import DictaTideCore

/// The state of the app: settings, permissions and the current dictation.
final class Dictation: ObservableObject {
    enum Phase { case loading, unavailable, idle, listening, transcribing }

    @Published private(set) var phase = Phase.loading
    @Published private(set) var preview = ""
    @Published private(set) var message: String?
    @Published private(set) var hasAccessibility = false
    @Published private(set) var hasMicrophone = false

    @Published var isEnabled: Bool {
        didSet {
            defaults.set(isEnabled, forKey: "enabled")
            updateMonitor()
        }
    }
    @Published private(set) var language: Language
    @Published var hotkey: Hotkey {
        didSet {
            defaults.set(hotkey.keyCode, forKey: "hotkey")
            monitor.hotkey = hotkey
        }
    }
    /// True while the settings window waits for a new hotkey.
    @Published private(set) var isChoosingHotkey = false { didSet { updateMonitor() } }

    /// One press of the hotkey. Every property is used on `speechQueue` only,
    /// except `microphone` (`audioQueue`) and `isCancelled` (main queue).
    private final class Recording {
        var microphone: Microphone?
        var transcription: Transcription?
        var error: Error?
        var isCancelled = false
    }

    let voiceLevel = VoiceLevel()

    private let defaults = UserDefaults.standard
    private let monitor: HotkeyMonitor
    private let muter = OutputMuter()
    private let audioQueue = DispatchQueue(label: "audio", qos: .userInteractive)
    private let speechQueue = DispatchQueue(label: "speech", qos: .userInteractive)
    private var models: SpeechModels?
    private var current: Recording?
    private var keyMonitor: Any?

    init() {
        isEnabled = defaults.object(forKey: "enabled") as? Bool ?? true
        language = defaults.string(forKey: "language").flatMap(Language.init) ?? .auto
        let hotkey = (defaults.object(forKey: "hotkey") as? Int).flatMap(Hotkey.init(supported:)) ?? .rightCommand
        self.hotkey = hotkey
        monitor = HotkeyMonitor(hotkey: hotkey)
        monitor.onPress = { [weak self] in self?.begin() }
        monitor.onRelease = { [weak self] in self?.end() }
        monitor.onCancel = { [weak self] in self?.cancel() }
        updateMonitor()
    }

    func start() {
        AVCaptureDevice.requestAccess(for: .audio) { _ in }
        _ = Self.checkAccessibility(prompt: true)
        checkPermissions()
        // macOS sends no notification when the user changes a permission.
        Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in self?.checkPermissions() }

        loadLanguage(language)
    }

    func loadLanguage(_ selection: Language) {
        guard current == nil, phase != .transcribing else { return }
        phase = .loading
        message = nil
        let directory = Bundle.main.resourceURL!.appendingPathComponent("models")
        speechQueue.async {
            let result = Result { try SpeechModels(directory: directory, language: selection) }
            DispatchQueue.main.async {
                switch result {
                case .success(let models):
                    self.models = models
                    self.language = selection
                    self.defaults.set(selection.rawValue, forKey: "language")
                case .failure(let error):
                    self.message = error.localizedDescription
                }
                self.phase = self.models == nil ? .unavailable : .idle
            }
        }
    }

    /// Stops a dictation in progress and gives the sound back. Sentences already inserted stay.
    func cancel() {
        guard let recording = current else { return }
        recording.isCancelled = true
        current = nil
        phase = .idle
        audioQueue.async { recording.microphone?.stop() }
        muter.unmute()
    }

    /// Takes the next supported key pressed in the settings window as the hotkey. Esc keeps the old one.
    func chooseHotkey() {
        isChoosingHotkey = true
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: [.flagsChanged, .keyDown]) { [weak self] event in
            if let hotkey = Hotkey(supported: Int(event.keyCode)) {
                self?.hotkey = hotkey
                self?.stopChoosingHotkey()
            } else if Int(event.keyCode) == kVK_Escape {
                self?.stopChoosingHotkey()
            }
            return nil
        }
    }

    func stopChoosingHotkey() {
        guard isChoosingHotkey else { return }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        isChoosingHotkey = false
    }

    private func updateMonitor() {
        monitor.isActive = isEnabled && !isChoosingHotkey
        if !monitor.isActive { cancel() }
    }

    /// Since macOS 27.3 the user can allow control of single apps only. The hotkey needs access to all apps,
    /// and the plain check also returns true for single apps.
    private static func checkAccessibility(prompt: Bool) -> Bool {
        var options: [String: Any] = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt]
        if #available(macOS 27.3, *) {
            options[kAXTrustedCheckOptionTargetBundleIdentifier as String] = kAXTrustedCheckTargetAllApplications
        }
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    private func checkPermissions() {
        let accessibility = Self.checkAccessibility(prompt: false) && monitor.start()
        let microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        if accessibility != hasAccessibility { hasAccessibility = accessibility }
        if microphone != hasMicrophone { hasMicrophone = microphone }
    }

    private func begin() {
        guard phase != .loading, let models, hasMicrophone else { return }
        let recording = Recording()
        current = recording
        voiceLevel.reset()
        phase = .listening
        preview = ""
        message = muter.mute() ? nil : "This output device has no mute control"

        speechQueue.async {
            do { recording.transcription = try Transcription(models: models) }
            catch { recording.error = error }
        }
        audioQueue.async {
            let microphone = Microphone(queue: self.audioQueue) { samples in
                self.voiceLevel.update(samples)
                self.speechQueue.async { self.recognize(samples, in: recording) }
            }
            recording.microphone = microphone
            do { try microphone.start() }
            catch { self.speechQueue.async { recording.error = error } }
        }
    }

    private func recognize(_ samples: [Float], in recording: Recording) {
        guard recording.error == nil else { return }
        do {
            guard let progress = try recording.transcription?.push(samples) else { return }
            DispatchQueue.main.async {
                if self.current === recording { self.preview = progress.preview }
                if !recording.isCancelled { Paster.paste(progress.ready) }
            }
        } catch {
            recording.error = error
        }
    }

    private func end() {
        guard let recording = current else { return }
        current = nil
        phase = .transcribing

        // People release the key together with the last sound, and the microphone delivers audio with a delay.
        audioQueue.asyncAfter(deadline: .now() + 0.2) {
            recording.microphone?.stop()
            DispatchQueue.main.async {
                if self.current == nil { self.muter.unmute() }
            }
            self.speechQueue.async {
                let result = Result {
                    if let error = recording.error { throw error }
                    return try recording.transcription?.finish() ?? ""
                }
                DispatchQueue.main.async { self.deliver(result) }
            }
        }
    }

    private func deliver(_ result: Result<String, Error>) {
        if current == nil, phase == .transcribing { phase = .idle }
        switch result {
        case .success(let text):
            Paster.paste(text)
        case .failure(let error):
            message = error.localizedDescription
        }
    }
}
