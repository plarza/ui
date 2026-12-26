import SwiftUI
import UserNotifications

/// Where in the settings: the names of the pages that lead there.
package struct SettingsStep: Hashable { package let path: [String]; package init(path: [String]) { self.path = path } }

/// Every app's settings. The app says what it has; the order, the look, the movement and the words are the same everywhere:
/// account, the app's groups, Appearance, Notifications, Sync and storage, About, Sign out.
public struct SettingsPage: View {
    private let own: () -> [SettingGroup], sync: SyncStatus?
    private var appearance: () -> [Setting] = { [] }, storage: () -> [Setting] = { [] }, notifications: (() -> [Setting])?, about: () -> [Setting] = { [] }
    private var person: SettingsPerson?, unsent: () async -> Int = { 0 }, leave: (() async throws -> Void)?, send: (() async throws -> Void)?, question: (() -> Setting.Question?)?
    private var accountPage: (() -> [SettingGroup])?
    private var open: Binding<[String]>?

    @State private var steps: [SettingsStep] = []
    @State private var query = ""
    /// Where the page is scrolled to. Kept apart from the page: scrolling changes it, and the settings aren't to be read again for that.
    @State private var place = Place()
    #if os(macOS)
    @State private var walk = SettingsWalk()
    private var out: (() -> Void)?
    #endif
    /// The groups stand beside the page.
    @State private var beside = false
    /// Whether the app may notify.
    @State private var allowed: Bool?
    @Environment(\.scenePhase) private var phase
    @Environment(\.isPresented) private var isPresented
    /// Over another page. On a Mac every window says it's presented: there it's a page of its own.
    private var presented: Bool {
        #if os(macOS)
        false
        #else
        isPresented
        #endif
    }
    @Environment(\.dismiss) private var dismiss
    /// None in an app that has no account at all.
    @Environment(\.accountSlot) private var account
    private var app: String { account?.app ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "" }

    /// - Parameter sync: how the data stands with the account; nil if the app keeps nothing there.
    public init(sync: SyncStatus? = nil, @SettingsBuilder groups: @escaping () -> [SettingGroup]) { self.sync = sync; own = groups; Self.count &+= 1; made = Self.count }
    /// Tells one the app made anew, which may say something else, from the same one drawn again.
    private let made: Int
    private static var count = 0

    /// The app's additions to Appearance: a density, what a list shows.
    public func appearance(@SettingsBuilder _ s: @escaping () -> [Setting]) -> Self { with { $0.appearance = s } }
    /// To Sync and storage: export, import, a folder.
    public func storage(@SettingsBuilder _ s: @escaping () -> [Setting]) -> Self { with { $0.storage = s } }
    /// An app that notifies. Whether it may is asked and shown here by itself.
    public func notifications(@SettingsBuilder _ s: @escaping () -> [Setting]) -> Self { with { $0.notifications = s } }
    public func about(@SettingsBuilder _ s: @escaping () -> [Setting]) -> Self { with { $0.about = s } }
    /// `unsent`: how many changes only this device has. They are named before he signs out.
    /// `send`: sends them now; offered first while any are left.
    public func signsOut(unsent: @escaping () async -> Int = { 0 }, send: (() async throws -> Void)? = nil, _ leave: @escaping () async throws -> Void) -> Self { with { $0.unsent = unsent; $0.send = send; $0.leave = leave } }
    /// With a question of the app's own; nil asks nothing. What `leave` throws stands under the row.
    public func signsOut(asks: @escaping () -> Setting.Question?, _ leave: @escaping () async throws -> Void) -> Self { with { $0.question = asks; $0.leave = leave } }
    /// What the account's card opens, for an app that can change it: a name, a picture, a handle.
    public func account(@SettingsBuilder _ groups: @escaping () -> [SettingGroup]) -> Self { with { $0.accountPage = groups } }
    /// For an app whose account isn't aza's: who it is, in the same card.
    public func person(_ p: SettingsPerson) -> Self { with { $0.person = p } }
    /// Set it to a page's names to open there; it's emptied once it's open.
    public func opens(_ path: Binding<[String]>) -> Self { with { $0.open = path } }
    #if os(macOS)
    /// What ⎋ does on the first page, with nothing searched for: closes the window, say. Without it ⎋ is left to the app.
    public func escapes(_ out: @escaping () -> Void) -> Self { with { $0.out = out } }
    #endif
    private func with(_ change: (inout Self) -> Void) -> Self { var s = self; change(&s); return s }

    @MainActor @Observable final class Place {
        static let page = "settings page"
        /// The group at the top.
        var at: String?
        /// The one gone to, though the page may end before it gets to the top.
        var chosen: String?
        /// Asked to go there. It counts, so the same group can be gone to twice.
        private(set) var wanted: (id: String, turn: Int)?
        #if os(macOS)
        @ObservationIgnored var travel: ((String) -> Void)?
        @ObservationIgnored var pending: String?
        #endif
        /// Where each group begins on the page, from its top.
        @ObservationIgnored var tops: [String: CGFloat] = [:]

