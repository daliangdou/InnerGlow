import Carbon.HIToolbox

/// Carbon registers one exact chord with macOS; it never monitors the keyboard.
final class CurtainShortcut {
    private var key: EventHotKeyRef?
    private var handler: EventHandlerRef?
    var pressed: (() -> Void)?
    static let keys = [UInt32(kVK_ANSI_B), UInt32(kVK_ANSI_M), UInt32(kVK_ANSI_D)]
    static let labels = ["⌃⌥⌘B", "⌃⌥⌘M", "⌃⌥⌘D"]
    private var installed = 0

    @discardableResult func update(_ choice: Int) -> Bool {
        if installed == choice { return true }
        remove()
        guard choice > 0, choice <= Self.keys.count else { return choice == 0 }
        var event = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let callback: EventHandlerUPP = { _, e, ref in
            guard let e, let ref else { return OSStatus(eventNotHandledErr) }
            var i = EventHotKeyID()
            let error = GetEventParameter(
                e, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                MemoryLayout<EventHotKeyID>.size, nil, &i)
            guard error == noErr, i.signature == 0x4947_4C57, i.id == 30 else {
                return OSStatus(eventNotHandledErr)
            }
            Unmanaged<CurtainShortcut>.fromOpaque(ref).takeUnretainedValue().pressed?()
            return noErr
        }
        let target = GetApplicationEventTarget()
        guard
            InstallEventHandler(
                target, callback, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &handler) == noErr
        else { return false }
        let identifier = EventHotKeyID(signature: 0x4947_4C57, id: 30)
        guard
            RegisterEventHotKey(
                Self.keys[choice - 1], UInt32(cmdKey | optionKey | controlKey), identifier, target, 0, &key)
                == noErr
        else {
            remove()
            return false
        }
        installed = choice
        return true
    }
    private func remove() {
        if let key { UnregisterEventHotKey(key) }
        if let handler { RemoveEventHandler(handler) }
        key = nil
        handler = nil
        installed = 0
    }
    deinit { remove() }
}
