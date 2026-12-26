import SwiftUI

/// One setting, as data. AzaUI decides how it's drawn, on the iPhone, the iPad and the Mac alike.
///
///     .toggle("Autoplay similar songs", $autoplay)
///     .choice("Undo a send", $seconds, [5, 10, 20, 30]) { "\($0) seconds" }
///     .page("Notifications", symbol: "bell") { SettingGroup("By default") { … } }
public struct Setting: Identifiable {
    public let id: String
    public let title: String
    var kind: Kind
    var symbol: String?, picture: Image?, detail: String?, words: [String] = [], problem: String?
    var enabled = true, asks: Question?, needsHim = false

    enum Kind {
        case toggle(Binding<Bool>)
        /// Kept somewhere that can refuse: it moves at once, and slides back if it was.
        case asked(Bool, (Bool) async throws -> Void)
        case choice(Choice)
        case slider(Slide)
        case number(Number)
        case text(Words)
        case shortcut(Binding<KeyShortcut?>, standard: KeyShortcut?, held: Bool)
        case colour(Binding<String>, choices: [String], custom: Bool, standard: String?, named: Bool)
        case icon([AppIcon])
        case list(Strings)
        case picture(Picked)
        /// What stands at a row's end is asked for as that row is drawn: when it changes, only that row is drawn again.
        case page(value: () -> String?, top: AnyView?, () -> [SettingGroup])
        case link(URL)
        case action(red: Bool, value: () -> String?, () async throws -> Void)
        case status(String, Tone)
        case copy(String)
        case progress(Double?, note: String?)
        /// Something only this app has: a chart, a record, a preview. Full width, on the card or on the page.
        case own(card: Bool, AnyView)
        /// Its own page, inside the frame.
        case ownPage(value: () -> String?, () -> AnyView)
    }

    public enum Tone: Sendable { case plain, good, warn, bad, working, done, todo }

    struct Choice {
        struct Option: Identifiable { let id: Int; let title: String, detail: String?, symbol: String?, picture: Image?, preview: (@MainActor () -> Void)? }
        let options: [Option], chosen: () -> Int?, choose: (Int) -> Void
        var style: ChoiceStyle, none = "Choose"
        /// How it's drawn: what the app asked for, or what suits the options.
        var look: ChoiceStyle {
            guard style == .automatic else { return style }
            let letters = options.reduce(0) { $0 + $1.title.count }
            if options.contains(where: { $0.preview != nil || $0.detail != nil || $0.picture != nil }) || options.count > 8 { return .page }
            return options.count <= 3 && letters <= 28 ? .inline : .menu
        }
    }
    /// How a choice is offered. `automatic` is right unless the options need seeing before they're chosen.
    public enum ChoiceStyle: Sendable { case automatic, inline, menu, page }

    struct Slide { let value: Binding<Double>, range: ClosedRange<Double>, step: Double?, says: (Double) -> String }
    struct Number { let value: Binding<Double?>, unit: String, range: ClosedRange<Double>, decimals: Int }
    struct Words { let value: Binding<String>, prompt: String, kind: Entry; let submit: ((String) async throws -> Void)? }
    public enum Entry: Sendable { case plain, address, email, secret, code, lines }
    struct Strings { let items: Binding<[String]>, prompt: String?, kind: Entry, clean: (String) throws -> String?, about: ((String) -> Entrant)?, asks: ((String) -> Question)?, removes: String?, pick: (() async -> [String])? }
    /// What there is to know about one entry of a list.
    public struct Entrant {
        let name: String?, detail: String?, picture: Image?, problem: String?
        public init(name: String? = nil, detail: String? = nil, picture: Image? = nil, problem: String? = nil) { self.name = name; self.detail = detail; self.picture = picture; self.problem = problem }
    }
    struct Picked { let now: Image?, standard: Bool, pick: (Data) async throws -> Void, reset: () -> Void }

