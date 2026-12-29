import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let dictation = Dictation()
    private lazy var panel = PreviewPanel(dictation: dictation)
    private lazy var waves = WavesPanel(dictation: dictation)
    private lazy var helpPanel = PermissionHelpPanel(dictation: dictation)
    private var window: NSWindow!
    private var statusItem: NSStatusItem!
    private var subscription: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = SettingsView(dictation: dictation) { [weak self] permission in
            guard let self else { return }
            self.helpPanel.show(permission, beside: self.window)
        }
        window = NSWindow(contentViewController: NSHostingController(rootView: settings))
        window.title = "DictaTide"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()

        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Hide DictaTide", action: #selector(NSApplication.hide), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit DictaTide", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        subscription = dictation.$phase.combineLatest(dictation.$isEnabled).sink { [weak self] phase, isEnabled in
            self?.update(phase, isEnabled)
        }
        dictation.start()
        openWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        openWindow()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) { dictation.cancel() }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let toggle = menu.addItem(withTitle: "Dictation", action: #selector(toggleDictation), keyEquivalent: "")
        toggle.state = dictation.isEnabled ? .on : .off
        menu.addItem(withTitle: "Settings…", action: #selector(openWindow), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit DictaTide", action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    private func update(_ phase: Dictation.Phase, _ isEnabled: Bool) {
        let symbol = !isEnabled ? "mic.slash" : phase == .listening ? "mic.fill" : "mic"
        statusItem.button?.image = NSImage(systemSymbolName: symbol, accessibilityDescription: "DictaTide")
        if phase == .listening {
            panel.show()
        } else if phase == .idle {
            panel.orderOut(nil)
        }
        phase == .listening ? waves.show() : waves.orderOut(nil)
    }

    @objc private func toggleDictation() { dictation.isEnabled.toggle() }

    @objc private func openWindow() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
