import AzaTokens
import SwiftUI

public extension Color {
    /// The page.
    static let ground = system(SystemColours.ground)
    /// The page of a sheet: in dark a step above the page it lies over, so it has an edge.
    static let sheet = system(SystemColours.sheet)
    /// What rows lie on. Solid: glass is for what floats.
    static let card = system(SystemColours.card)
    /// On a card: a chosen segment, a field.
    static let raised = system(SystemColours.raised)
    static let ink = system(SystemColours.ink)
    /// A second line, a value nobody can change. Reads at 4.5 to 1 on a card.
    static let quiet = system(SystemColours.quiet)
    /// Never text: a chevron, an empty circle.
    static let faint = system(SystemColours.faint)
    /// Behind letters that were searched for.
    static let found = Color(light: RGBA(0xFFE066FF), dark: RGBA(0x6B5600FF))
    static let line = system(SystemColours.line)
    static let pressed = system(SystemColours.press)
    static let good = system(SystemColours.good), warn = system(SystemColours.warn), bad = system(SystemColours.bad)

    private static func system(_ c: (light: RGBA, dim: RGBA, dark: RGBA)) -> Color {
        #if os(macOS)
        // Asked for as it's drawn, so OLED Dark changes a page that's open.
        Color(nsColor: NSColor(name: nil) { look in
            guard look.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua else { return NSColor(Color(c.light)) }
            return NSColor(Color(MainActor.assumeIsolated { Appearance.shared.mode == .oledDark } ? c.dark : c.dim))
        })
        #else
        Color(light: c.light, dark: c.dark)
        #endif
    }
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

    var font: Font {
        #if os(macOS)
        let t = switch self { case .title: PointerType.title; case .heading: PointerType.heading; case .label: PointerType.label; case .body: PointerType.body; case .strong: PointerType.strong; case .detail: PointerType.detail; case .note: PointerType.note }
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
        }
        #endif
    }
}

public extension View {
    func type(_ role: TextRole) -> some View { font(role.font) }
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
                    row.overlay(alignment: .topTrailing) {
                        if row.id != rows.first?.id { Hairline().padding(.leading, row.containerValues.lineInset).padding(.trailing, Measure.inset) }
                    }
                }
            }
        }
        .background(Color.card, in: .rect(cornerRadius: Measure.card, style: .continuous))
        .clipShape(.rect(cornerRadius: Measure.card, style: .continuous))
    }
}

extension ContainerValues { @Entry var lineInset: CGFloat = Measure.inset }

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
    let on: Bool, content: Content
    @Environment(\.isEnabled) private var enabled
    public init(on: Bool = false, @ViewBuilder content: () -> Content) { self.on = on; self.content = content() }

    public var body: some View {
        content
            #if os(macOS)
            .font(.system(.body, weight: .medium)).padding(.horizontal, 10)
            #else
            .font(.system(.callout, weight: .medium)).padding(.horizontal, 14)
            #endif
            .monospacedDigit().lineLimit(1)
            .foregroundStyle(on ? Appearance.shared.onFill : Color.ink)
            .frame(minHeight: Measure.token)
            .background(on ? AnyShapeStyle(Appearance.shared.fill) : AnyShapeStyle(Color.raised), in: .capsule)
            .opacity(enabled ? 1 : 0.5)
    }
}