        func now(_ groups: [String]) -> String? { chosen ?? (at == "account" ? groups.first : at) ?? groups.first }
        func go(_ id: String) {
            chosen = id
            #if os(macOS)
            if let travel { travel(id) } else { pending = id }
            #else
            wanted = (id, (wanted?.turn ?? 0) + 1)
            #endif
        }
        /// The last group that begins above `y`.
        func group(at y: CGFloat) -> String? { tops.filter { $0.value <= y + Measure.gap }.max { $0.value < $1.value }?.key }
    }

    // MARK: The order

    private var groups: [SettingGroup] {
        var all = own()
        all.append(SettingGroup("Appearance", symbol: "circle.lefthalf.filled") {
            Setting.choice("Theme", symbol: "circle.lefthalf.filled", Binding { Appearance.shared.mode } set: { new in withTransaction(Transaction(animation: nil)) { Appearance.shared.mode = new } }, Appearance.Mode.choices, style: .inline) { $0.title }.words("dark", "light", "night")
            Setting.colour("Colour", Binding { Appearance.shared.accent } set: { Appearance.shared.accent = $0 }, Appearance.presets, standard: Appearance.shared.own, named: false).words("accent", "tint", "color")
            #if os(iOS)
            Setting.toggle("Haptics", symbol: "hand.tap", Binding { Haptic.on } set: { Haptic.on = $0 }).words("vibration", "touch")
            #endif
            appearance()
        })
        if let notifications { all.append(SettingGroup("Notifications", symbol: "bell", value: allowed.map { $0 ? "On" : "Off" }) { Setting.own("Notifications") { NotificationAccess() }; notifications() }) }
        let kept = storage()
        if sync != nil || !kept.isEmpty { all.append(SettingGroup("Sync and storage", symbol: "arrow.triangle.2.circlepath", value: stands, warns: sync.map { s in if case .problem = s.state { true } else { s.state == .full } } ?? false) { if let sync { state(sync) }; kept }) }
        all.append(SettingGroup("About", symbol: "info.circle") { about(); Setting.status("Version", symbol: "info.circle", Bundle.main.version) })
        return all.map { g in SettingGroup(g.title, symbol: g.symbol, value: g.value, warns: g.warns, note: g.note) { g.settings.filter(\.drawn) } }.filter { !$0.settings.isEmpty }
    }

    /// The iPhone's first page is one look, not a scroll: past 16 rows every group but Appearance and About is a row.
    private func short(_ all: [SettingGroup]) -> [SettingGroup] {
        guard all.reduce(0, { $0 + $1.settings.count }) > 16 else { return all }
        var out: [SettingGroup] = []
        for g in all {
            guard let title = g.title, title != "Appearance", title != "About" else { out.append(g); continue }
            let row = Setting.page(title, symbol: g.symbol, value: g.value, { SettingGroup(note: g.note) { g.settings } }).warns(g.warns)
            if let last = out.last, last.title == nil { out[out.count - 1] = SettingGroup { last.settings; row } } else { out.append(SettingGroup { row }) }
        }
        return out
    }

    private var signedIn: Bool { account?.syncs == true }
    /// One short fact for the first page: the size when all is well, else what isn't. Never cut.
    private var stands: String? {
        guard let sync, signedIn else { return nil }
        switch sync.state {
        case .full: return "Full"
        case .problem: return "Not synced"
        case .offline: return "Offline"
        default: return sync.waiting > 0 ? "\(sync.waiting.formatted()) waiting" : sync.state == .syncing ? "Syncing" : sync.inAccount.map { $0.formatted(.byteCount(style: .file)) } ?? "Synced"
        }
    }

    @SettingsBuilder private func state(_ s: SyncStatus) -> [Setting] {
        if !signedIn { Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", "Sign in to sync") } else {
            switch s.state {
            case .done(let when): Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", when.map { Date.now.timeIntervalSince($0) < 60 ? "Up to date" : $0.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated)) } ?? "Up to date")
            case .syncing: Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", "Syncing", .working)
            case .offline: Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", "Offline").detail(s.waiting > 0 ? "Changes are kept and sent when you’re back" : nil)
            case .full: Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", "Your account is full", .bad).detail("Nothing is lost: what’s new stays on this device")
            case .problem(let why): Setting.status("Sync", symbol: "arrow.triangle.2.circlepath", "Not syncing", .warn).problem(why)
            }
            if s.waiting > 0 { Setting.status("Still to send", symbol: "arrow.up.circle", s.waiting.formatted()) }
            if let n = s.inAccount { Setting.status("In your account", symbol: "cloud", n.formatted(.byteCount(style: .file))) }
        }
        if let n = s.onDevice { Setting.status("On this device", symbol: "internaldrive", n.formatted(.byteCount(style: .file))) }
    }

