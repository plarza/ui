#if os(macOS)
import AppKit
import Carbon.HIToolbox
import SwiftUI

/// The settings by keyboard alone. ↑ ↓ go from row to row, whatever is typed searches, ↩ does what a click would, ← → change
/// a value or go into a page and back, ⇥ goes to the next group, ⌘1 to ⌘9 to one of the first nine, ⎋ goes back and at last out.
@MainActor @Observable final class SettingsWalk {
    struct Stop {
        let key: String, group: String?, path: [String]
        let choice: Setting.Choice?, setting: Setting
        init(_ setting: Setting, path: [String], group: String?) {
            key = SettingsWalk.key(path, setting); self.group = group; self.path = path; self.setting = setting
            if case .choice(let c) = setting.kind { choice = c } else { choice = nil }
        }
    }
    /// One row's light. Each has its own, so a step redraws two rows and nothing else.
    @MainActor @Observable final class Light {
        fileprivate(set) var on = false
        /// How often ↩ was pressed on it, for rows that do their own work.
        fileprivate(set) var presses = 0
        @ObservationIgnored weak var view: NSView?
    }

    /// ⌘ is held: the index shows its numbers.
    private(set) var numbers = false
    /// Asks the search field to take the keyboard.
    private(set) var asked = 0
    @ObservationIgnored var searching = false
    @ObservationIgnored private(set) var at: String?
    @ObservationIgnored private var lights: [String: Light] = [:]

    // What the page is now, asked when a key is pressed.
    @ObservationIgnored var stops: () -> [Stop] = { [] }
    @ObservationIgnored var groups: [String] = []
    @ObservationIgnored var here: () -> String? = { nil }
    @ObservationIgnored var query: Binding<String> = .constant("")
    @ObservationIgnored var depth: () -> Int = { 0 }
    @ObservationIgnored var go: (SettingsStep) -> Void = { _ in }
    /// `go`, as the rows have it: the same one for as long as the page stands.
    @ObservationIgnored private(set) lazy var open: (SettingsStep) -> Void = { [weak self] in self?.go($0) }
    @ObservationIgnored var back: () -> Void = {}
    @ObservationIgnored var jump: (String) -> Void = { _ in }
    /// A row of that group was stepped to.
    @ObservationIgnored var passed: (String?) -> Void = { _ in }
    @ObservationIgnored var leave: (() -> Void)?
    /// The rows gone into, to stand on again when he comes back.
    @ObservationIgnored private var trail: [String] = []

    static func key(_ path: [String], _ s: Setting) -> String { (path + [s.id]).joined(separator: "\u{1}") }

    func light(_ key: String) -> Light {
        if let known = lights[key] { return known }
        let new = Light(); lights[key] = new; return new
    }

    func stand(on key: String?) {
        guard key != at else { return }
        if let at { lights[at]?.on = false }
        at = key
        if let key { light(key).on = true }
    }

    func search() { asked &+= 1 }

    /// What was searched for changed: its first row is the one ↩ takes.
    func searched() { stand(on: query.wrappedValue.isEmpty ? nil : stops().first?.key) }

    /// Another page is shown. Back on the one before, he stands where he left it.
    func moved(from old: Int, to new: Int) {
        if new < old { let was = trail.indices.contains(new) ? trail[new] : nil; trail = Array(trail.prefix(new)); stand(on: was) }
    }

    // MARK: Keys

    /// Whether the key was for the settings. `writing`: another field than the search has the keyboard.
    func pressed(_ e: NSEvent, writing: Bool) -> Bool {
        let key = Int(e.keyCode), flags = e.modifierFlags.intersection([.command, .option, .control, .shift]), empty = query.wrappedValue.isEmpty
        if flags == .command {
            switch key {
            case kVK_ANSI_F: search(); return true
            case kVK_ANSI_LeftBracket where depth() > 0: goBack(); return true
            case kVK_UpArrow where !writing: group(-1); return true
            case kVK_DownArrow where !writing: group(1); return true
            case kVK_Delete where !writing && empty:
                guard case .shortcut(let keys, _, _)? = stop?.setting.kind, stop?.setting.enabled == true else { return false }
                keys.wrappedValue = nil; return true
            default:
                guard let n = Self.digits.firstIndex(of: key), groups.indices.contains(n), !Self.taken(e.charactersIgnoringModifiers ?? "") else { return false }
                query.wrappedValue = ""; stand(on: nil); jump(groups[n]); return true
            }
        }
        // A field being written in has its own arrows and letters.
        if writing { return false }
        if flags == .control, key == kVK_ANSI_N || key == kVK_ANSI_P { step(key == kVK_ANSI_N ? 1 : -1); return true }
        if key == kVK_Tab, flags.subtracting(.shift).isEmpty { group(flags.isEmpty ? 1 : -1); return true }
        guard flags.isEmpty else { return write(e, flags) }
        switch key {
        case kVK_DownArrow: step(1)
        case kVK_UpArrow: step(-1)
        case kVK_PageDown: step(8)
        case kVK_PageUp: step(-8)
        case kVK_Home where empty: step(-stops().count)
        case kVK_End where empty: step(stops().count)
        case kVK_Return, kVK_ANSI_KeypadEnter: guard let stop else { return false }; act(stop)
        case kVK_Space where empty || !searching: guard let stop else { return false }; act(stop)
        case kVK_RightArrow where empty || !searching:
            guard let stop else { return false }
            if !change(stop, 1), Self.opens(stop) { act(stop) }
        case kVK_LeftArrow where empty || !searching:
            if let stop, change(stop, -1) { break }
            guard depth() > 0 else { return false }
            goBack()
        case kVK_Delete where empty: guard depth() > 0 else { return false }; goBack()
        case kVK_Escape:
            if !empty { query.wrappedValue = "" } else if depth() > 0 { goBack() } else if let leave { leave() } else { return false }
        default: return write(e, flags)
        }
        return true
    }

