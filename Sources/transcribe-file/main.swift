// Runs a sound file through the same recognition as the app, in 100 ms pieces.
// Prints "…" for the preview, "+" for finished sentences during the audio, "=" for the whole text.
import AVFoundation
import DictaTideCore

let arguments = CommandLine.arguments
guard arguments.count >= 3 else {
    print("Usage: transcribe-file <models-dir> <audio-file> [language-code]")
    exit(1)
}

let clock = ContinuousClock()
guard let language = Language(rawValue: arguments.count > 3 ? arguments[3] : "auto") else {
    print("Supported codes: " + Language.allCases.map { $0.id }.joined(separator: ", "))
    exit(1)
}
let models = try SpeechModels(directory: URL(fileURLWithPath: arguments[1]), language: language)

let file = try AVAudioFile(forReading: URL(fileURLWithPath: arguments[2]))
let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
try file.read(into: buffer)
let samples = Resampler().convert(buffer)

let transcription = try Transcription(models: models)
var last = ""
var result = ""
let pushTime = try clock.measure {
    for start in stride(from: 0, to: samples.count, by: 1600) {
        guard let progress = try transcription.push(Array(samples[start..<min(start + 1600, samples.count)])) else { continue }
        if progress.preview != last {
            last = progress.preview
            print("… \(last)")
        }
        if !progress.ready.isEmpty {
            result += progress.ready
            print("+ \(Double(start + 1600) / 16000)s:\(progress.ready)")
        }
    }
}
let finishTime = try clock.measure { result += try transcription.finish() }
print("= \(result)")
print("audio \(Double(samples.count) / 16000)s, streaming \(pushTime), finish \(finishTime)")
