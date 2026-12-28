// Runs a sound file through the same recognition as the app, in 100 ms pieces.
import AVFoundation
import DictatorCore

let arguments = CommandLine.arguments
guard arguments.count >= 3 else {
    print("Usage: transcribe-file <models-dir> <audio-file> [auto|en|ru|uk]")
    exit(1)
}

let clock = ContinuousClock()
let models = try SpeechModels(directory: URL(fileURLWithPath: arguments[1]))
let language = arguments.count > 3 ? Language(rawValue: arguments[3])! : .auto

let file = try AVAudioFile(forReading: URL(fileURLWithPath: arguments[2]))
let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length))!
try file.read(into: buffer)
let samples = Resampler().convert(buffer)

let transcription = try Transcription(models: models, language: language)
var last = ""
let pushTime = try clock.measure {
    for start in stride(from: 0, to: samples.count, by: 1600) {
        if let text = try transcription.push(Array(samples[start..<min(start + 1600, samples.count)])), text != last {
            last = text
            print("… \(text)")
        }
    }
}
var result = ""
let finishTime = try clock.measure { result = try transcription.finish() }
print("= \(result)")
print("audio \(Double(samples.count) / 16000)s, streaming \(pushTime), finish \(finishTime)")