    // MARK: Drawing

    public var body: some View {
        // Read once for everything drawn from them.
        let all = groups
        #if os(macOS)
        let _ = tell(all)
        #endif
        GeometryReader { room in
            let isWide = room.size.width >= Self.wide
            Group {
                #if os(macOS)
                // A window's toolbar isn't always there: in Browser this is a page in a tab. So search, Back and the way
                // between pages are its own.
                HStack(spacing: 0) {
                    if isWide { index(all).frame(width: Self.side(room.size.width)).transition(.from(.leading)) }
                    VStack(spacing: 0) {
                        if !isWide { SearchField("Search settings", text: $query).padding(.horizontal, Measure.edge).padding(.vertical, 12).frame(maxWidth: Measure.page) }
                        ZStack {
                            // It stays under the pages gone into: back is there at once, where he left it.
                            Front(page: self, made: made, query: query, beside: beside).equatable().opacity(steps.isEmpty ? 1 : 0).allowsHitTesting(steps.isEmpty).accessibilityHidden(!steps.isEmpty)
                            if let step = steps.last { Pages.Inner(step: step, find: find, back: back).id(step).transition(.from(.trailing)) }
                        }
                        .clipped()
                    }
                    .frame(maxWidth: .infinity)
                }
                #else
                if isWide { split(all) } else { NavigationStack(path: $steps) { page(short(all)).modifier(TitleBar(title: "Settings")).modifier(Close()).modifier(Pages(find: find)).modifier(Search(query: $query)) } }
                #endif
            }
            .onChange(of: isWide, initial: true) { beside = isWide }
        }
        #if os(macOS)
        .modifier(WayOut())
        .background { WalkKeys(walk: walk).accessibilityHidden(true) }.environment(\.walk, walk)
        .onAppear { walk.search() }
        .onChange(of: steps.count) { walk.moved(from: $0, to: $1) }
        #endif
        // What's found stands on the first page.
        .onChange(of: query) {
            if !query.isEmpty, !steps.isEmpty { steps = [] }
            #if os(macOS)
            walk.searched()
            #endif
        }
        .background((presented ? Color.sheet : .ground).ignoresSafeArea())
        .environment(\.settingsGround, presented ? .sheet : .ground).environment(\.settingsClose, presented ? { dismiss() } : nil)
        #if os(macOS)
        // Always the same one: a new one would have every row drawn again.
        .environment(\.settingsGo, walk.open)
        #else
        .environment(\.settingsGo) { step in move(.move) { steps.append(step) } }
        #endif
        .task(id: phase) { if notifications != nil { let s = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus; allowed = s == .authorized || s == .provisional } }
        .onChange(of: open?.wrappedValue, initial: true) {
            guard var path = open?.wrappedValue, let first = path.first else { return }
            // A group that is a row on a phone is a place to scroll to where every group is on the page.
            let all = groups
            let folded = !beside && short(all).contains { $0.settings.contains { $0.id == first } }
            if !folded, let g = all.first(where: { $0.title == first }) { place.go(g.id); path.removeFirst() }
            steps = path.indices.map { SettingsStep(path: Array(path[...$0])) }; open?.wrappedValue = []
        }
    }
    #if os(macOS)
    private static let top = Space.x16, indicators = ScrollIndicatorVisibility.never
    private static let wide: CGFloat = 640
    #else
    private static let top = Space.x8, indicators = ScrollIndicatorVisibility.automatic
    private static let wide: CGFloat = 640
    #endif

    #if os(macOS)
    /// A narrow window's index gives way to its page.
    private static func side(_ width: CGFloat) -> CGFloat { width < 768 ? 192 : 224 }

    /// What the keys act on, as it is now.
    private func tell(_ all: [SettingGroup]) {
        walk.groups = all.map(\.id); walk.query = $query; walk.leave = out
        walk.depth = { steps.count }; walk.back = back; walk.go = { step in move(.move) { steps.append(step) } }
        walk.here = { place.now(all.map(\.id)) }; walk.passed = { if let g = $0 { place.chosen = g } }
        walk.jump = { id in steps = []; place.go(id) }
        walk.stops = {
            @MainActor func rows(_ groups: [SettingGroup], _ path: [String]) -> [SettingsWalk.Stop] {
                groups.flatMap { g in g.settings.filter { $0.stops }.map { SettingsWalk.Stop($0, path: path, group: g.id) } }
            }
            if let step = steps.last {
                guard case .page(_, _, let inner)? = find(step.path)?.kind else { return [] }
                return rows(inner(), step.path)
            }
            let now = groups
            return query.isEmpty ? rows(now, []) : Found.places(now, query).flatMap { p in p.settings.filter { $0.stops }.map { SettingsWalk.Stop($0, path: p.path, group: p.id) } }
        }
    }
    #endif