    /// Asked before something that can't be undone.
    public struct Question {
        let title: String, message: String?, yes: String, red: Bool, first: String?, instead: () -> Void
        /// Nothing to choose: it only says so.
        var told = false
        /// - Parameters:
        ///   - red: false for one that loses nothing.
        ///   - first, instead: a better answer than losing something, offered first and loudest.
        public init(_ title: String, _ message: String? = nil, yes: String, red: Bool = true, first: String? = nil, instead: @escaping () -> Void = {}) { self.title = title; self.message = message; self.yes = yes; self.red = red; self.first = first; self.instead = instead }
    }

    private init(_ title: String, _ kind: Kind, symbol: String? = nil, id: String? = nil) { self.id = id ?? title; self.title = title; self.kind = kind; self.symbol = symbol }
}

public extension Setting {
    static func toggle(_ title: String, symbol: String? = nil, _ on: Binding<Bool>) -> Setting { .init(title, .toggle(on), symbol: symbol) }

    /// For what a server keeps. It moves at once; refused, it slides back and the row says why.
    static func toggle(_ title: String, symbol: String? = nil, isOn: Bool, set: @escaping (Bool) async throws -> Void) -> Setting { .init(title, .asked(isOn, set), symbol: symbol) }

    /// `none`: the word for a value that is none of the options.
    static func choice<V: Hashable>(_ title: String, symbol: String? = nil, _ value: Binding<V>, _ options: [V], style: ChoiceStyle = .automatic, none: String = "Choose", name: (V) -> String) -> Setting {
        choice(title, symbol: symbol, value, options.map { Option($0, name($0)) }, style: style, none: none)
    }
    static func choice<V: Hashable>(_ title: String, symbol: String? = nil, _ value: Binding<V>, _ options: [Option<V>], style: ChoiceStyle = .automatic, none: String = "Choose") -> Setting {
        .init(title, .choice(Choice(
            options: options.enumerated().map { .init(id: $0, title: $1.title, detail: $1.detail, symbol: $1.symbol, picture: $1.picture, preview: $1.preview) },
            chosen: { options.firstIndex { $0.value == value.wrappedValue } }, choose: { value.wrappedValue = options[$0].value }, style: style, none: none)), symbol: symbol)
    }
    struct Option<V: Hashable> {
        let value: V, title: String, detail: String?, symbol: String?, picture: Image?, preview: (@MainActor () -> Void)?
        /// `preview` plays or shows the option without choosing it.
        public init(_ value: V, _ title: String, detail: String? = nil, symbol: String? = nil, picture: Image? = nil, preview: (@MainActor () -> Void)? = nil) {
            self.value = value; self.title = title; self.detail = detail; self.symbol = symbol; self.picture = picture; self.preview = preview
        }
    }