    func held(_ flags: NSEvent.ModifierFlags) {
        let now = flags.intersection([.command, .option, .control, .shift]) == .command
        if now != numbers { numbers = now }
    }

    private static let digits = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9]
    /// The app has a menu command on ⌘ and that key already, as a browser has for its tabs.
    static func taken(_ key: String, in menu: NSMenu? = NSApplication.shared.mainMenu) -> Bool {
        menu?.items.contains { $0.keyEquivalent == key && $0.keyEquivalentModifierMask == .command && !key.isEmpty || taken(key, in: $0.submenu) } ?? false
    }

    /// A letter while nothing is being written: it is the start of a search.
    private func write(_ e: NSEvent, _ flags: NSEvent.ModifierFlags) -> Bool {
        guard !searching, flags.subtracting([.shift, .option]).isEmpty, let typed = e.characters, let first = typed.unicodeScalars.first,
              !CharacterSet.controlCharacters.contains(first), !(0xF700...0xF8FF).contains(first.value) else { return false }
        query.wrappedValue += typed; search(); return true
    }

    // MARK: Steps

    private var stop: Stop? { at.flatMap { at in stops().first { $0.key == at } } }

    private func step(_ by: Int) {
        let all = stops()
        guard !all.isEmpty else { return }
        let next: Int
        if let now = all.firstIndex(where: { $0.key == at }) { next = min(max(now + by, 0), all.count - 1) } else {
            // From where he looks, not from the top.
            let seen = depth() == 0 && query.wrappedValue.isEmpty ? here() : nil
            next = by >= all.count ? all.count - 1 : by <= -all.count ? 0 : seen.flatMap { g in all.firstIndex { $0.group == g } } ?? 0
        }
        stand(on: all[next].key); passed(all[next].group)
    }

    /// To the first row of the next group, or of the one before.
    private func group(_ by: Int) {
        let all = stops(), names = all.reduce(into: [String?]()) { if $0.last != $1.group { $0.append($1.group) } }
        guard !names.isEmpty else { return }
        let now = stop?.group ?? here(), at = names.firstIndex(of: now) ?? 0
        let to = names[self.at == nil && by > 0 ? at : (at + by + names.count) % names.count]
        guard let first = all.first(where: { $0.group == to }) else { return }
        if depth() == 0, query.wrappedValue.isEmpty, let to { jump(to) }
        stand(on: first.key); passed(to)
    }

    private func goBack() { back() }

    // MARK: Doing

    private static func opens(_ s: Stop) -> Bool {
        switch s.setting.kind { case .page, .ownPage, .link: true; default: s.choice?.look == .page }
    }

    private func act(_ s: Stop) {
        guard s.setting.enabled else { return NSSound.beep() }
        switch s.setting.kind {
        case .toggle(let on): on.wrappedValue.toggle()
        case .link(let url): NSWorkspace.shared.open(url)
        case .page, .ownPage: enter(s)
        case .choice(let c):
            switch c.look {
            case .page: enter(s)
            case .menu: menu(c, at: light(s.key).view)
            default: choose(c, ((c.chosen() ?? -1) + 1) % max(c.options.count, 1))
            }
        case .slider, .status, .progress, .own, .icon, .colour: break
        // The row asks, works or takes the keyboard itself.
        case .asked, .number, .text, .shortcut, .list, .picture, .action, .copy: light(s.key).presses &+= 1
        }
    }

    private func enter(_ s: Stop) {
        let deep = depth()
        trail = Array(trail.prefix(deep)); while trail.count < deep { trail.append("") }
        trail.append(s.key)
        query.wrappedValue = ""
        go(SettingsStep(path: s.path + [s.setting.id]))
        stand(on: stops().first?.key)
    }

    /// The next value, or the one before; false where there is none.
    private func change(_ s: Stop, _ by: Int) -> Bool {
        guard s.setting.enabled else { return false }
        switch s.setting.kind {
        case .toggle(let on): if on.wrappedValue != (by > 0) { on.wrappedValue = by > 0 }; return true
        case .choice(let c) where c.look != .page:
            choose(c, min(max((c.chosen() ?? (by > 0 ? -1 : c.options.count)) + by, 0), c.options.count - 1)); return true
        case .slider(let v):
            let step = v.step ?? (v.range.upperBound - v.range.lowerBound) / 32
            v.value.wrappedValue = min(max(v.value.wrappedValue + step * Double(by), v.range.lowerBound), v.range.upperBound); return true
        case .colour(let hex, let choices, _, let standard, _):
            let all = ColourRow.all(choices, standard: standard)
            guard !all.isEmpty else { return false }
            let next = all.firstIndex(of: hex.wrappedValue).map { min(max($0 + by, 0), all.count - 1) } ?? 0
            move(.lively) { hex.wrappedValue = all[next] }; return true
        default: return false
        }
    }

    private func choose(_ c: Setting.Choice, _ n: Int) {
        guard c.options.indices.contains(n), n != c.chosen() else { return }
        move(.quick) { c.choose(n) }
    }

    /// The Mac's own menu over the row, the chosen value under the pointer's place, so ↑ ↓ and ↩ go on from there.
    private func menu(_ c: Setting.Choice, at view: NSView?) {
        guard let view, view.window != nil else { return }
        let menu = NSMenu(), chosen = c.chosen(), chooser = Chooser { [weak self] n in self?.choose(c, n) }
        for o in c.options {
            let item = NSMenuItem(title: o.title, action: #selector(Chooser.pick), keyEquivalent: "")
            item.target = chooser; item.tag = o.id
            item.state = o.id == chosen ? .on : .off
            if let s = o.symbol { item.image = NSImage(systemSymbolName: s, accessibilityDescription: nil) }
            menu.addItem(item)
        }
        let room = view.bounds
        // It holds until one is picked: the menu itself doesn't keep its target.
        withExtendedLifetime(chooser) { _ = menu.popUp(positioning: chosen.map { menu.items[$0] }, at: NSPoint(x: room.maxX - Measure.inset - menu.size.width, y: room.midY + (view.isFlipped ? -11 : 11)), in: view) }
    }

    private final class Chooser: NSObject {
        let run: (Int) -> Void
        init(run: @escaping (Int) -> Void) { self.run = run }
        @objc func pick(_ item: NSMenuItem) { run(item.tag) }
    }
}

