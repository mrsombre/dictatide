import AppKit
import os
import SwiftUI

/// The loudness of the microphone: written by an audio thread, read by the drawing code.
final class VoiceLevel {
    private let latest = OSAllocatedUnfairLock(initialState: 0.0)
    private var smoothed = 0.0
    private var lastRead = Date.distantPast

    func update(_ samples: [Float]) {
        guard !samples.isEmpty else { return }
        let power = samples.reduce(0) { $0 + $1 * $1 } / Float(samples.count)
        // Quiet speech is near -50 dB, loud speech near -15 dB.
        let decibels = 10 * log10(Double(max(power, 1e-10)))
        latest.withLock { $0 = min(max((decibels + 50) / 35, 0), 1) }
    }

    func reset() { latest.withLock { $0 = 0 } }

    /// The level from 0 to 1. Audio arrives about 10 times a second, so the value moves smoothly between updates.
    func value(at date: Date) -> Double {
        let elapsed = min(max(date.timeIntervalSince(lastRead), 0), 0.1)
        lastRead = date
        smoothed += (latest.withLock { $0 } - smoothed) * (1 - exp(-elapsed * 12))
        return smoothed
    }
}

/// Waves at the top center of the screen, below the camera, while the app records.
final class WavesPanel: NSPanel {
    static let height: CGFloat = 72

    init(dictation: Dictation) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: Self.height),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        ignoresMouseEvents = true
        let view = NSHostingView(rootView: WavesView(dictation: dictation))
        // By default the window shrinks to its content, and the content is empty between recordings.
        view.sizingOptions = []
        contentView = view
    }

    func show() {
        if let screen = NSScreen.underPointer {
            setFrameOrigin(NSPoint(x: screen.frame.midX - frame.width / 2, y: screen.contentTop - frame.height))
        }
        orderFrontRegardless()
    }
}

extension NSScreen {
    static var underPointer: NSScreen? {
        screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? main
    }

    /// The lower edge of the menu bar and the camera housing. In full screen the menu bar is hidden,
    /// but the housing still covers the top.
    var contentTop: CGFloat { min(visibleFrame.maxY, frame.maxY - safeAreaInsets.top) }
}

private struct WavesView: View {
    @ObservedObject var dictation: Dictation

    private static let waves: [(color: Color, length: Double, speed: Double, height: Double)] = [
        (.purple, 1.6, 2.6, 0.65),
        (.orange, 2.3, -3.4, 0.8),
        (.pink, 1.9, 4.2, 1),
    ]

    var body: some View {
        if dictation.phase == .listening {
            TimelineView(.animation) { timeline in
                Canvas { context, size in
                    draw(in: context, size: size, date: timeline.date)
                }
            }
        }
    }

    private func draw(in context: GraphicsContext, size: CGSize, date: Date) {
        // A small movement stays in silence: it shows that the recording is on.
        let level = 0.12 + 0.88 * dictation.voiceLevel.value(at: date)
        let time = date.timeIntervalSinceReferenceDate

        for wave in Self.waves {
            var path = Path()
            for x in stride(from: 0, through: size.width, by: 2) {
                let position = x / size.width
                let envelope = pow(sin(position * .pi), 2)
                let angle = position * wave.length * 2 * .pi + time * wave.speed
                let y = size.height / 2 + sin(angle) * envelope * level * wave.height * (size.height / 2 - 8)
                x == 0 ? path.move(to: CGPoint(x: x, y: y)) : path.addLine(to: CGPoint(x: x, y: y))
            }
            let shading = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [wave.color.opacity(0), wave.color, wave.color.opacity(0)]),
                startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0))
            var glow = context
            glow.addFilter(.blur(radius: 5))
            glow.stroke(path, with: shading, lineWidth: 6)
            context.stroke(path, with: shading, lineWidth: 2.5)
        }
    }
}
