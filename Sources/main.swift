import AppKit
import CoreServices
import OSLog
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let service = CopyTextService()
    private let logger = Logger(subsystem: "com.geluso.CopyTextContent", category: "Lifecycle")
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        installStatusMenu()
        NSApp.servicesProvider = service
        logger.notice("Copy Text Content started and installed its Services handler.")
        NSUpdateDynamicServices()
        logger.notice("Requested a macOS Services refresh.")
    }

    func applicationOpenUntitledFile(_ sender: NSApplication) -> Bool {
        // Explicit launches show Settings. Login items start in the menu bar.
        guard let event = NSAppleEventManager.shared().currentAppleEvent,
              event.eventID == kAEOpenApplication else {
            return false
        }
        if event.paramDescriptor(forKeyword: keyAEPropData)?.enumCodeValue == keyAELaunchedAsLogInItem {
            logger.notice("Opened as a login item. Starting in the menu bar.")
            return false
        }
        showSettings()
        return true
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showSettings()
        return false
    }

    private func installStatusMenu() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "Copy Text Content")
        item.button?.toolTip = "Copy Text Content"

        let menu = NSMenu()
        let settings = NSMenuItem(title: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Copy Text Content", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
        item.menu = menu
        statusItem = item
    }

    @objc private func showSettings() {
        if settingsWindow == nil {
            let appName = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "Copy Text Content"
            let icon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            let content = SettingsView(appName: appName, appIcon: icon, playMeow: service.playMeow)
            let window = SettingsWindow(contentViewController: NSHostingController(rootView: content))
            window.title = "\(appName) Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        logger.notice("Opened the settings window.")
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
withExtendedLifetime(delegate) {
    app.run()
}
