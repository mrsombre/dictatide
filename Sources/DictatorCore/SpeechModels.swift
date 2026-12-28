import CTinyASR
import Foundation

public struct SpeechError: LocalizedError {
    public let errorDescription: String?
    init(_ message: String) { errorDescription = message }
}

public enum Language: String, CaseIterable, Identifiable {
    case auto, en, ru, uk, de, fr, it, es, pt, ja
    case simplifiedChinese = "zh-Hans"
    case traditionalChinese = "zh-Hant"

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .auto: "Auto (English / Russian)"
        case .en: "English"
        case .ru: "Russian"
        case .uk: "Ukrainian"
        case .de: "German"
        case .fr: "French"
        case .it: "Italian"
        case .es: "Spanish"
        case .pt: "Portuguese"
        case .ja: "Japanese"
        case .simplifiedChinese: "Chinese (Simplified)"
        case .traditionalChinese: "Chinese (Traditional)"
        }
    }

    var model: String {
        switch self {
        case .auto, .en, .ru, .uk: "en-ru-uk"
        case .fr, .de: "fr-de"
        case .it, .es, .pt: "en-es-it-pt"
        case .ja: "ja"
        case .simplifiedChinese, .traditionalChinese: "zh"
        }
    }
}

/// The loaded recognizer and language detector. Each transcription retains its model until the session ends.
public final class SpeechModels {
    let language: Language
    let recognizer: OpaquePointer
    private var detector: OpaquePointer?

    public init(directory: URL, language: Language) throws {
        func path(_ name: String) -> String { directory.appendingPathComponent(name).path }

        let modelPath = path(language.model + ".tzf")
        let vadPath = path("silero_vad.onnx")
        var error = [CChar](repeating: 0, count: 512)
        guard let recognizer = tinyasr_load_file(modelPath, vadPath, &error, error.count) else {
            throw SpeechError("Cannot load the speech model: \(String(cString: error))")
        }
        self.language = language
        self.recognizer = recognizer
        var cores: Int32 = 0
        var size = MemoryLayout<Int32>.size
        sysctlbyname("hw.perflevel0.physicalcpu", &cores, &size, nil, 0)
        let threads = UInt32(min(max(cores, 1), 4))
        tinyasr_set_threads(recognizer, threads)

        guard language == .auto else { return }
        let detectorData = try Data(contentsOf: URL(fileURLWithPath: path("tinylid.bin")))
        let vadData = try Data(contentsOf: URL(fileURLWithPath: vadPath))
        let detector = detectorData.withUnsafeBytes {
            tinylid_load($0.bindMemory(to: UInt8.self).baseAddress, $0.count)
        }
        guard let detector else {
            throw SpeechError("Cannot load the language detection model")
        }
        tinylid_set_threads(detector, threads)
        _ = vadData.withUnsafeBytes {
            tinylid_set_vad(detector, $0.bindMemory(to: UInt8.self).baseAddress, $0.count)
        }

        self.detector = detector
    }

    deinit {
        tinyasr_free(recognizer)
        if let detector { tinylid_free(detector) }
    }

    /// The likeliest of the "Auto" languages, or nil when the audio has no speech.
    func detectLanguage(_ samples: [Float]) -> (code: String, probability: Float)? {
        guard let detector else { return nil }
        var code = [CChar](repeating: 0, count: 32)
        var probability: Float = 0
        guard tinylid_detect(detector, samples, samples.count, "en,ru", &code, code.count, &probability) == 1 else {
            return nil
        }
        return (String(cString: code), probability)
    }
}
