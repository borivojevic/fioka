import AppKit
import FiokaCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var model: DrawerModel!
    private var drawer: DrawerController!
    private var settings: SettingsWindow!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = .fioka
        let arguments = CommandLine.arguments
        if let flag = arguments.firstIndex(of: "--snapshots"), arguments.indices.contains(flag + 1) {
            Snapshots.write(to: URL(filePath: arguments[flag + 1], directoryHint: .isDirectory))
            NSApp.terminate(nil)
            return
        }

        model = DrawerModel()
        settings = SettingsWindow(model: model)
        drawer = DrawerController(model: model)
        model.showSettings = { [weak self] in self?.showSettings(nil) }
        model.connect()
        if arguments.contains("--open") || model.isFirstRun { drawer.open(byEdge: false) }
    }

    /// Opening Fioka again from Finder or Spotlight opens the drawer.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        drawer?.open(byEdge: false)
        return false
    }

    @objc func showSettings(_ sender: Any?) {
        drawer.close()
        settings.show()
    }
}

extension NSMenu {
    /// Never visible for an app without a Dock icon, but without it ⌘V, ⌘C and ⌘A do nothing in text fields.
    @MainActor static var fioka: NSMenu {
        func menu(_ title: String, _ items: [NSMenuItem]) -> NSMenuItem {
            let holder = NSMenuItem()
            holder.submenu = NSMenu(title: title)
            items.forEach { holder.submenu!.addItem($0) }
            return holder
        }
        let main = NSMenu()
        main.addItem(menu("Fioka", [
            NSMenuItem(title: "Settings…", action: #selector(AppDelegate.showSettings(_:)), keyEquivalent: ","),
            NSMenuItem(title: "Quit Fioka", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"),
        ]))
        main.addItem(menu("Edit", [
            NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"),
            NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"),
            NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"),
            NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"),
            NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"),
        ]))
        main.addItem(menu("Window", [
            NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"),
        ]))
        return main
    }
}