    #if os(macOS)
    /// The first page, by itself. It reads the settings, and is drawn again when one of those changes or what's searched for,
    /// not when a page opens over it.
    private struct Front: View, Equatable {
        let page: SettingsPage, made: Int, query: String, beside: Bool
        static func == (a: Self, b: Self) -> Bool { a.made == b.made && a.query == b.query && a.beside == b.beside }
        var body: some View { page.page(page.groups) }
    }
    #endif

    private func page(_ shown: [SettingGroup]) -> some View {
        Scroller(place: place, last: shown.last?.id) {
            VStack(spacing: Measure.gap) {
                if query.isEmpty { everything(shown) } else { Found(groups: shown, query: query) }
            }
            .coordinateSpace(.named(Place.page))
            .padding(.horizontal, Measure.edge).padding(.bottom, Space.x64)
            // Beside its index, not adrift in a wide window.
            .frame(maxWidth: Measure.page).frame(maxWidth: .infinity, alignment: beside ? .leading : .center)
            .motion(.quick, value: query.isEmpty)
        }
    }

    /// Follows the scrolling by itself, so the rows in it are left alone.
    private struct Scroller<Content: View>: View {
        let place: Place, last: String?
        @ViewBuilder let content: Content
        var body: some View {
            #if os(macOS)
            Glide(place: place, last: last, top: SettingsPage.top) { content }
            #else
            ScrollViewReader { reader in
            ScrollView { content }
                // A margin, not padding: a group jumped to stops as far below the edge as the first one.
                .contentMargins(.top, SettingsPage.top, for: .scrollContent)
                .scrollIndicators(SettingsPage.indicators)
                .onScrollGeometryChange(for: String?.self) { place.group(at: $0.contentOffset.y + $0.contentInsets.top) } action: { _, now in if place.at != now { place.at = now } }
                .onChange(of: place.wanted?.turn, initial: true) { old, new in
                    guard let to = place.wanted?.id, new != nil else { return }
                    // Opened there: it stands there already. Else it goes there.
                    if old == new { reader.scrollTo(to, anchor: .top) } else { move(.move) { reader.scrollTo(to, anchor: .top) } }
                }
                .pageEdges(search: true)
                .scrollDismissesKeyboard(.interactively)
                .onScrollPhaseChange { _, phase in if phase == .interacting || phase == .tracking { place.chosen = nil } }
                .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.containerSize.height >= $0.contentSize.height + $0.contentInsets.bottom - 8 } action: { _, end in if end, place.chosen == nil { place.chosen = last } else if !end, place.chosen == last { place.chosen = nil } }
            }
            #endif
        }
    }

    @ViewBuilder private func everything(_ shown: [SettingGroup]) -> some View {
        // Symbols stand on every row of the first page or on none: a column with holes is worse than no column.
        let symbols = shown.allSatisfy { $0.settings.allSatisfy(\.hasSymbol) }
        if person != nil || account != nil { SettingsAccount(person: person).id("account").transition(.opacity) }
        ForEach(shown) { g in GroupView(group: g, path: [], symbols: symbols).id(g.id).onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Place.page)).minY } action: { place.tops[g.id] = $0 } }.transition(.opacity)
        if person != nil || account?.known == true { SignOut(app: app, symbol: symbols, unsent: unsent, send: send, question: question) { try await leave?(); if person == nil { account?.leave() } }.id("sign out").transition(.opacity) }
    }

    private func find(_ path: [String]) -> Setting? {
        // A group that became a row has its own name; the index beside a wide page never makes one.
        if path == ["account"] {
            if let inner = accountPage ?? person?.page { return Setting.page("Account", inner) }
            return account.map { a in Setting.page("Account") { a.page() } }
        }
        let all = groups
        var groups = all + short(all), found: Setting?
        for name in path {
            found = groups.lazy.flatMap(\.settings).first { $0.id == name }
            if case .page(_, _, let inner)? = found?.kind { groups = inner() }
        }
        return found
    }

    // MARK: Index and page, side by side

    private func index(_ all: [SettingGroup]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x2) {
                SearchField("Search", text: $query).padding(.bottom, Space.x8)
                Index(entries: all.map { .init(id: $0.id, title: $0.title ?? "", symbol: $0.symbol) }, place: place, inside: !steps.isEmpty) { id in
                    query = ""; steps = []; place.go(id)
                }
            }
            .padding(12)
        }
        .scrollBounceBehavior(.basedOnSize)
        #if os(macOS)
        .scrollIndicators(.never)
        #endif
    }
    private func back() { move(.move) { _ = steps.popLast() } }

    #if os(iOS)
    private func split(_ all: [SettingGroup]) -> some View {
        HStack(spacing: 0) {
            index(all).frame(width: 264)
            NavigationStack(path: $steps) { page(all).navigationTitle("Settings").toolbarTitleDisplayMode(.inline).modifier(Close()).modifier(Pages(find: find)) }.frame(maxWidth: .infinity)
        }
    }
    #endif

    /// The groups by name, the one he looks at marked.
    private struct Index: View {
        struct Entry: Identifiable { let id: String, title: String, symbol: String }
        let entries: [Entry], place: Place, inside: Bool, go: (String) -> Void
        @Namespace private var marks
        #if os(macOS)
        @Environment(\.walk) private var walk
        #endif

        var body: some View {
            let now = inside ? place.chosen : place.now(entries.map(\.id))
            ScrollViewReader { list in
                VStack(alignment: .leading, spacing: Space.x2) {
                    ForEach(Array(entries.enumerated()), id: \.element.id) { n, e in row(e, on: e.id == now, n: n).id(e.id) }
                }
                // The marked one is always to be seen, also in a window lower than the list.
                .onChange(of: now) { if let now { list.scrollTo(now) } }
            }
        }

        private func row(_ e: Entry, on: Bool, n: Int) -> some View {
            Button { go(e.id) } label: {
                Label { Text(e.title).type(.body).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading) } icon: { Image(systemName: e.symbol).font(.system(.body, weight: .medium)).frame(width: 20) }
                    .foregroundStyle(on ? Color.ink : .quiet).padding(.horizontal, 10).frame(minHeight: Measure.row - 6)
                    #if os(macOS)
                    .overlay(alignment: .trailing) { if n < 9, walk?.numbers == true { Text("⌘\(n + 1)").type(.note).foregroundStyle(Color.quiet).padding(.horizontal, 6).background(Color.ground, in: .capsule).padding(.trailing, 6).transition(.opacity) } }
                    .motion(.touch, value: walk?.numbers)
                    #endif
            }
            .buttonStyle(PressStyle(corner: 10))
            .background { if on { RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.pressed).matchedGeometryEffect(id: "mark", in: marks) } }
            .motion(.quick, value: on).accessibilityAddTraits(on ? .isSelected : [])
        }
    }
}

