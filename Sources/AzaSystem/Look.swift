import AzaTokens
import SwiftUI

public extension Color {
    /// The page.
    static var ground: Color { system(\.ground) }
    /// The page of a sheet: in dark a step above the page it lies over, so it has an edge.
    static var sheet: Color { system(\.sheet) }
    /// What rows lie on. Solid: glass is for what floats.
    static var card: Color { system(\.card) }
    /// On a card: a value to change, a field, a chosen segment.
    static var raised: Color { system(\.raised) }
    static var ink: Color { system(\.ink) }
    /// A second line, a value nobody can change, a hint. Reads at 4.5 to 1 on a card.
    static var quiet: Color { system(\.quiet) }
    /// Never text: a chevron.
    static var faint: Color { system(\.faint) }
    static var line: Color { system(\.line) }
    static var pressed: Color { system(\.press) }
    static var good: Color { system(\.good) }
    static var warn: Color { system(\.warn) }
    static var bad: Color { system(\.bad) }
    /// Behind letters that were searched for.
    static let found = Color(light: RGBA(0xFFE066FF), dark: RGBA(0x6B5600FF))

    private static func system(_ c: KeyPath<SystemPalette, RGBA>) -> Color {
        let a = Appearance.shared, light = a.light[keyPath: c], dark = a.dark[keyPath: c]
        #if os(macOS)
        // Asked for as it's drawn, so OLED Dark changes a page that's open.
        return Color(light: light, dark: a.mode == .oledDark ? SystemPalette.dark[keyPath: c] : dark)
        #else
        return Color(light: light, dark: dark)
        #endif
    }
}

public extension Appearance {
    /// The colours of an app whose themes change more than the accent: Chat's. Set one and every page takes it at once.
    var light: SystemPalette { get { themes?.light ?? .light } set { themes = (newValue, dark) } }
    #if os(macOS)
    var dark: SystemPalette { get { themes?.dark ?? .dim } set { themes = (light, newValue) } }
    #else
    var dark: SystemPalette { get { themes?.dark ?? .dark } set { themes = (light, newValue) } }
    #endif
}

/// The type there is. Every one grows with the text size.
public enum TextRole: Sendable {
    /// A page's name.
    case title
    /// Over a part of a page.
    case heading
    /// Over a card. Quiet: the page's name is the loud one.
    case label
    /// A row's name.
    case body
    /// A name that stands out: a person, a book.
    case strong
    /// Under a row's name, a value beside it.
    case detail
    /// Under a card, over a field.
    case note
    /// A count, a mark, a name under a small picture. Never a sentence.
    case badge

    var font: Font {
        #if os(macOS)
        let t = switch self { case .title: PointerType.title; case .heading: PointerType.heading; case .label: PointerType.label; case .body: PointerType.body; case .strong: PointerType.strong; case .detail: PointerType.detail; case .note: PointerType.note; case .badge: PointerType.badge }
        return .system(size: t.size, weight: t.bold ? .bold : t.semibold ? .semibold : .regular)
        #else
        switch self {
        case .title: .system(.largeTitle, weight: .bold)
        case .heading: .system(.title3, weight: .bold)
        case .label: .system(.subheadline, weight: .semibold)
        case .body: .system(.body)
        case .strong: .system(.body, weight: .semibold)
        case .detail: .system(.subheadline)
        case .note: .system(.footnote)
        case .badge: .system(.caption2, weight: .semibold)
        }
        #endif
    }
}

public extension View {
    func type(_ role: TextRole) -> some View { font(role.font) }

    /// On a list or a scroll view that fills the screen: on an iPad or in a wide window what's in it stands in the middle, no
    /// wider than a page, and it still scrolls from anywhere. On a phone nothing changes. A `Page` does it by itself.
    func readable(_ width: CGFloat = Measure.page) -> some View { modifier(Readable(most: width)) }
}

private struct Readable: ViewModifier {
    let most: CGFloat
    @State private var room: CGFloat = 0
    func body(content: Content) -> some View {
        // As safe area: AzaList lays its rows out within it, as scroll views and lists do.
        content.safeAreaPadding(.horizontal, max(0, (room - most) / 2)).onGeometryChange(for: CGFloat.self) { $0.size.width + $0.safeAreaInsets.leading + $0.safeAreaInsets.trailing } action: { room = $0 }
    }
}

