import CTinyASR
import Foundation

/// Turns the audio of one dictation into text. Not thread-safe: use it from one serial queue.
public final class Transcription {
    public static let sampleRate = 16_000

    public struct Progress {
        /// The whole text so far. Its last sentence can still change.
        public let preview: String
        /// New finished sentences, or an empty string. They never change, and each part is returned once.
        public let ready: String
    }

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
    /// The number of committed words already returned to the caller.
    private var returned = 0
    /// False while "Auto" can still change the language. Text is returned as ready only after this.
    private var isLanguageFinal: Bool

    // Used by "Auto" until the language is final: the recording, and its length at which to try the next detection.
    private var recording: [Float] = []
    private var nextDetection = sampleRate * 3 / 2

    public init(models: SpeechModels, language: Language) throws {
        self.models = models
        self.language = language
        isLanguageFinal = language != .auto
        if language != .auto { try start(language.rawValue) }
    }

    deinit { tinyasr_session_free(session) }

    /// Adds 16 kHz mono audio. Returns the progress when the text has changed.
    public func push(_ samples: [Float]) throws -> Progress? {
        let preview = isLanguageFinal ? feed(samples) : try detectAndFeed(samples)
        return preview.map { Progress(preview: $0, ready: isLanguageFinal ? takeReady() : "") }
    }

    private func detectAndFeed(_ samples: [Float]) throws -> String? {
        recording += samples
        var preview: String?
        if session != nil {
            let count = committed.count
            preview = feed(samples)
            // Text that the user already has cannot change its language, so check the language
            // on the longer recording before the first sentence is returned.
            guard committed.count > count else { return preview }
        } else {
            guard recording.count >= nextDetection else { return nil }
            nextDetection = recording.count + Self.sampleRate
        }

        guard let detected = models.detectLanguage(recording), detected.probability > 0.8 else { return preview }
        if detected.code != sessionLanguage {
            try start(detected.code)
            preview = feed(recording)
        }
        if !committed.isEmpty {
            isLanguageFinal = true
            recording = []
        }
        return preview
    }

    /// Ends the audio and returns the text that `push` has not returned as ready.
    public func finish() throws -> String {
        // The full recording gives a more reliable language than its first seconds,
        // so a wrong early guess is corrected by a second recognition.
        if !isLanguageFinal {
            guard let detected = models.detectLanguage(recording) else { return "" }
            if detected.code != sessionLanguage {
                try start(detected.code)
                _ = feed(recording)
            }
        }
        _ = apply(tinyasr_session_finish(session))

        // The model marks an unfinished sentence with "...".
        var text = takeReady()
        if text.hasSuffix("...") { text.removeLast(3) }
        return text
    }

    /// The committed words not returned before, with a space in front when they follow earlier text.
    private func takeReady() -> String {
        let words = committed[returned...]
        guard let first = words.first else { return "" }
        let separator = returned > 0 && first.join != true ? " " : ""
        returned = committed.count
        return separator + Self.join(Array(words))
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