/// Who it is, in an app whose account isn't aza's.
public struct SettingsPerson {
    let name: String, detail: String?, id: String, picture: Image?, page: (() -> [SettingGroup])?
    public init(name: String, detail: String? = nil, id: String, picture: Image? = nil, page: (() -> [SettingGroup])? = nil) { self.name = name; self.detail = detail; self.id = id; self.picture = picture; self.page = page }
}

private struct SettingsAccount: View {
    let person: SettingsPerson?
    @Environment(\.accountSlot) private var slot
    @Environment(\.settingsGo) private var go
    var body: some View {
        // The aza account's own card comes with the account itself.
        if let person {
            Button { go(SettingsStep(path: ["account"])) } label: { PersonCard(name: person.name, line: person.detail, mark: false) { if let p = person.picture { p.resizable().scaledToFill() } else { Avatar(name: person.name, id: person.id, size: 56) } } end: { if person.page != nil { Onward() } } }.buttonStyle(CardPress()).disabled(person.page == nil).accessibilityIdentifier("account")
        } else if let slot { slot.card(SettingsStep(path: ["account"])) }
    }
}

/// One setting on a page of the app's own, as it stands in the settings.
public struct SettingsPiece: View {
    let setting: Setting
    public init(_ setting: Setting) { self.setting = setting }
    public var body: some View { SettingRow(setting: setting, path: [], symbols: true) }
}

struct GroupView: View {
    let group: SettingGroup, path: [String]
    var symbols = false
    var body: some View {
        // What lies straight on the page comes out of the card, in its place.
        let parts = group.settings.reduce(into: [[Setting]]()) { all, s in
            if case .own(card: false, _) = s.kind { all.append([s]) } else if let last = all.last?.last, case .own(card: false, _) = last.kind { all.append([s]) } else if all.isEmpty { all = [[s]] } else { all[all.count - 1].append(s) }
        }
        Block(group.title, note: group.note) {
            VStack(spacing: Space.x8) {
                ForEach(parts, id: \.first?.id) { part in
                    if part.count == 1, case .own(card: false, let view) = part[0].kind { view } else {
                        Card { ForEach(part) { s in SettingRow(setting: s, path: path, symbols: symbols).transformPreference(LineStart.self) { $0 = SettingRow.inset(s, symbols) } } }
                    }
                }
            }
        }
        .motion(.move, value: group.settings.map(\.id)).environment(\.settingSymbols, symbols)
    }
}

/// The pages behind the rows, and where a row's step leads.
private struct Pages: ViewModifier {
    let find: ([String]) -> Setting?
    func body(content: Content) -> some View { content.navigationDestination(for: SettingsStep.self) { Inner(step: $0, find: find) } }

