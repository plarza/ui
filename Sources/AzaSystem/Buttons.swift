import SwiftUI

/// The buttons there are. `main` is filled with the app's colour, one a screen; `quiet` is the other answer, the same
/// shape; `red` leads to something that takes away, `danger` does it; `small` stands in a row or under a notice.
public struct Press<Label: View>: View {
    public enum Kind: Sendable { case main, quiet, red, danger, small }
    public enum Stage: Equatable, Sendable { case ready, working, done }
    let kind: Kind, stage: Stage, action: () -> Void, label: Label
    @Environment(\.isEnabled) private var enabled

    /// - Parameter stage: while it works, and once it's done, it keeps its size and says so in its place.
    public init(_ kind: Kind = .main, stage: Stage = .ready, action: @escaping () -> Void, @ViewBuilder label: () -> Label) { self.kind = kind; self.stage = stage; self.action = action; self.label = label() }

    public var body: some View {
        Button { if stage == .ready { action() } } label: {
            ZStack {
                label.opacity(stage == .ready ? 1 : 0)
                switch stage {
                case .ready: EmptyView()
                case .working: Working(ink)
                case .done: Image(systemName: "checkmark").font(.system(.title3, weight: .bold)).transition(.appear)
                }
            }
            .lineLimit(1).minimumScaleFactor(0.75).foregroundStyle(ink)
            #if os(macOS)
            .font(.system(size: 13, weight: .semibold)).frame(maxWidth: kind == .small ? nil : .infinity, minHeight: kind == .small ? 28 : 36)
            #else
            .font(.system(kind == .small ? .subheadline : .headline, weight: .semibold)).frame(maxWidth: kind == .small ? nil : .infinity, minHeight: kind == .small ? 36 : 56)
            #endif
            .padding(.horizontal, 16)
        }
        .buttonStyle(Pressing(ground: ground)).opacity(enabled ? 1 : 0.4375)
        .motion(.quick, value: stage).motion(.quick, value: enabled).accessibilityValue(stage == .working ? "Working" : stage == .done ? "Done" : "")
    }

    private var ground: Color { switch kind { case .main: Appearance.shared.fill; case .quiet, .small, .red: .card; case .danger: .bad } }
    private var ink: Color { switch kind { case .main: Appearance.shared.onFill; case .quiet, .small: .ink; case .red: .bad; case .danger: .ground } }

    private struct Pressing: ButtonStyle {
        let ground: Color
        func makeBody(configuration: Configuration) -> some View {
            configuration.label.background(ground, in: .capsule).overlay { Capsule().fill(Color.pressed).opacity(configuration.isPressed ? 1 : 0) }.contentShape(.capsule)
                .scaleEffect(configuration.isPressed && !Motion.reduced ? 0.984375 : 1)
                .animation(configuration.isPressed ? Motion.touch.animation : Motion.quick.animation, value: configuration.isPressed)
        }
    }
}
public extension Press where Label == Text { init(_ title: String, _ kind: Kind = .main, stage: Stage = .ready, action: @escaping () -> Void) { self.init(kind, stage: stage, action: action) { Text(title) } } }

/// Something to know, on the page, until it's no longer so. Tapped, it does something about it.
public struct Notice: View {
    public enum Tone: Sendable { case quiet, warn, bad }
    let title: String, text: String?, tone: Tone, action: (() -> Void)?
    public init(_ title: String, _ text: String? = nil, tone: Tone = .quiet, action: (() -> Void)? = nil) { self.title = title; self.text = text; self.tone = tone; self.action = action }
    public var body: some View {
        let colour: Color = switch tone { case .quiet: .quiet; case .warn: .warn; case .bad: .bad }
        let card = Card { HStack(spacing: 0) {
            Image(systemName: tone == .quiet ? "info.circle" : "exclamationmark.triangle.fill").font(.system(.body, weight: .medium)).foregroundStyle(colour).frame(width: Measure.symbol).padding(.leading, Measure.inset).accessibilityHidden(true)
            Row(title, detail: text) { if action != nil { Onward() } }.padding(.leading, -4)
        } }
        if let action { Button(action: action) { card }.buttonStyle(CardPress()) } else { card }
    }
}