    static func slider(_ title: String, symbol: String? = nil, _ value: Binding<Double>, in range: ClosedRange<Double>, step: Double? = nil, says: @escaping (Double) -> String) -> Setting {
        .init(title, .slider(Slide(value: value, range: range, step: step, says: says)), symbol: symbol)
    }
    static func number(_ title: String, symbol: String? = nil, _ value: Binding<Double?>, unit: String = "", in range: ClosedRange<Double>, decimals: Int = 0) -> Setting {
        .init(title, .number(Number(value: value, unit: unit, range: range, decimals: decimals)), symbol: symbol)
    }
    /// `submit` throws what's wrong with it: that is shown under the field, and nothing is lost.
    static func text(_ title: String, _ value: Binding<String>, prompt: String = "", _ kind: Entry = .plain, submit: ((String) async throws -> Void)? = nil) -> Setting {
        .init(title, .text(Words(value: value, prompt: prompt, kind: kind, submit: submit)))
    }
    /// The Mac's only. The iPhone leaves it out.
    /// A key combination. Keys that something else uses can be pressed too, macOS's own as well when the app may read the
    /// keyboard (Accessibility). A bare letter isn't taken.
    /// - Parameters:
    ///   - standard: the app's own, which one press brings back.
    ///   - held: a modifier has to be in it, for one that acts as long as that's held; else F1 to F20 do on their own.
    static func shortcut(_ title: String, symbol: String? = nil, _ keys: Binding<KeyShortcut?>, standard: KeyShortcut? = nil, held: Bool = false) -> Setting { .init(title, .shortcut(keys, standard: standard, held: held), symbol: symbol) }
    /// Six hex digits. `standard` is what the app has without a choice. `named: false` leaves the title to VoiceOver and search.
    static func colour(_ title: String, _ hex: Binding<String>, _ choices: [String] = Appearance.presets, custom: Bool = true, standard: String? = nil, named: Bool = true) -> Setting {
        .init(title, .colour(hex, choices: choices, custom: custom, standard: standard, named: named))
    }
    /// The Home Screen icon. The iPhone's only.
    static func icon(_ choices: [AppIcon]) -> Setting { .init("App icon", .icon(choices)) }
    /// Short texts he adds and removes: domains, keywords, people. Without a `prompt` he can only take away.
    /// - Parameters:
    ///   - clean: the text as it's kept; nil refuses it, and what it throws says why.
    ///   - about: an entry's name, detail, picture, and what's wrong with it.
    ///   - pick: opens a panel for what is chosen rather than typed, such as folders; `prompt` is its row.
    ///   - removes: a word for taking away that says more than a minus: "Unignore".
    static func list(_ title: String, _ items: Binding<[String]>, prompt: String? = nil, kind: Entry = .plain, clean: @escaping (String) throws -> String? = { $0 }, about: ((String) -> Entrant)? = nil, asks: ((String) -> Question)? = nil, removes: String? = nil, pick: (() async -> [String])? = nil) -> Setting {
        .init(title, .list(Strings(items: items, prompt: prompt, kind: kind, clean: clean, about: about, asks: asks, removes: removes, pick: pick)))
    }
    /// A picture he picks, from Photos on an iPhone, a file or a drop on a Mac. `standard`: it's the app's own.
    static func picture(_ title: String, symbol: String? = nil, _ now: Image?, standard: Bool, pick: @escaping (Data) async throws -> Void, reset: @escaping () -> Void) -> Setting {
        .init(title, .picture(Picked(now: now, standard: standard, pick: pick, reset: reset)), symbol: symbol)
    }
    static func page(_ title: String, symbol: String? = nil, value: @autoclosure @escaping () -> String? = nil, @SettingsBuilder _ groups: @escaping () -> [SettingGroup]) -> Setting { .init(title, .page(value: value, top: nil, groups), symbol: symbol) }
    /// `top` stays where it is while the settings scroll under it: a preview of what they change.
    static func page(_ title: String, symbol: String? = nil, value: @autoclosure @escaping () -> String? = nil, top: some View, @SettingsBuilder _ groups: @escaping () -> [SettingGroup]) -> Setting { .init(title, .page(value: value, top: AnyView(top), groups), symbol: symbol) }
    static func page(_ title: String, symbol: String? = nil, value: @autoclosure @escaping () -> String? = nil, view: @escaping () -> some View) -> Setting { .init(title, .ownPage(value: value) { AnyView(view()) }, symbol: symbol) }
    static func link(_ title: String, symbol: String? = "globe", _ url: URL) -> Setting { .init(title, .link(url), symbol: symbol) }
    /// Done when it's tapped. While it runs the row says so in its place; what it throws is shown under it.
    static func action(_ title: String, symbol: String? = nil, value: @autoclosure @escaping () -> String? = nil, red: Bool = false, asks: Question? = nil, _ run: @escaping () async throws -> Void) -> Setting {
        var s = Setting(title, .action(red: red, value: value, run), symbol: symbol); s.asks = asks; return s
    }
    static func status(_ title: String, symbol: String? = nil, _ value: String = "", _ tone: Tone = .plain) -> Setting { .init(title, .status(value, tone), symbol: symbol) }
    /// Copies `text` when it's tapped. `says`: how it's shown, if not as it is.
    static func copy(_ title: String, symbol: String? = nil, _ text: String, says: String? = nil) -> Setting { Setting(title, .copy(text), symbol: symbol).detail(says ?? text) }
    /// 0 to 1; nil when nobody knows how far it is.
    static func progress(_ title: String, _ done: Double?, note: String? = nil) -> Setting { .init(title, .progress(done, note: note)) }
    /// What no other app has. `card: false` lies straight on the page.
    static func own(_ title: String, card: Bool = true, @ViewBuilder _ view: () -> some View) -> Setting { .init(title, .own(card: card, AnyView(view()))) }