    struct Inner: View {
        let step: SettingsStep, find: ([String]) -> Setting?
        var back: (() -> Void)?
        @Environment(\.settingsGround) private var ground
        var body: some View {
            if let s = find(step.path) {
                VStack(spacing: 0) {
                    if let back { BackBar(title: s.title, back: back) }
                    if case .ownPage(_, let view) = s.kind { view().frame(maxWidth: .infinity, maxHeight: .infinity) } else {
                        Rolling {
                            VStack(spacing: Measure.gap) {
                                switch s.kind {
                                case .page(_, _, let groups): ForEach(groups()) { GroupView(group: $0, path: step.path) }
                                case .choice(let c): ChoicePage(choice: c)
                                default: EmptyView()
                                }
                            }
                            .padding(.horizontal, Measure.edge).padding(.top, Space.x8).padding(.bottom, Space.x64).frame(maxWidth: Measure.page).frame(maxWidth: .infinity)
                        }
                        .safeAreaInset(edge: .top, spacing: 0) { if case .page(_, let top?, _) = s.kind { top.padding(.horizontal, Measure.edge).padding(.bottom, Space.x16).frame(maxWidth: Measure.page).frame(maxWidth: .infinity).background(ground) } }
                    }
                }
                .background(ground.ignoresSafeArea())
                .navigationTitle(s.title)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .modifier(Close())
            }
        }
    }
}

/// A page inside the settings, as each system scrolls best.
private struct Rolling<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        #if os(macOS)
        Glide(top: 0) { content }
        #else
        ScrollView { content }.scrollDismissesKeyboard(.interactively).pageEdges()
        #endif
    }
}

/// Back and the page's name, on the page itself.
private struct BackBar: View {
    let title: String, back: () -> Void
    var body: some View {
        HStack(spacing: Space.x8) {
            Button(action: back) { Image(systemName: "chevron.backward").font(.system(.body, weight: .semibold)).foregroundStyle(Color.ink).frame(width: 28, height: 28) }.buttonStyle(PressStyle(corner: Corner.small)).keyboardShortcut("[", modifiers: .command).accessibilityLabel("Back")
            Text(title).type(.heading).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            Spacer()
        }
        .padding(.horizontal, Measure.edge - 8).padding(.vertical, 12).frame(maxWidth: Measure.page).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The one way out, on every page in the same place, so it never comes or goes.
struct Close: ViewModifier {
    @Environment(\.settingsClose) private var close
    func body(content: Content) -> some View {
        #if os(iOS)
        content.toolbar { if let close { ToolbarItem(placement: .topBarTrailing) { Button(role: .close, action: close).tint(Color.ink).accessibilityIdentifier("settings.close") } } }
        #else
        content
        #endif
    }
}

private struct TitleBar: ViewModifier {
    let title: String
    func body(content: Content) -> some View {
        content.navigationTitle(title)
            #if os(iOS)
            .toolbarTitleDisplayMode(.inlineLarge)
            #endif
    }
}

private struct Search: ViewModifier {
    @Binding var query: String
    func body(content: Content) -> some View {
        content.searchable(text: $query, prompt: Text("Search settings").foregroundStyle(Color.quiet)).autocorrectionDisabled()
            #if os(iOS)
            .textInputAutocapitalization(.never)
            .toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar) }
            #endif
    }
}

/// The settings that match, each as it stands on its page, under where it is.
private struct Found: View {
    let groups: [SettingGroup], query: String

    struct Hit: Identifiable { let id: String, names: [String], symbol: String, path: [String], settings: [Setting], score: Int }
    static func places(_ groups: [SettingGroup], _ query: String) -> [Hit] {
        let words = query.lowercased().folding(options: .diacriticInsensitive, locale: nil).split(separator: " ").map(String.init)
        func score(_ s: Setting) -> Int? {
            func fold(_ t: String) -> String { t.lowercased().folding(options: .diacriticInsensitive, locale: nil) }
            let title = fold(s.title), more = fold(([s.detail ?? ""] + s.words).joined(separator: " "))
            var sum = 0
            for w in words {
                if title.hasPrefix(w) { sum += 4 } else if title.contains(" " + w) { sum += 3 } else if more.hasPrefix(w) || more.contains(" " + w) { sum += 2 } else if title.contains(w) { sum += 1 } else { return nil }
            }
            return sum
        }
        func look(_ groups: [SettingGroup], names: [String], path: [String], symbol: String? = nil) -> [Hit] {
            groups.flatMap { g -> [Hit] in
                let here = names + (g.title.map { [$0] } ?? [])
                let whole = !(g.title ?? "").isEmpty && words.allSatisfy { g.title!.lowercased().hasPrefix($0) }
                let hits = g.settings.compactMap { s in score(s).map { (s, $0) } }
                let shown = whole ? g.settings : hits.map(\.0)
                let mine = shown.isEmpty ? [] : [Hit(id: here.joined(separator: "/") + (g.id), names: here, symbol: symbol ?? g.symbol, path: path, settings: shown, score: whole ? 5 : hits.map(\.1).max() ?? 0)]
                return mine + g.settings.flatMap { s -> [Hit] in if case .page(_, _, let inner) = s.kind { look(inner(), names: names + [s.title], path: path + [s.id], symbol: s.symbol ?? g.symbol) } else { [] } }
            }
        }
        return look(groups, names: [], path: []).sorted { $0.score > $1.score }
    }

