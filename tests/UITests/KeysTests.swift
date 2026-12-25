#if os(macOS)
import AppKit
@testable import AzaSystem
import Testing

/// Never `start`: that would listen to the real keyboard.
@MainActor struct KeysTests {
    private func type(_ key: UInt16, _ flags: NSEvent.ModifierFlags, held: Bool = false) -> (heard: [KeyShortcut?], still: Bool) {
        var heard: [KeyShortcut?] = []
        let r = KeyRecorder(); r.arm(held: held, heard: { heard.append($0) }, ended: {}); r.typed(key, flags)
        let still = r.on; r.stop(); return (heard, still)
    }
    @Test func takesACombination() { let t = type(49, [.command, .numericPad]); #expect(t.heard == [KeyShortcut(key: 49, .command)] && !t.still); #expect(t.heard.first??.text == "⌘Space") }
    @Test func refusesTyping() { for flags in [[], .shift, .capsLock] as [NSEvent.ModifierFlags] { let t = type(0, flags); #expect(t.heard.isEmpty && t.still) } }
    @Test func functionKeysAlone() { #expect(type(96, .function).heard.first??.text == "F5"); #expect(type(96, .function, held: true).heard.isEmpty) }
    @Test func leavesAndClears() { let out = type(53, []); #expect(out.heard.isEmpty && !out.still); let gone = type(51, []); #expect(gone.heard == [nil] && !gone.still) }
    @Test func sameWhateverItsCalled() { #expect(KeyShortcut(key: 0, .command).same(as: KeyShortcut(key: 0, modifiers: NSEvent.ModifierFlags.command.rawValue, name: "Ä"))) }
}
#endif
