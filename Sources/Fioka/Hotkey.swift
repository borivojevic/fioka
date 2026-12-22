import Carbon.HIToolbox

/// ⌃⌥F, from any app. The old Carbon call is still the only one that needs no Accessibility permission.
@MainActor
final class Hotkey {
    static let label = "⌃⌥F"

    var pressed: () -> Void = {}
    private var key: EventHotKeyRef?
    private var handler: EventHandlerRef?

    init() {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let me = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let hotkey = Unmanaged<Hotkey>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { hotkey.pressed() }
            return noErr
        }, 1, &event, me, &handler)
        RegisterEventHotKey(UInt32(kVK_ANSI_F), UInt32(controlKey | optionKey),
                            EventHotKeyID(signature: OSType(0x46494F4B), id: 1), // "FIOK"
                            GetApplicationEventTarget(), 0, &key)
    }
}