    var body: some View {
        let places = Self.places(groups, query)
        if places.isEmpty {
            VStack(spacing: Space.x8) {
                Image(systemName: "magnifyingglass").font(.system(.largeTitle, weight: .medium)).foregroundStyle(Color.faint)
                Text("Nothing called “\(query)”").type(.strong).foregroundStyle(Color.quiet)
            }
            .frame(maxWidth: .infinity).padding(.top, Space.x64).transition(.opacity)
        }
        ForEach(places) { p in GroupView(group: SettingGroup(p.names.joined(separator: " › ")) { p.settings.map { $0.hasSymbol ? $0 : $0.symbol(p.symbol) } }, path: p.path, symbols: true) }.transition(.opacity).environment(\.sought, query)
    }
}

private struct SignOut: View {
    let app: String, symbol: Bool, unsent: () async -> Int, send: (() async throws -> Void)?, question: (() -> Setting.Question?)?, leave: () async throws -> Void
    @State private var wrong: String?
    @State private var asked: Setting.Question?
    @State private var asks = false
    @State private var left = 0
    @State private var working = false
    var body: some View {
        Card {
            Button { Task { await press() } } label: { Row("Sign out", symbol: symbol ? "rectangle.portrait.and.arrow.right" : nil, red: true) { if working { Working() } } }
                .buttonStyle(PressStyle()).disabled(working).accessibilityIdentifier("signOut")
                .asks($asks, asked) { go() }
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: working).motion(.quick, value: wrong)
    }

    private func press() async {
        if let question { asked = question() } else {
            left = await unsent()
            asked = Setting.Question("Sign out of \(app)?", left == 0 ? nil : left == 1 ? "1 change isn’t in your account yet and would be lost." : "\(left.formatted()) changes aren’t in your account yet and would be lost.",
                                     yes: left == 0 ? "Sign out" : "Sign out and lose \(left == 1 ? "it" : "them")",
                                     first: left > 0 && send != nil ? "Send \(left == 1 ? "it" : "them"), then sign out" : nil) { go(sending: true) }
        }
        if asked == nil { go() } else { asks = true }
    }
    private func go(sending: Bool = false) {
        working = true; wrong = nil
        Task { do { if sending { try await send?() }; try await leave() } catch { wrong = error.localizedDescription; Haptic.no.play() }; working = false }
    }
}

/// Whether the app may notify, and the way to change it.
private struct NotificationAccess: View {
    @Environment(\.settingSymbols) private var symbols
    @State private var state: UNAuthorizationStatus?
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Button(action: change) {
            Row("Notifications", detail: state == .denied ? "Turned off in \(Self.system)" : nil, symbol: symbols ? "bell" : nil) {
                switch state {
                case .authorized, .provisional, .ephemeral: Value("On")
                case .denied: Token { Text("Turn on") }
                case .notDetermined: Token(on: true) { Text("Allow") }
                default: EmptyView()
                }
            }
        }
        .buttonStyle(PressStyle()).motion(.quick, value: state)
        .task(id: phase) { state = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }
    }
    #if os(macOS)
    private static let system = "System Settings"
    #else
    private static let system = "Settings"
    #endif
    private func change() {
        if state == .notDetermined { Task { _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]); state = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus }; return }
        #if os(macOS)
        openURL(URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)
        #else
        openURL(URL(string: UIApplication.openNotificationSettingsURLString)!)
        #endif
    }
}

/// The one search field, where the system doesn't bring its own.
public struct SearchField: View {
    let prompt: String
    @Binding var text: String
    @FocusState private var typing: Bool
    #if os(macOS)
    @Environment(\.walk) private var walk
    #endif
    public init(_ prompt: String, text: Binding<String>) { self.prompt = prompt; _text = text }
    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(Color.quiet)
            TextField(prompt, text: $text, prompt: Text(prompt).foregroundStyle(Color.quiet)).textFieldStyle(.plain).labelsHidden().focused($typing).autocorrectionDisabled()
            if !text.isEmpty { Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(Color.quiet) }.buttonStyle(.plain).transition(.appear).accessibilityLabel("Clear") }
        }
        .type(.body).padding(.horizontal, 10).frame(minHeight: Measure.row - 8).background(Color.pressed, in: .capsule).contentShape(.capsule).onTapGesture { typing = true }
        .motion(.quick, value: text.isEmpty)
        #if os(macOS)
        .onChange(of: typing) { walk?.searching = typing }
        .onChange(of: walk?.asked, initial: true) {
            guard let walk, walk.asked > 0 else { return }
            typing = true
            // Taking the keyboard selects what stands in a field: the next letter would replace the first.
            DispatchQueue.main.async { if let field = NSApp.keyWindow?.firstResponder as? NSTextView { field.setSelectedRange(NSRange(location: field.string.utf16.count, length: 0)) } }
        }
        #endif
    }
}

