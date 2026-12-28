import AppKit
import SwiftUI

/// Shows the live text at the top of the screen, below the waves. It never takes the focus from the app that gets the text.
final class PreviewPanel: NSPanel {
    init(dictation: Dictation) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 110),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        ignoresMouseEvents = true
        contentView = NSHostingView(rootView: PreviewView(dictation: dictation))
    }

    func show() {
        if let screen = NSScreen.underPointer {
            setFrameOrigin(NSPoint(
                x: screen.frame.midX - frame.width / 2,
                y: screen.contentTop - WavesPanel.height - frame.height))
        }
        orderFrontRegardless()
    }
}

private struct PreviewView: View {
    @ObservedObject var dictation: Dictation

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: dictation.phase == .listening ? "mic.fill" : "ellipsis")
                .foregroundStyle(dictation.phase == .listening ? .red : .secondary)
            Text(dictation.preview.isEmpty ? "Listening…" : dictation.preview)
                .lineLimit(3)
                .truncationMode(.head)
        }
        .font(.system(size: 15))
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}
