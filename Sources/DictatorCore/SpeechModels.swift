import CTinyASR
import Foundation

public struct SpeechError: LocalizedError {
    public let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

public enum Language: String, CaseIterable, Identifiable {
    case auto, en, ru, uk

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .auto: "Auto (English / Russian)"
        case .en: "English"
        case .ru: "Russian"
        case .uk: "Ukrainian"
        }
    }
}

/// The loaded recognizer and language detector. They stay in memory for the life of the app.
public final class SpeechModels {
    let recognizer: OpaquePointer
    private let detector: OpaquePointer

    public init(directory: URL) throws {
        func path(_ name: String) -> String { directory.appendingPathComponent(name).path }

        var error = [CChar](repeating: 0, count: 512)
        guard let recognizer = tinyasr_load_file(path("en-ru-uk.tzf"), path("silero_vad.onnx"), &error, error.count) else {
            throw SpeechError("Cannot load the speech model: \(String(cString: error))")
        }
        var cores: Int32 = 0
        var size = MemoryLayout<Int32>.size
        sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, nil, 0)
        let threads = UInt32(min(max(cores, 1), 4))
        tinyasr_set_threads(recognizer, threads)

        let detectorData = try Data(contentsOf: URL(fileURLWithPath: path("tinylid.bin")))
        let vadData = try Data(contentsOf: URL(fileURLWithPath: path("silero_vad.onnx")))
        let detector = detectorData.withUnsafeBytes {
            tinylid_load($0.bindMemory(to: UInt8.self).baseAddress, $0.count)
        }
        guard let detector else {
            tinyasr_free(recognizer)
            throw SpeechError("Cannot load the language detection model")
        }
        tinylid_set_threads(detector, threads)
        _ = vadData.withUnsafeBytes {
            tinylid_set_vad(detector, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
        }

        self.recognizer = recognizer
        self.detector = detector
    }

    deinit {
        tinyasr_free(recognizer)
        tinylid_free(detector)
    }

    /// The likeliest of the "Auto" languages, or nil when the audio has no speech.
    func detectLanguage(_ samples: [Float]) -> (code: String, probability: Float)? {
        var code = [CChar](repeating: 0, count: 32)
        var probability: Float = 0
        guard tinylid_detect(detector, samples, samples.count, "en,ru", &code, code.count, &probability) == 1 else {
            return nil
        }
        return (String(cString: code), probability)
    }
}
