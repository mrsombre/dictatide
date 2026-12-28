import CTinyASR
import Foundation

/// Turns the audio of one dictation into text. Not thread-safe: use it from one serial queue.
public final class Transcription {
    public static let sampleRate = 16_000

    private struct Event: Decodable {
        struct Word: Decodable {
            let text: String
            let join: Bool?
        }

        let type: String
        let words: [Word]?
        let open: [Word]?
        let tail: [Word]?
    }

    private let models: SpeechModels
    private let language: Language
    private var session: OpaquePointer?
    private var sessionLanguage: String?
    private var committed: [Event.Word] = []

    // Used by "Auto" only: the whole recording, and its length at which to try the next detection.
    private var recording: [Float] = []
    private var nextDetection = sampleRate * 3 / 2

    public init(models: SpeechModels, language: Language) throws {
        self.models = models
        self.language = language
        if language != .auto { try start(language.rawValue) }
    }

    deinit { tinyasr_session_free(session) }

    /// Adds 16 kHz mono audio. Returns the text recognized so far when it has changed.
    public func push(_ samples: [Float]) throws -> String? {
        guard language == .auto else { return feed(samples) }

        recording += samples
        if session != nil { return feed(samples) }
        guard recording.count >= nextDetection else { return nil }

        nextDetection = recording.count + Self.sampleRate
        guard let detected = models.detectLanguage(recording), detected.probability > 0.8 else { return nil }
        try start(detected.code)
        return feed(recording)
    }

    /// Ends the audio and returns the final text.
    public func finish() throws -> String {
        // The full recording gives a more reliable language than its first seconds,
        // so a wrong early guess is corrected by a second recognition.
        if language == .auto {
            guard let detected = models.detectLanguage(recording) else { return "" }
            if detected.code != sessionLanguage {
                try start(detected.code)
                _ = feed(recording)
            }
        }
        _ = apply(tinyasr_session_finish(session))

        // The model marks an unfinished sentence with "...".
        var text = Self.join(committed)
        if text.hasSuffix("...") { text.removeLast(3) }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func start(_ code: String) throws {
        tinyasr_session_free(session)
        committed = []
        var error = [CChar](repeating: 0, count: 512)
        session = tinyasr_session_new(models.recognizer, code, nil, 0, 0, &error, error.count)
        guard session != nil else { throw SpeechError(String(cString: error)) }
        sessionLanguage = code
    }

    private func feed(_ samples: [Float]) -> String? {
        apply(tinyasr_session_push(session, samples, samples.count))
    }

    private func apply(_ json: UnsafePointer<CChar>?) -> String? {
        guard let json,
              let events = try? JSONDecoder().decode([Event].self, from: Data(String(cString: json).utf8))
        else { return nil }

        var preview: [Event.Word]?
        for event in events {
            switch event.type {
            case "commit":
                committed += event.words ?? []
                preview = preview ?? []
            case "partial":
                preview = (event.open ?? []) + (event.tail ?? [])
            default:
                break
            }
        }
        return preview.map { Self.join(committed + $0) }
    }

    private static func join(_ words: [Event.Word]) -> String {
        words.reduce(into: "") { text, word in
            if !text.isEmpty, word.join != true { text += " " }
            text += word.text
        }
    }
}
