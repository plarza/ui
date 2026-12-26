#if os(macOS)
import AppKit
@testable import AzaSystem
import Carbon.HIToolbox
import SwiftUI
import Testing

/// The settings by keyboard, each key handed over: nothing listens to the real one.
@MainActor struct WalkTests {
    final class Desk {
        let walk = SettingsWalk()
        var on = false, size = 1, query = "", steps: [SettingsStep] = [], jumped: [String] = [], left = 0
        var page: [SettingsWalk.Stop] {
            if steps.isEmpty {
                return [.init(.toggle("Wifi", Binding { self.on } set: { self.on = $0 }), path: [], group: "Network"),
                        .init(.choice("Size", Binding { self.size } set: { self.size = $0 }, [0, 1, 2], style: .menu) { "\($0)" }, path: [], group: "Look"),
                        .init(.page("More") { SettingGroup("Inside") { Setting.toggle("Deep", .constant(true)) } }, path: [], group: "Look")]
            }
            return [.init(.toggle("Deep", .constant(true)), path: ["More"], group: "Inside")]
        }
        init() {
            walk.stops = { self.page }; walk.groups = ["Network", "Look"]; walk.query = Binding { self.query } set: { self.query = $0 }
            walk.depth = { self.steps.count }; walk.go = { self.steps.append($0); self.walk.moved(from: self.steps.count - 1, to: self.steps.count) }
            walk.back = { self.steps.removeLast(); self.walk.moved(from: self.steps.count + 1, to: self.steps.count) }
            walk.jump = { self.jumped.append($0) }; walk.leave = { self.left += 1 }; walk.searching = true
        }
        @discardableResult func press(_ key: Int, _ flags: NSEvent.ModifierFlags = [], _ text: String = "", writing: Bool = false) -> Bool {
            walk.pressed(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil, characters: text, charactersIgnoringModifiers: text, isARepeat: false, keyCode: UInt16(key))!, writing: writing)
        }
    }

    @Test func stepsAndTurns() {
        let d = Desk()
        d.press(kVK_DownArrow); d.press(kVK_Return); #expect(d.on)
        d.press(kVK_LeftArrow); #expect(!d.on)
        d.press(kVK_UpArrow); #expect(d.walk.at == "Wifi")
        d.press(kVK_DownArrow); d.press(kVK_RightArrow); d.press(kVK_RightArrow); #expect(d.size == 2)
    }
    @Test func goesInAndComesBack() {
        let d = Desk()
        d.press(kVK_End); d.press(kVK_RightArrow); #expect(d.steps.count == 1 && d.walk.at == "More\u{1}Deep")
        d.press(kVK_Escape); #expect(d.steps.isEmpty && d.walk.at == "More")
        d.press(kVK_Escape); #expect(d.left == 1)
    }
    @Test func groups() {
        let d = Desk()
        d.press(kVK_Tab); d.press(kVK_Tab); #expect(d.walk.at == "Size" && d.jumped.last == "Look")
        d.press(kVK_ANSI_1, .command, "1"); #expect(d.jumped.last == "Network")
        #expect(!d.press(kVK_ANSI_5, .command, "5"))
    }
    @Test func leavesWritingAlone() {
        let d = Desk()
        d.query = "wi"
        for key in [kVK_Space, kVK_LeftArrow, kVK_RightArrow, kVK_Delete, kVK_Home] { #expect(!d.press(key)) }
        for key in [kVK_DownArrow, kVK_Return, kVK_Tab, kVK_Delete] { #expect(!d.press(key, writing: true)) }
        d.press(kVK_Escape); #expect(d.query.isEmpty && d.left == 0)
    }
    @Test func aLetterSearches() { let d = Desk(); d.walk.searching = false; #expect(d.press(kVK_ANSI_K, [], "k")); #expect(d.query == "k" && d.walk.asked == 1) }
    @Test func leavesTheAppItsKeys() {
        let menu = NSMenu(), tabs = NSMenuItem(), inner = NSMenu(); inner.addItem(NSMenuItem(title: "First tab", action: nil, keyEquivalent: "1")); tabs.submenu = inner; menu.addItem(tabs)
        #expect(SettingsWalk.taken("1", in: menu)); #expect(!SettingsWalk.taken("2", in: menu))
    }
}
#endif
