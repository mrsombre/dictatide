import AVFoundation
import DictaTideCore

/// Records the default input device. Use it from one serial queue.
final class Microphone {
    private let engine = AVAudioEngine()
    private let resampler = Resampler()
    private let queue: DispatchQueue
    private let onSamples: ([Float]) -> Void
    private var observer: NSObjectProtocol?
    private var stopped = false

    /// `onSamples` runs on an audio thread.
    init(queue: DispatchQueue, onSamples: @escaping ([Float]) -> Void) {
        self.queue = queue
        self.onSamples = onSamples
    }

    func start() throws {
        // The engine stops when the device changes its format. Bluetooth headsets do this
        // each time their microphone turns on.
        observer = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil
        ) { [weak self] _ in
            self?.queue.async {
                guard let self, !self.stopped else { return }
                self.engine.inputNode.removeTap(onBus: 0)
                try? self.run()
            }
        }
        try run()
    }

    func stop() {
        stopped = true
        if let observer { NotificationCenter.default.removeObserver(observer) }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
    }

    private func run() throws {
        let input = engine.inputNode
        guard input.outputFormat(forBus: 0).sampleRate > 0 else {
            throw CocoaError(.featureUnsupported, userInfo: [NSLocalizedDescriptionKey: "No microphone found"])
        }
        input.installTap(onBus: 0, bufferSize: 4096, format: nil) { [resampler, onSamples] buffer, _ in
            onSamples(resampler.convert(buffer))
        }
        engine.prepare()
        try engine.start()
    }
}