/// The measures rows, cards and pages share: a finger's on the iPhone and iPad, a pointer's on the Mac.
public enum Measure {
    private static func own(_ m: (finger: Double, pointer: Double)) -> CGFloat {
        #if os(macOS)
        m.pointer
        #else
        m.finger
        #endif
    }
    /// From the edge of the screen to a card, and from there to its words.
    public static let edge = own(Measures.edge), inset = own(Measures.inset)
    /// The least height of a row; the column its symbol stands in.
    public static let row = own(Measures.row), symbol = own(Measures.symbol)
    /// A card's corners; between two cards.
    public static let card = own(Measures.card), gap = own(Measures.gap)
    /// A value in its capsule.
    public static let token = own(Measures.token)


    /// Lines longer than this are hard to follow.
    public static let page = own(Measures.page)
}

/// A card of rows, a line between each two, starting where the names start.
public struct Card<Content: View>: View {
    @ViewBuilder let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        Group(subviews: content) { rows in
            VStack(spacing: 0) {
                ForEach(rows) { row in
                    row.overlayPreferenceValue(LineStart.self, alignment: .topTrailing) { start in
                        if row.id != rows.first?.id { Hairline().padding(.leading, start ?? Measure.inset).padding(.trailing, Measure.inset).allowsHitTesting(false) }
                    }
                }
            }
        }
        .background(Color.card, in: .rect(cornerRadius: Measure.card, style: .continuous))
        .clipShape(.rect(cornerRadius: Measure.card, style: .continuous))
    }
}

/// A card for as many rows as there are: only those on screen are made. In a `Page` or another scroll view.
public struct LongCard<Item: Identifiable, Content: View>: View {
    let items: [Item], content: (Item) -> Content
    public init(_ items: [Item], @ViewBuilder content: @escaping (Item) -> Content) { self.items = items; self.content = content }
    public var body: some View {
        let first = items.first?.id, last = items.last?.id
        LazyVStack(spacing: 0) {
            ForEach(items) { item in
                let top = item.id == first ? Measure.card : 0, bottom = item.id == last ? Measure.card : 0
                let shape = UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: bottom, bottomTrailingRadius: bottom, topTrailingRadius: top, style: .continuous)
                content(item)
                    .overlayPreferenceValue(LineStart.self, alignment: .topTrailing) { start in
                        if item.id != first { Hairline().padding(.leading, start ?? Measure.inset).padding(.trailing, Measure.inset).allowsHitTesting(false) }
                    }
                    .background(Color.card, in: shape).clipShape(shape)
            }
        }
    }
}

/// Where the line over a row starts: under its name. A row says it, through whatever is wrapped round it.
package struct LineStart: PreferenceKey {
    package static let defaultValue: CGFloat? = nil
    package static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) { value = value ?? nextValue() }
}

public struct Hairline: View {
    @Environment(\.displayScale) private var scale
    public init() {}
    public var body: some View { Color.line.frame(height: 1 / scale).accessibilityHidden(true) }
}

/// A heading, its card, and a line under it.
public struct Block<Content: View>: View {
    let title: String?, note: String?, content: Content
    public init(_ title: String? = nil, note: String? = nil, @ViewBuilder content: () -> Content) { self.title = title; self.note = note; self.content = content() }