    /// A second line under the name.
    func detail(_ text: String?) -> Setting { with { $0.detail = text } }
    func symbol(_ name: String?) -> Setting { with { $0.symbol = name } }
    /// A picture where the symbol stands: a service's or an app's icon.
    func picture(_ image: Image?) -> Setting { with { $0.picture = image } }
    /// Other words that find it.
    func words(_ words: String...) -> Setting { with { $0.words = words } }
    func words(_ words: [String]) -> Setting { with { $0.words = words } }
    /// Its value needs him: "Not verified". It stands in the colour of a warning, with its sign.
    func warns(_ on: Bool = true) -> Setting { with { $0.needsHim = on } }
    func enabled(_ on: Bool) -> Setting { with { $0.enabled = on } }
    /// What's wrong, under the row, in red.
    func problem(_ text: String?) -> Setting { with { $0.problem = text } }
    /// For two settings of one name on a page, and for tests.
    func id(_ id: String) -> Setting { var s = Setting(title, kind, symbol: symbol, id: id); (s.picture, s.detail, s.words, s.problem, s.enabled, s.asks, s.needsHim) = (picture, detail, words, problem, enabled, asks, needsHim); return s }
    private func with(_ change: (inout Setting) -> Void) -> Setting { var s = self; change(&s); return s }
}

public struct AppIcon: Identifiable {
    /// The alternate icon's name; nil is the app's own.
    public let id: String?
    let title: String, picture: Image
    public init(_ id: String?, _ title: String, _ picture: Image) { self.id = id; self.title = title; self.picture = picture }
}

/// A heading, a card of settings and a line under it.
public struct SettingGroup: Identifiable {
    public let id: String
    let title: String?, symbol: String, said: () -> String?, warns: Bool, note: String?, settings: [Setting]
    var value: String? { said() }
    /// `symbol` stands beside the title in the Mac's and iPad's index. On an iPhone whose first page would be long the
    /// group is a row with that symbol and `value`, and its settings are behind it; `warns` when that value needs him. AzaUI decides that, not the app.
    public init(_ title: String? = nil, symbol: String = "slider.horizontal.3", value: @autoclosure @escaping () -> String? = nil, warns: Bool = false, note: String? = nil, @SettingsBuilder _ settings: () -> [Setting]) {
        self.settings = settings(); self.title = title; self.symbol = symbol; said = value; self.warns = warns; self.note = note; id = title ?? self.settings.first?.id ?? ""
    }
}

@resultBuilder public enum SettingsBuilder {
    public static func buildExpression(_ s: Setting) -> [Setting] { [s] }
    public static func buildExpression(_ s: [Setting]) -> [Setting] { s }
    public static func buildExpression(_ g: SettingGroup) -> [SettingGroup] { [g] }
    public static func buildExpression(_ g: [SettingGroup]) -> [SettingGroup] { g }
    public static func buildBlock<T>(_ parts: [T]...) -> [T] { parts.flatMap { $0 } }
    public static func buildOptional<T>(_ part: [T]?) -> [T] { part ?? [] }
    public static func buildEither<T>(first: [T]) -> [T] { first }
    public static func buildEither<T>(second: [T]) -> [T] { second }
    public static func buildArray<T>(_ parts: [[T]]) -> [T] { parts.flatMap { $0 } }
    public static func buildLimitedAvailability<T>(_ part: [T]) -> [T] { part }
}

