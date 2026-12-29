import AppKit
import SwiftUI

enum Permission: String {
    case accessibility = "Privacy_Accessibility"
    case microphone = "Privacy_Microphone"

    var title: String {
        switch self {
        case .microphone: return "Microphone"
        case .accessibility:
            if #available(macOS 27.3, *) { return "System & App Protection Override" }
            return "Accessibility"
        }
    }

    func openSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(rawValue)")!)
    }
}

private final class HelpSelection: ObservableObject {
    @Published var permission = Permission.accessibility
}

final class PermissionHelpPanel: NSPanel {
    private let selection = HelpSelection()
    override var canBecomeKey: Bool { true }

    init(dictation: Dictation) {
        super.init(contentRect: .zero, styleMask: [.borderless],
                   backing: .buffered, defer: true)
        title = "DictaTide Help"
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isFloatingPanel = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        let help = PermissionHelp(dictation: dictation, selection: selection) { [weak self] in
            self?.close()
        }
        let controller = NSHostingController(rootView: help)
        contentViewController = controller
        setContentSize(controller.view.fittingSize)
    }

    func show(_ permission: Permission, beside window: NSWindow) {
        selection.permission = permission
        if !isVisible, let screen = window.screen {
            let area = screen.visibleFrame.insetBy(dx: 12, dy: 12)
            let right = area.maxX - frame.width
            let x = window.frame.maxX + 12 <= right ? right : area.minX
            let y = min(area.maxY, max(area.minY + frame.height, window.frame.midY + frame.height / 2))
            setFrameTopLeftPoint(NSPoint(x: x, y: y))
        }
        orderFront(nil)
    }
}

private struct PermissionHelp: View {
    @ObservedObject var dictation: Dictation
    @ObservedObject var selection: HelpSelection
    let close: () -> Void

    private var granted: Bool {
        selection.permission == .microphone ? dictation.hasMicrophone : dictation.hasAccessibility
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Set up dictation", systemImage: "mic.fill")
                    .font(.title2.bold())
                    .foregroundStyle(.primary, .orange)
                Spacer()
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.caption.bold())
                        .frame(width: 24, height: 24)
                        .background(.primary.opacity(0.08), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close help")
                .help("Close help")
                .keyboardShortcut(.cancelAction)
            }
            Picker("Permission", selection: $selection.permission) {
                Text("Hotkey and paste").tag(Permission.accessibility)
                Text("Microphone").tag(Permission.microphone)
            }
            .pickerStyle(.segmented).labelsHidden()
            status
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if selection.permission == .microphone {
                        microphoneSteps
                    } else {
                        accessibilitySteps
                    }
                }
                .padding(.trailing, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .id(selection.permission)
        }
        .padding(18)
        .frame(width: 350, height: 560)
        .background(Color(nsColor: .windowBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.12)))
    }

    @ViewBuilder private var microphoneSteps: some View {
        step(1, "Click **Open** above to go to **Privacy & Security → Microphone**.")
        screenshot("mic-panel", "Microphone in System Settings")
        step(2, "Find **DictaTide** in the list. Turn on the switch on the right.")
        screenshot("mic-switch", "The DictaTide microphone switch in the off position.")
        Text("If DictaTide is missing, reopen DictaTide and click **Allow** when macOS asks for microphone access.")
            .padding(.leading, 30)
        step(3, "If macOS asks you to quit and reopen DictaTide, follow the prompt.")
        if !dictation.hasAccessibility {
            step(4, "Select **Hotkey and paste** above to set up the other permission.")
        } else {
            step(4, "Place the cursor in a text field. Hold **\(dictation.hotkey.name)**, speak, then release the key.")
        }
    }

    @ViewBuilder private var accessibilitySteps: some View {
        step(1, "Click **Open** above to go to **\(Permission.accessibility.title)** in System Settings.")
        if #available(macOS 27.3, *) {
            screenshot("access-panel", "System & App Protection Override in Privacy & Security")
            step(2, "Click **+** below the list. Select **DictaTide** under **Recently Requested**.")
            screenshot("access-add", "The plus button is at the bottom left of the list.")
            Text("If DictaTide is missing, select **Choose App…** and open **DictaTide** in Applications.")
                .padding(.leading, 30)
            step(3, "Check that the dialog names **DictaTide**. Select **Override System Protections** only if you trust this copy.")
            screenshot("access-dialog", "Override System Protections is the button at the bottom left.")
            Text("This gives DictaTide control of your Mac and access to your data. **Choose Apps** limits access and prevents the hotkey from working in every app.")
                .font(.callout).foregroundStyle(.secondary)
            step(4, "Review each permission in the next dialog. If you agree, click **OK** next to each one, one at a time. Scroll down to see the full list.")
            step(5, "After you confirm every item, click **Allow System & App Protection Override**.")
        } else {
            step(2, "If DictaTide is missing, click **+** and open **DictaTide** in Applications.")
            step(3, "Turn on **DictaTide** in the Accessibility list.")
        }
        if !dictation.hasMicrophone {
            Divider()
            Text("Select **Microphone** above to allow DictaTide to record your voice.")
        }
    }

    private var status: some View {
        HStack {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(granted ? Color.green : Color.secondary)
                .accessibilityLabel(granted ? "Allowed" : "Permission needed")
            Text(selection.permission.title).font(.headline)
            Spacer()
            Button("Open", action: selection.permission.openSettings)
                .accessibilityLabel("Open \(selection.permission.title)")
        }
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number)").font(.callout.bold())
                .frame(width: 22, height: 22)
                .background(.orange.opacity(0.18), in: Circle())
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func screenshot(_ name: String, _ description: String) -> some View {
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Help"),
           let image = NSImage(contentsOf: url) {
            Image(nsImage: image)
                .resizable().scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityLabel(description)
        }
    }
}
