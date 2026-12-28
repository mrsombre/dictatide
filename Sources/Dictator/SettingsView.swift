import AppKit
import DictatorCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var dictation: Dictation

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dictator").font(.title2.bold())
                    Text(status).font(.callout).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Dictation", isOn: $dictation.isEnabled)
                    .toggleStyle(.switch).labelsHidden().controlSize(.large)
            }

            Divider()

            LabeledContent("Hold to talk") {
                Button(dictation.isChoosingHotkey ? "Press a key…" : dictation.hotkey.name) {
                    dictation.isChoosingHotkey ? dictation.stopChoosingHotkey() : dictation.chooseHotkey()
                }
                .help("A modifier key or F1–F20. Esc cancels.")
            }
            Picker("Language", selection: Binding(get: { dictation.language }, set: dictation.loadLanguage)) {
                ForEach(Language.allCases) { Text($0.title).tag($0) }
            }
            .disabled(![.idle, .unavailable].contains(dictation.phase) || dictation.isChoosingHotkey)

            if !dictation.hasAccessibility {
                permission(Self.accessibilityName, "To see the hotkey and paste the text", pane: "Privacy_Accessibility")
            }
            if !dictation.hasMicrophone {
                permission("Microphone", "To hear you", pane: "Privacy_Microphone")
            }
            if let message = dictation.message {
                Label(message, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(.orange)
            }
        }
        .padding(20)
        .frame(width: 360)
        .fixedSize()
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in
            dictation.stopChoosingHotkey()
        }
    }

    /// The name of the Accessibility permission in System Settings.
    private static var accessibilityName: String {
        if #available(macOS 27.3, *) { return "System & App Protection Override" }
        return "Accessibility"
    }

    private var status: String {
        if !dictation.isEnabled { return "Off" }
        if !dictation.hasAccessibility || !dictation.hasMicrophone { return "Needs permission" }
        switch dictation.phase {
        case .loading: return "Loading the speech model…"
        case .unavailable: return "Select another language"
        case .idle: return "Hold \(dictation.hotkey.name) and speak"
        case .listening: return "Listening…"
        case .transcribing: return "Transcribing…"
        }
    }

    private func permission(_ name: String, _ reason: String, pane: String) -> some View {
        HStack {
            Image(systemName: "lock")
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.callout)
                Text(reason).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Allow…") {
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
            }
        }
    }
}
