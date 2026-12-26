#if os(macOS)
import AppKit
import Carbon.HIToolbox
import SwiftUI

public extension KeyShortcut {
    /// A key by its code, named as it's printed on this keyboard.
    init(key: UInt16, _ modifiers: NSEvent.ModifierFlags) {
        self.init(key: key, modifiers: modifiers.intersection([.command, .option, .control, .shift]).rawValue, name: Self.name(of: key))
    }

    /// Told when keys are being recorded, and when no longer: an app with global shortcuts lets go of its own meanwhile, or
    /// they'd act instead of being recorded.
    @MainActor static var recording: (Bool) -> Void = { _ in }

    /// The same keys, whatever they're called on the keyboard in use.
    func same(as other: KeyShortcut) -> Bool { key == other.key && modifiers == other.modifiers }

    private static let named: [Int: String] = [
        kVK_Tab: "⇥", kVK_Space: "Space", kVK_Return: "↩", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "⎋", kVK_ANSI_KeypadEnter: "⌤",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
    ].merging(functions.enumerated().map { ($1, "F\($0 + 1)") }) { a, _ in a }
    fileprivate static let functions = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10, kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]

    private static func name(of key: UInt16) -> String {
        if let name = named[Int(key)] { return name }
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(), let at = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return "Key \(key)" }
        let data = Unmanaged<CFData>.fromOpaque(at).takeUnretainedValue() as Data
        var dead: UInt32 = 0, count = 0, letters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { bytes -> OSStatus in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return -1 }
            return UCKeyTranslate(layout, key, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysBit), &dead, letters.count, &count, &letters)
        }
        return status == noErr && count > 0 ? String(utf16CodeUnits: letters, count: count).uppercased() : "Key \(key)"
    }
}

/// Hears the next combination. Where keys enter the system if the app may, so one macOS would act on itself (⌘Tab, ⌃←)
/// can be recorded; else what gets to the window. ⎋ leaves it, ⌫ takes the shortcut away, and so does another window.
final class KeyRecorder {
    private var port: CFMachPort?, source: CFRunLoopSource?, monitor: Any?, watch: NSObjectProtocol?
    private var held = false, heard: (KeyShortcut?) -> Void = { _ in }, ended: () -> Void = {}
    private(set) var on = false { didSet { Self.listening = on } }
    /// One is hearing keys now: nobody else is to act on them.
    private(set) static var listening = false

    func start(held: Bool, heard: @escaping (KeyShortcut?) -> Void, ended: @escaping () -> Void) {
        guard !on else { return }
        arm(held: held, heard: heard, ended: ended)
        KeyShortcut.recording(true)
        if !tap() { monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in self?.typed(e.keyCode, e.modifierFlags); return nil } }
        watch = NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: nil, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.stop() } }
    }

    /// Ready for keys, without listening for any: what a test does, which must never take the real keyboard.
    func arm(held: Bool, heard: @escaping (KeyShortcut?) -> Void, ended: @escaping () -> Void) { on = true; self.held = held; self.heard = heard; self.ended = ended }
    // The tap has no hold on this: it can't be left behind.
    isolated deinit { stop() }

    func stop() {
        guard on else { return }
        on = false
        if let port { CGEvent.tapEnable(tap: port, enable: false); CFMachPortInvalidate(port) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let watch { NotificationCenter.default.removeObserver(watch) }
        port = nil; source = nil; monitor = nil; watch = nil
        KeyShortcut.recording(false)
        ended()
    }

    /// Never asks for the permission: without it there is the window.
    private func tap() -> Bool {
        guard AXIsProcessTrusted() else { return false }
        let hear: CGEventTapCallBack = { _, type, event, me in
            guard let me else { return Unmanaged.passUnretained(event) }
            let key = UInt16(event.getIntegerValueField(.keyboardEventKeycode)), flags = NSEvent.ModifierFlags(rawValue: UInt(event.flags.rawValue)), at = UInt(bitPattern: me)
            // It runs on the main run loop, where it was put.
            MainActor.assumeIsolated {
                guard let me = UnsafeMutableRawPointer(bitPattern: at) else { return }
                let recorder = Unmanaged<KeyRecorder>.fromOpaque(me).takeUnretainedValue()
                if type == .keyDown { recorder.typed(key, flags) } else if let port = recorder.port { CGEvent.tapEnable(tap: port, enable: true) }
            }
            return type == .keyDown ? nil : Unmanaged.passUnretained(event)
        }
        guard let port = CGEvent.tapCreate(tap: .cghidEventTap, place: .headInsertEventTap, options: .defaultTap, eventsOfInterest: 1 << CGEventMask(CGEventType.keyDown.rawValue), callback: hear, userInfo: Unmanaged.passUnretained(self).toOpaque()) else { return false }
        self.port = port; source = CFMachPortCreateRunLoopSource(nil, port, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        return true
    }

    func typed(_ key: UInt16, _ flags: NSEvent.ModifierFlags) {
        guard on else { return }
        let now = KeyShortcut(key: key, flags), with = NSEvent.ModifierFlags(rawValue: now.modifiers)
        if with.isEmpty, Int(key) == kVK_Escape { return stop() }
        if with.isEmpty, Int(key) == kVK_Delete { heard(nil); return stop() }
        // A bare letter would be taken from every app he types in; with ⇧ it's still typing.
        guard !with.isDisjoint(with: [.command, .control, .option]) || !held && KeyShortcut.functions.contains(Int(key)) else { return NSSound.beep() }
        heard(now); stop()
    }
}

struct ShortcutToken: View {
    let title: String
    @Binding var keys: KeyShortcut?
    let standard: KeyShortcut?, held: Bool
    @State private var recorder = KeyRecorder()
    @State private var listening = false
    @Environment(\.presses) private var presses

    var body: some View {
        HStack(spacing: Space.x8) {
            if !listening, let standard, keys?.same(as: standard) != true { small("arrow.uturn.backward", "Back to \(standard.text)") { keys = standard } }
            if !listening, keys != nil { small("xmark", "Remove the shortcut") { keys = nil } }
            Button { listening ? recorder.stop() : listen() } label: { Token(on: listening) { Text(listening ? "Press the keys" : keys?.text ?? "None") } }
                .buttonStyle(.plain).accessibilityLabel(title).accessibilityValue(listening ? "Press the keys" : keys?.text ?? "None")
        }
        .motion(.quick, value: listening).motion(.quick, value: keys).onDisappear { recorder.stop() }.onChange(of: presses) { listen() }
    }

    private func small(_ symbol: String, _ says: String, _ run: @escaping () -> Void) -> some View {
        Button(action: run) { Image(systemName: symbol).foregroundStyle(Color.quiet).frame(minWidth: 24, minHeight: 24).contentShape(.rect) }
            .buttonStyle(.plain).help(says).accessibilityLabel("\(says), \(title)").transition(.appear)
    }
    private func listen() {
        listening = true
        recorder.start(held: held) { keys = $0 } ended: { listening = false }
    }
}
#endif