extension EnvironmentValues {
    @Entry var walk: SettingsWalk?
    /// How often ↩ was pressed on the row this stands in.
    @Entry var presses = 0
}

/// Lights the row he stands on, and keeps it in view.
struct Walked: ViewModifier {
    let key: String
    @Environment(\.walk) private var walk
    func body(content: Content) -> some View { if let walk { content.modifier(Lit(light: walk.light(key))) } else { content } }

    private struct Lit: ViewModifier {
        let light: SettingsWalk.Light
        func body(content: Content) -> some View {
            content.environment(\.presses, light.presses)
                .background { if light.on { Place(light: light); RoundedRectangle(cornerRadius: Measure.card - 4, style: .continuous).fill(Color.pressed).strokeBorder(Appearance.shared.tint, lineWidth: 2).padding(4) } }
                .accessibilityAddTraits(light.on ? .isSelected : [])
        }
    }

    private struct Place: NSViewRepresentable {
        let light: SettingsWalk.Light
        final class Spot: NSView {
            weak var light: SettingsWalk.Light?
            private var shown = false
            override func layout() {
                super.layout()
                guard !shown, window != nil, bounds.height > 0 else { return }
                shown = true
                // Left again meanwhile, or the page is on its way to this row's group: it would be stopped halfway.
                guard light?.on == true, (enclosingScrollView as? GlideView)?.travelling != true else { return }
                // With a row's room above and below, so what comes next is seen.
                scrollToVisible(bounds.insetBy(dx: 0, dy: -Measure.row))
            }
            override func hitTest(_ point: NSPoint) -> NSView? { nil }
        }
        func makeNSView(context: Context) -> Spot { let v = Spot(); v.light = light; light.view = v; return v }
        func updateNSView(_ v: Spot, context: Context) { light.view = v }
    }
}

/// Hears the keys of the window the settings are in, while they're to be seen.
struct WalkKeys: NSViewRepresentable {
    let walk: SettingsWalk
    final class Ear: NSView {
        weak var walk: SettingsWalk?
        private var monitor: Any?
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor); self.monitor = nil }
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { [weak self] e in self?.hear(e) == true ? nil : e }
        }
        isolated deinit { if let monitor { NSEvent.removeMonitor(monitor) } }

        private func hear(_ e: NSEvent) -> Bool {
            guard let walk, let window, e.window === window, window.attachedSheet == nil, !isHiddenOrHasHiddenAncestor, !KeyRecorder.listening else { return false }
            if e.type == .flagsChanged { walk.held(e.modifierFlags); return false }
            let field = window.firstResponder as? NSTextView
            // Letters still being put together, an accent or a word in Chinese, are the field's.
            if field?.hasMarkedText() == true { return false }
            let writing = field != nil && !walk.searching
            if writing, e.keyCode == UInt16(kVK_Escape) { window.makeFirstResponder(nil); return true }
            return walk.pressed(e, writing: writing)
        }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
    func makeNSView(context: Context) -> Ear { let v = Ear(); v.walk = walk; return v }
    func updateNSView(_ v: Ear, context: Context) { v.walk = walk }
}
#endif
