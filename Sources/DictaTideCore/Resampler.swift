import AVFoundation

/// Converts audio buffers of any format to 16 kHz mono samples.
public final class Resampler {
    private static let output = AVAudioFormat(
        commonFormat: .pcmFormatFloat32, sampleRate: Double(Transcription.sampleRate), channels: 1, interleaved: false)!

    private var converter: AVAudioConverter?

    public init() {}

    public func convert(_ buffer: AVAudioPCMBuffer) -> [Float] {
        guard buffer.frameLength > 0, let mono = firstChannel(of: buffer) else { return [] }
        if converter?.inputFormat != mono.format {
            converter = AVAudioConverter(from: mono.format, to: Self.output)
        }
        let ratio = Self.output.sampleRate / mono.format.sampleRate
        let capacity = AVAudioFrameCount(Double(mono.frameLength) * ratio) + 64
        guard let converter, let result = AVAudioPCMBuffer(pcmFormat: Self.output, frameCapacity: capacity) else { return [] }

        var consumed = false
        converter.convert(to: result, error: nil) { _, status in
            status.pointee = consumed ? .noDataNow : .haveData
            defer { consumed = true }
            return consumed ? nil : mono
        }
        return Array(UnsafeBufferPointer(start: result.floatChannelData![0], count: Int(result.frameLength)))
    }

    /// AVAudioConverter has no downmix for microphone arrays with more than two channels, so one channel is used.
    private func firstChannel(of buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let source = buffer.floatChannelData,
              let format = AVAudioFormat(standardFormatWithSampleRate: buffer.format.sampleRate, channels: 1),
              let mono = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: buffer.frameLength)
        else { return nil }
        mono.frameLength = buffer.frameLength
        for frame in 0..<Int(buffer.frameLength) {
            mono.floatChannelData![0][frame] = source[0][frame * buffer.stride]
        }
        return mono
    }
}