/// How the app's data stands with the account.
public struct SyncStatus {
    public enum State: Equatable {
        case done(Date?), syncing, offline, full
        /// What's wrong, in words he can use.
        case problem(String)
    }
    var state: State, waiting: Int, inAccount: Int64?, onDevice: Int64?
    /// - Parameters:
    ///   - waiting: changes and files only this device has.
    ///   - inAccount, onDevice: bytes; nil leaves the row out.
    public init(_ state: State, waiting: Int = 0, inAccount: Int64? = nil, onDevice: Int64? = nil) { self.state = state; self.waiting = waiting; self.inAccount = inAccount; self.onDevice = onDevice }
}

/// A key and its modifiers, for a global shortcut.
public struct KeyShortcut: Hashable, Codable, Sendable {
    public var key: UInt16, modifiers: UInt, name: String
    /// - Parameters:
    ///   - key: the key code.
    ///   - modifiers: `NSEvent.ModifierFlags`, raw.
    ///   - name: the key as it's printed: `K`, `Space`, `↩`.
    public init(key: UInt16, modifiers: UInt, name: String) { self.key = key; self.modifiers = modifiers; self.name = name }
    public var text: String {
        [(1 << 18, "⌃"), (1 << 19, "⌥"), (1 << 17, "⇧"), (1 << 20, "⌘")].filter { modifiers & UInt($0.0) != 0 }.map(\.1).joined() + name
    }
}

/// For an app that finds and changes its settings somewhere else as well, from the same list: Spotlight's launcher.
public extension Setting {
    var name: String { title }
    var line: String? { detail }
    var symbolName: String? { symbol }
    var searchWords: [String] { words }
    var isEnabled: Bool { enabled }

    /// What stands at the row's end, in words.
    var valueText: String? {
        switch kind {
        case .toggle(let on): on.wrappedValue ? "On" : "Off"
        case .asked(let on, _): on ? "On" : "Off"
        case .choice(let c): c.chosen().map { c.options[$0].title } ?? c.none
        case .slider(let s): s.says(s.value.wrappedValue)
        case .number(let n): n.value.wrappedValue.map { "\($0.formatted()) \(n.unit)" }
        case .text(let w): w.kind == .secret ? nil : w.value.wrappedValue
        case .shortcut(let k, _, _): k.wrappedValue?.text ?? "None"
        case .list(let l): l.items.wrappedValue.count.formatted()
        case .page(let v, _, _), .ownPage(let v, _): v()
        case .action(_, let v, _): v()
        case .status(let v, _): v
        case .progress(let p, _): p.map { $0.formatted(.percent.precision(.fractionLength(0))) }
        default: nil
        }
    }

    /// What it is, for whoever draws it differently.
    enum Handle {
        case toggle(Binding<Bool>)
        /// The options' names, which is chosen, and choosing one.
        case choice([String], chosen: Int?, choose: (Int) -> Void)
        case shortcut(Binding<KeyShortcut?>)
        case action(asks: Question?, run: () async throws -> Void)
        /// Only its page shows it: open that with `opens`.
        case page
    }
    var handle: Handle {
        switch kind {
        case .toggle(let on): .toggle(on)
        case .choice(let c): .choice(c.options.map(\.title), chosen: c.chosen(), choose: c.choose)
        case .shortcut(let k, _, _): .shortcut(k)
        case .action(_, _, let run): .action(asks: asks, run: run)
        default: .page
        }
    }
}

public extension SettingGroup {
    var name: String? { title }
    var symbolName: String { symbol }
    var all: [Setting] { settings }
}