public extension View {
    /// What scrolls is gone before it gets to the title or the search field: nothing is read through either.
    func pageEdges(search: Bool = false) -> some View { modifier(PageEdges(search: search)) }
}

private struct PageEdges: ViewModifier {
    let search: Bool
    @Environment(\.settingsGround) private var ground
    /// Whether anything has gone under the bar: at rest there is no shade.
    @State private var under = false
    func body(content: Content) -> some View {
        #if os(iOS)
        content.scrollEdgeEffectHidden(true, for: .all)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 4 } action: { under = $1 }
            .overlay(alignment: .top) { fade(.bottom).opacity(under ? 1 : 0).motion(.touch, value: under) }
            .overlay(alignment: .bottom) { if search { fade(.top) } }
        #else
        content
        #endif
    }
    /// Solid under the bar, then 16 points of going.
    private func fade(_ away: UnitPoint) -> some View {
        GeometryReader { g in
            let bar = away == .bottom ? g.safeAreaInsets.top : g.safeAreaInsets.bottom
            VStack(spacing: 0) {
                if away == .top { gradient(from: .bottom, to: .top) }
                ground.frame(height: bar)
                if away == .bottom { gradient(from: .top, to: .bottom) }
            }
            .frame(maxHeight: .infinity, alignment: away == .bottom ? .top : .bottom).offset(y: away == .bottom ? -bar : bar)
        }
        .allowsHitTesting(false).accessibilityHidden(true)
    }
    private func gradient(from: UnitPoint, to: UnitPoint) -> some View { LinearGradient(colors: [ground, ground.opacity(0)], startPoint: from, endPoint: to).frame(height: Space.x16) }
}

extension EnvironmentValues {
    @Entry package var settingsGround = Color.ground
    @Entry var settingSymbols = false
    @Entry var settingsClose: (() -> Void)?
    @Entry package var settingsGo: (SettingsStep) -> Void = { _ in }
    /// The account, as whoever has one says it.
    @Entry package var accountSlot: AccountSlot?
}

package struct AccountSlot {
    let app: String, known: Bool, syncs: Bool, card: (SettingsStep) -> AnyView, page: () -> AnyView, leave: () -> Void
    package init(app: String, known: Bool, syncs: Bool, card: @escaping (SettingsStep) -> AnyView, page: @escaping () -> AnyView, leave: @escaping () -> Void) { self.app = app; self.known = known; self.syncs = syncs; self.card = card; self.page = page; self.leave = leave }
}

/// Who it is: picture, name, a line, over the pressed mark. The account's card and a person's are this one.
package struct PersonCard<Picture: View, End: View>: View {
    let name: String, line: String?, mark: Bool, picture: Picture, end: End
    @Environment(\.dynamicTypeSize) private var text
    /// `mark`: it's an aza account. The pressed mark says that and nothing else.
    package init(name: String, line: String?, mark: Bool = true, @ViewBuilder picture: () -> Picture, @ViewBuilder end: () -> End) { self.name = name; self.line = line; self.mark = mark; self.picture = picture(); self.end = end() }
    package var body: some View {
        let shape = RoundedRectangle(cornerRadius: Measure.card, style: .continuous), large = text.isAccessibilitySize
        HStack(spacing: 14) {
            picture.frame(width: 56, height: 56).clipShape(.circle).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(.title3, weight: .bold)).foregroundStyle(Color.ink).lineLimit(large ? 2 : 1).minimumScaleFactor(0.75)
                if let line { Text(line).type(.detail).foregroundStyle(Color.quiet).lineLimit(large ? 3 : 1).minimumScaleFactor(0.875).truncationMode(.middle).contentTransition(.opacity) }
            }
            Spacer(minLength: 8)
            end
        }
        .padding(12).padding(.trailing, 4).frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
        .background(alignment: .trailing) { if mark { EngravedMark().frame(width: 104, height: 104).padding(.trailing, 28) } }
        .background(Color.card).clipShape(shape).contentShape(shape)
    }
}

extension Setting {
    /// Its own drawing and the pictures have no name to stand before.
    var hasSymbol: Bool { switch kind { case .own, .icon, .list, .colour(_, _, _, _, named: false): true; default: symbol != nil || picture != nil } }
    /// Whether the keyboard stops at it. What only says something is passed by.
    var stops: Bool { switch kind { case .status, .progress, .own, .icon: false; default: true } }
    /// Whether this device has it at all.
    var drawn: Bool {
        #if os(iOS)
        if case .shortcut = kind { return false }
        #else
        if case .icon = kind { return false }
        #endif
        return true
    }
}

extension Bundle {
    var version: String {
        let v = infoDictionary?["CFBundleShortVersionString"] as? String ?? "1", b = infoDictionary?["CFBundleVersion"] as? String ?? ""
        return b.isEmpty || b == v || b == "1" ? v : "\(v) (\(b))"
    }
}
