import AppKit
import DictaTideCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var dictation: Dictation
    let showHelp: (Permission) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let coral = Color(red: 1, green: 0.38, blue: 0.28)

    var body: some View {
        VStack(spacing: 14) {
            header
            VStack(spacing: 0) {
                row("keyboard", "Hold to talk") {
                    Button(dictation.isChoosingHotkey ? "Press a key…" : dictation.hotkey.name) {
                        dictation.isChoosingHotkey ? dictation.stopChoosingHotkey() : dictation.chooseHotkey()
                    }
                    .controlSize(.large)
                    .help("Choose a modifier key or F1–F20. Press Esc to cancel.")
                }
                Divider().padding(.leading, 40)
                row("globe", "Language") {
                    Picker("Language", selection: Binding(get: { dictation.language }, set: dictation.loadLanguage)) {
                        ForEach(Language.allCases) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                    .controlSize(.large)
                    .fixedSize()
                    .disabled(![.idle, .unavailable].contains(dictation.phase) || dictation.isChoosingHotkey)
                }
            }
            .padding(.horizontal, 16)
            .background(.background, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(.primary.opacity(0.08)))

            if !dictation.hasAccessibility {
                permission(.accessibility, "Detect the hotkey and paste text")
            }
            if !dictation.hasMicrophone {
                permission(.microphone, "Record your voice")
            }
            if let message = dictation.message {
                Label(message, systemImage: "exclamationmark.triangle")
                    .font(.callout).foregroundStyle(.orange).fixedSize(horizontal: false, vertical: true)
            }
            Label("Speech stays on this Mac", systemImage: "lock.fill")
                .font(.caption).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 22)
                .overlay(alignment: .trailing) {
                    Button {
                        showHelp(dictation.hasAccessibility && !dictation.hasMicrophone ? .microphone : .accessibility)
                    } label: {
                        Image(systemName: "questionmark.circle").font(.title2)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Permission setup help")
                    .help("Show permission setup steps")
                }
        }
        .padding(16)
        .frame(width: 448)
        .background(Color(nsColor: .windowBackgroundColor))
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            dictation.stopChoosingHotkey()
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                Text("DictaTide").font(.system(size: 20, weight: .bold, design: .rounded))
                Spacer()
                Toggle("Dictation", isOn: $dictation.isEnabled)
                    .toggleStyle(.switch).labelsHidden().tint(coral)
                    .background(dictation.isEnabled ? coral : Color.white.opacity(0.2), in: Capsule())
            }
            ZStack {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: dictation.phase != .listening || reduceMotion)) { timeline in
                    let level = dictation.phase == .listening && !reduceMotion ? dictation.voiceLevel.value(at: timeline.date) : 0
                    Canvas { context, size in
                        for i in -30...30 {
                            let distance = Double(abs(i))
                            let peak = (1 + cos(distance * 0.78)) / 2
                            let height = 3 + (12 + 24 * peak + level * 38) * (1 - distance / 32)
                            let rect = CGRect(x: size.width / 2 + CGFloat(i * 6) - 1.5, y: (size.height - height) / 2,
                                              width: 3, height: height)
                            let color = i < 0 ? Color.orange : Color.pink
                            context.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(color.opacity(1 - distance / 34)))
                        }
                    }
                }
                .frame(height: 76)
                Image(systemName: dictation.isEnabled ? "mic.fill" : "mic.slash.fill")
                    .font(.system(size: 28, weight: .medium))
                    .frame(width: 62, height: 62)
                    .background(LinearGradient(colors: [.orange, coral, .pink], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
                    .overlay(Circle().stroke(.white.opacity(0.3)))
                    .shadow(color: coral.opacity(0.4), radius: 14)
            }
            .accessibilityHidden(true)
            .saturation(dictation.isEnabled ? 1 : 0)
            Text(status).font(.headline)
        }
        .foregroundStyle(.white)
        .padding(20)
        .background(LinearGradient(colors: [Color(red: 0.14, green: 0.13, blue: 0.2), Color(red: 0.22, green: 0.1, blue: 0.16)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20))
    }

    private func row<Control: View>(_ icon: String, _ title: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(coral)
                .frame(width: 28, height: 28)
                .background(coral.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            Text(title).fontWeight(.medium)
            Spacer()
            control()
        }
        .frame(height: 56)
    }


    private var status: String {
        if dictation.isChoosingHotkey { return "Press a modifier key or F1–F20. Esc cancels." }
        if !dictation.isEnabled { return "Dictation is off" }
        if !dictation.hasAccessibility || !dictation.hasMicrophone { return "Allow access to start dictating" }
        switch dictation.phase {
        case .loading: return "Loading the speech model…"
        case .unavailable: return "Select another language"
        case .idle: return "Hold \(dictation.hotkey.name) and speak"
        case .listening: return "Listening…"
        case .transcribing: return "Transcribing…"
        }
    }

    private func permission(_ permission: Permission, _ reason: String) -> some View {
        HStack {
            Image(systemName: "lock").foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(permission.title).font(.callout)
                Text(reason).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Allow…") {
                showHelp(permission)
                permission.openSettings()
            }
        }
        .padding(.horizontal, 8)
    }
}
