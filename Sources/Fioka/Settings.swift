import AppKit
import FiokaCore
import ServiceManagement
import SwiftUI

@MainActor
final class SettingsWindow {
    private let model: DrawerModel
    private var window: NSWindow?

    init(model: DrawerModel) { self.model = model }

    func show() {
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
            window.title = "Fioka Settings"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    @ObservedObject var model: DrawerModel
    @AppStorage("showsHandle") private var showsHandle = true
    @AppStorage("opensAtEdge") private var opensAtEdge = true
    @State private var opensAtLogin = SMAppService.mainApp.status == .enabled
    @State private var token = ""

    var body: some View {
        Form {
            Section {
                if model.isConnected {
                    LabeledContent("Status", value: status)
                    HStack {
                        Button("Refresh now") { model.refresh() }.disabled(model.sync == .working)
                        Button("Disconnect", role: .destructive) { model.disconnect() }
                    }
                } else {
                    SecureField("Test token", text: $token).onSubmit(connect)
                    Button("Connect", action: connect).disabled(token.isEmpty)
                    Text("In [Raindrop's integration settings](https://app.raindrop.io/settings/integrations), create an app under For Developers, open it, and copy its test token.")
                        .font(.callout).foregroundStyle(.secondary)
                }
                if case .failed(let message) = model.sync {
                    Label(message, systemImage: "exclamationmark.triangle").font(.callout)
                }
            } header: {
                Text("Raindrop")
            } footer: {
                Text("Fioka only reads your bookmarks. The token stays in this Mac's keychain.")
            }

            Section("Opening") {
                LabeledContent("Shortcut", value: Hotkey.label)
                Toggle("Open when the pointer rests on the left edge", isOn: $opensAtEdge)
                Toggle("Show the handle when closed", isOn: $showsHandle)
                Toggle("Open Fioka at login", isOn: $opensAtLogin)
                    .onChange(of: opensAtLogin) { _, wanted in
                        try? wanted ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        opensAtLogin = SMAppService.mainApp.status == .enabled
                    }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var status: String {
        if model.sync == .working { return "Reading your bookmarks…" }
        guard let updated = model.library.updated else { return "Connected" }
        return "Updated " + updated.formatted(.relative(presentation: .named))
    }

    private func connect() {
        model.connect(token: token)
        token = ""
    }
}