/// A page that says one thing: nothing here yet, nothing found, no way to reach it. A symbol, what it is, one line on
/// what to do, and the button that does it. Scrolls when the text is large.
public struct Says<Answers: View>: View {
    let symbol: String, title: String, text: String?, answers: Answers
    public init(_ symbol: String, _ title: String, _ text: String? = nil, @ViewBuilder answers: () -> Answers = { EmptyView() }) { self.symbol = symbol; self.title = title; self.text = text; self.answers = answers() }
    public var body: some View {
        GeometryReader { room in
            ScrollView {
                Nothing(symbol, title, text) { answers }.frame(minHeight: room.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .transition(.opacity)
    }
}

/// The same in a list that scrolls itself, where the rows would be.
public struct Nothing<Answers: View>: View {
    let symbol: String, title: String, text: String?, answers: Answers
    public init(_ symbol: String, _ title: String, _ text: String? = nil, @ViewBuilder answers: () -> Answers = { EmptyView() }) { self.symbol = symbol; self.title = title; self.text = text; self.answers = answers() }
    public var body: some View {
        VStack(spacing: Space.x8) {
            Image(systemName: symbol).font(.system(.largeTitle, weight: .medium)).foregroundStyle(Color.faint).padding(.bottom, Space.x8).accessibilityHidden(true)
            Text(title).type(.heading).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
            if let text { Text(text).type(.detail).foregroundStyle(Color.quiet).fixedSize(horizontal: false, vertical: true) }
            if Answers.self != EmptyView.self { VStack(spacing: Space.x8) { answers }.frame(maxWidth: 320).padding(.top, Space.x16) }
        }
        .multilineTextAlignment(.center).frame(maxWidth: 480).padding(.horizontal, Space.x32).frame(maxWidth: .infinity).accessibilityElement(children: .contain)
    }
}

/// A round piece of glass over what scrolls: search, a new one, back. 44 points; another symbol takes its place in it.
public struct Round: View {
    let symbol: String, label: String, colour: Color, action: () -> Void
    public init(_ symbol: String, _ label: String, colour: Color = .ink, action: @escaping () -> Void) { self.symbol = symbol; self.label = label; self.colour = colour; self.action = action }
    public var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(.body, weight: .medium)).foregroundStyle(colour).contentTransition(.symbolEffect(.replace)).frame(width: 44, height: 44).contentShape(.circle)
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle).controlRow().accessibilityLabel(label).motion(.quick, value: symbol)
    }
}

/// A field on its own: its name over it, what's wrong under it. `lines`: it grows with what's written, from the first to the last of them.
public struct Field: View {
    let title: String, prompt: String, secret: Bool, lines: ClosedRange<Int>?, wrong: String?
    @Binding var text: String
    @FocusState private var typing: Bool
    public init(_ title: String, text: Binding<String>, prompt: String = "", secret: Bool = false, lines: ClosedRange<Int>? = nil, wrong: String? = nil) { self.title = title; _text = text; self.prompt = prompt; self.secret = secret; self.lines = lines; self.wrong = wrong }
    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title).type(.body).foregroundStyle(Color.ink)
                Group { if secret { SecureField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.quiet)) } else if let lines { TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.quiet), axis: .vertical).lineLimit(lines) } else { TextField(title, text: $text, prompt: Text(prompt).foregroundStyle(Color.quiet)) } }
                    .textFieldStyle(.plain).labelsHidden().type(.body).foregroundStyle(Color.ink).tint(Appearance.shared.tint).focused($typing)
                    .padding(.horizontal, 14).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: Measure.token, alignment: .leading).background(Color.raised, in: .rect(cornerRadius: Measure.token / 2, style: .continuous))
            }
            .padding(.horizontal, Measure.inset).padding(.vertical, 12).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect).onTapGesture { typing = true }
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: wrong)
    }
}

/// An address, a file name, an ID: broken where it can be read on, never with a hyphen that isn't in it.
public struct Unbroken: View {
    let text: String
    public init(_ text: String) { self.text = text }
    public var body: some View { Text(text.map(String.init).joined(separator: "\u{200B}")).accessibilityLabel(text) }
}