    public var body: some View {
        VStack(alignment: .leading, spacing: Space.x8) {
            if let title { Text(title).type(.label).foregroundStyle(Color.quiet).padding(.leading, Measure.inset).accessibilityAddTraits(.isHeader) }
            content
            if let note { Text(note).type(.note).foregroundStyle(Color.quiet).fixedSize(horizontal: false, vertical: true).padding(.horizontal, Measure.inset) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The press every row and tile has: at once under the finger, gone softly.
public struct PressStyle: ButtonStyle {
    var corner: CGFloat
    public init(corner: CGFloat = 0) { self.corner = corner }
    public func makeBody(configuration: Configuration) -> some View { Pressed(configuration: configuration, corner: corner) }

    private struct Pressed: View {
        let configuration: Configuration, corner: CGFloat
        @State private var over = false
        var body: some View {
            configuration.label.contentShape(.rect)
                .background { RoundedRectangle(cornerRadius: corner, style: .continuous).fill(Color.pressed).opacity(configuration.isPressed ? 1 : over ? 0.5 : 0) }
                .animation(configuration.isPressed ? nil : Motion.quick.animation, value: configuration.isPressed)
                #if os(macOS)
                .onHover { over = $0 }.motion(.touch, value: over)
                #endif
        }
    }
}

/// A value that can be changed, in a capsule that lies on the card. What stands in one answers a tap; what doesn't, doesn't.
/// `on` fills it with the app's colour: the one thing to press here.
public struct Token<Content: View>: View {
    let on: Bool, red: Bool, working: Bool, content: Content
    @Environment(\.isEnabled) private var enabled
    /// `working` keeps its size and shows that it is.
    public init(on: Bool = false, red: Bool = false, working: Bool = false, @ViewBuilder content: () -> Content) { self.on = on; self.red = red; self.working = working; self.content = content() }

    public var body: some View {
        content.opacity(working ? 0 : 1).overlay { if working { Working() } }.motion(.quick, value: working)
            #if os(macOS)
            .font(.system(.body, weight: .medium)).padding(.horizontal, 10)
            #else
            .font(.system(.callout, weight: .medium)).padding(.horizontal, 14)
            #endif
            .monospacedDigit().lineLimit(1)
            .foregroundStyle(on ? Appearance.shared.onFill : red ? Color.bad : .ink)
            .frame(minHeight: Measure.token)
            .background(on ? AnyShapeStyle(Appearance.shared.fill) : AnyShapeStyle(Color.raised), in: .capsule)
            .opacity(enabled ? 1 : 0.5)
    }
}

/// A page: its name, its ground, what scrolls on it at the measures every page has.
public struct Page<Content: View>: View {
    let title: String, content: Content
    @Environment(\.settingsGround) private var ground
    public init(_ title: String, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    public var body: some View {
        ScrollView {
            VStack(spacing: Measure.gap) { content }
                .padding(.horizontal, Measure.edge).padding(.top, Space.x8).padding(.bottom, Space.x64).frame(maxWidth: Measure.page).frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively).pageEdges().background(ground.ignoresSafeArea()).navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// Chosen or not, at the end of a row.
public struct Tick: View {
    let on: Bool
    public init(_ on: Bool) { self.on = on }
    public var body: some View { Image(systemName: "checkmark").font(.system(.body, weight: .bold)).foregroundStyle(Appearance.shared.tint).scaleEffect(on ? 1 : 0.5).opacity(on ? 1 : 0).motion(.lively, value: on).accessibilityHidden(true) }
}

/// What else can be done with a row: three dots at its end, over 44 points.
public struct More<Items: View>: View {
    let items: Items
    public init(@ViewBuilder _ items: () -> Items) { self.items = items() }
    public var body: some View {
        Menu { items } label: { Image(systemName: "ellipsis").font(.system(.body, weight: .semibold)).foregroundStyle(Color.quiet).frame(width: 44, height: 36).contentShape(.rect) }
            .menuIndicator(.hidden).buttonStyle(.plain).padding(.trailing, -12).accessibilityLabel("More")
    }
}

/// The top of a page about one thing: a person, an app, a book, a lift. Its picture, its name, what else it's known by.
public struct Hero<Picture: View>: View {
    let title: String, lines: [String], size: CGFloat, picture: Picture
    public init(_ title: String, lines: [String] = [], size: CGFloat = 88, @ViewBuilder picture: () -> Picture) { self.title = title; self.lines = lines; self.size = size; self.picture = picture() }
    public var body: some View {
        VStack(spacing: Space.x4) {
            picture.frame(width: size, height: size).padding(.bottom, Space.x8).accessibilityHidden(true)
            Text(title).type(.title).foregroundStyle(Color.ink).minimumScaleFactor(0.75).accessibilityAddTraits(.isHeader)
            ForEach(lines, id: \.self) { Unbroken($0).type(.detail).foregroundStyle(Color.quiet) }
        }
        .multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, Space.x8)
    }
}

/// An app's or a site's icon; without one, its first letter on the colour its ID gives, the same on the web.
@MainActor public enum AppMark {
    private static var letters: [String: Image] = [:]
    public static func image(_ name: String, id: String, icon: CGImage? = nil) -> Image {
        if let icon { return Image(decorative: icon, scale: 1) }
        if let have = letters[id + name] { return have }
        let ground = Avatar.colour(id)
        let r = ImageRenderer(content: Text(name.first.map { String($0).uppercased() } ?? "?").font(.system(size: 64, weight: .bold)).foregroundStyle(Color(ground.label)).frame(width: 128, height: 128).background(Color(ground)))
        r.scale = 2
        let image = r.cgImage.map { Image(decorative: $0, scale: 2) } ?? Image(systemName: "app")
        letters[id + name] = image
        return image
    }
}
