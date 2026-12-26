import PhotosUI
import SwiftUI

/// A row: a symbol or picture, a name, a line under it, and what stands at the end. Every list, card and menu page is made
/// of these. At the largest text sizes a wide end (`wide`: a value, a menu) goes under the name, so neither is cut.
public struct Row<End: View>: View {
    let title: String, detail: String?, symbol: String?, picture: Image?, colour: Color, wide: Bool, end: End
    var over: String?
    var lead: AnyView?, leadSize: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var text
    @Environment(\.sought) private var sought

    public init(_ title: String, detail: String? = nil, symbol: String? = nil, picture: Image? = nil, red: Bool = false, wide: Bool = false, @ViewBuilder end: () -> End = { EmptyView() }) {
        self.init(title, detail: detail, symbol: symbol, picture: picture, colour: red ? .bad : .ink, wide: wide, end: end)
    }
    /// `over`: what the title is, small above it, as over a field.
    public init(over: String, _ title: String, detail: String? = nil, symbol: String? = nil, picture: Image? = nil, @ViewBuilder end: () -> End = { EmptyView() }) {
        self.init(title, detail: detail, symbol: symbol, picture: picture, colour: .ink, end: end); self.over = over
    }
    /// `lead`: a view of the app's own before the name, a face with a dot on it say, `size` across.
    public init(_ title: String, detail: String? = nil, red: Bool = false, size: CGFloat = 40, @ViewBuilder lead: () -> some View, @ViewBuilder end: () -> End = { EmptyView() }) {
        self.init(title, detail: detail, symbol: nil, picture: nil, colour: red ? .bad : .ink, end: end); self.lead = AnyView(lead()); leadSize = size
    }
    init(_ title: String, detail: String?, symbol: String?, picture: Image?, colour: Color, wide: Bool = false, @ViewBuilder end: () -> End) {
        self.title = title; self.detail = detail; self.symbol = symbol; self.picture = picture; self.colour = colour; self.wide = wide; self.end = end()
    }

    public var body: some View {
        let layout = wide && text.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.x8)) : AnyLayout(HStackLayout(spacing: 12))
        HStack(spacing: 12) {
            icon
            layout {
                VStack(alignment: .leading, spacing: 2) {
                    if let over { Text(over).type(.note).foregroundStyle(Color.quiet) }
                    Marked(title, sought).type(.body).foregroundStyle(colour)
                    if let detail { Marked(detail, sought).type(.detail).foregroundStyle(Color.quiet) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                end
            }
        }
        .padding(.horizontal, Measure.inset).padding(.vertical, 10).frame(minHeight: Measure.row).contentShape(.rect)
        .preference(key: LineStart.self, value: lead == nil ? Self.line(symbol: symbol != nil || picture != nil) : Measure.inset + leadSize + 12)
    }

    @ViewBuilder private var icon: some View {
        if let lead { lead.frame(width: leadSize, height: leadSize).accessibilityHidden(true) } else { RowIcon(symbol: symbol, picture: picture, colour: colour) }
    }

    /// Where the line over a row begins: under its name.
    static func line(symbol: Bool) -> CGFloat { Measure.inset + (symbol ? Measure.symbol + 12 : 0) }
}

/// What stands before a name: a symbol in ink, or a picture of the same size. Always the same column.
struct RowIcon: View {
    let symbol: String?, picture: Image?
    var colour = Color.ink
    @ScaledMetric(relativeTo: .body) private var grown = 1.0
    var body: some View {
        let side = Measure.symbol * min(grown, 1.5)
        if let picture {
            picture.resizable().scaledToFill().frame(width: side, height: side).clipShape(.rect(cornerRadius: side * 0.25, style: .continuous)).accessibilityHidden(true)
        } else if let symbol {
            Image(systemName: symbol).font(.system(size: side * 0.68, weight: .medium)).foregroundStyle(colour).frame(width: side).accessibilityHidden(true)
        }
    }
}

public extension EnvironmentValues {
    /// What's searched for. Rows mark it where they have it.
    @Entry var sought = ""
}

/// A text with the letters that were searched for on the one yellow every app has.
public struct Marked: View {
    let text: String, query: String
    public init(_ text: String, _ query: String) { self.text = text; self.query = query }

    public var body: some View {
        if query.isEmpty { Text(whole(text)).accessibilityLabel(text) } else {
            pieces.reduce(Text(verbatim: "")) { all, p in p.found ? Text("\(all)\(Text(verbatim: p.text).customAttribute(Hit()))") : Text("\(all)\(Text(verbatim: p.text))") }.textRenderer(Painter())
        }
    }

    private var pieces: [(text: String, found: Bool)] {
        var hits: [Range<String.Index>] = []
        for word in query.split(separator: " ") {
            var from = text.startIndex
            while let r = text.range(of: word, options: [.caseInsensitive, .diacriticInsensitive], range: from..<text.endIndex) {
                // Where a word starts: "so" is in "song", not in "also".
                if r.lowerBound == text.startIndex || !text[text.index(before: r.lowerBound)].isLetter, !hits.contains(where: { $0.overlaps(r) }) { hits.append(r) }
                from = r.upperBound
            }
        }
        var out: [(String, Bool)] = [], at = text.startIndex
        for r in hits.sorted(by: { $0.lowerBound < $1.lowerBound }) { out += [(String(text[at..<r.lowerBound]), false), (String(text[r]), true)]; at = r.upperBound }
        return (out + [(String(text[at...]), false)]).filter { !$0.0.isEmpty }
    }

    private struct Hit: TextAttribute {}
    /// Round like everything else.
    private struct Painter: TextRenderer {
        func draw(layout: Text.Layout, in context: inout GraphicsContext) {
            for line in layout {
                for run in line where run[Hit.self] != nil {
                    let r = run.typographicBounds.rect
                    context.fill(Path(roundedRect: r.insetBy(dx: -2, dy: 0), cornerRadius: 5, style: .continuous), with: .color(.found))
                }
                context.draw(line)
            }
        }
    }
}

/// There is a page behind this row.
public struct Onward: View { public init() {}; public var body: some View { Image(systemName: "chevron.forward").font(.system(.footnote, weight: .semibold)).foregroundStyle(Color.faint).accessibilityHidden(true) } }

/// A row with a page behind it and what's chosen there. At the largest text sizes that goes under the name.
private struct OnwardRow: View {
    let setting: Setting, value: String?
    @Environment(\.dynamicTypeSize) private var text
    var body: some View {
        let under = text.isAccessibilitySize && value != nil
        Row(setting.title, detail: under ? value : setting.detail, symbol: setting.symbol, picture: setting.picture) { HStack(spacing: Space.x8) { if setting.needsHim { Image(systemName: "exclamationmark.triangle.fill").font(.system(.footnote)).foregroundStyle(Color.warn).padding(.trailing, -2) }; if !under, let value { Value(value, setting.needsHim ? .warn : .quiet) }; Onward() } }
    }
}

/// A value beside a name that can't be changed here.
public struct Value: View {
    let text: String, colour: Color
    @Environment(\.dynamicTypeSize) private var size
    public init(_ text: String, _ colour: Color = .quiet) { self.text = text; self.colour = colour }
    // At the largest sizes it stands under its name, and is as long as it is.
    public var body: some View { Text(whole(text)).type(.body).foregroundStyle(colour).monospacedDigit().lineLimit(size.isAccessibilitySize ? nil : 1).truncationMode(.middle).contentTransition(.numericText()) }
}

/// Something is under way. It takes the place of what was there and moves nothing.
/// Three dots, one after another taking the light. Only for what he started; waiting for a person is said in words.
public struct Working: View {
    let colour: Color
    public init(_ colour: Color = .quiet) { self.colour = colour }
    public var body: some View {
        Group {
            if Motion.reduced { dots(1) } else { PhaseAnimator([0, 1, 2]) { dots($0) } animation: { _ in .linear(duration: Springs.quick.duration) } }
        }
        .frame(minWidth: 24, minHeight: 12).transition(.appear).accessibilityLabel("Working")
    }
    private func dots(_ lit: Int) -> some View { HStack(spacing: 4) { ForEach(0..<3) { i in Circle().fill(colour).frame(width: 5, height: 5).opacity(i == lit ? 1 : 0.3125) } } }
}

/// Counts up when ↩ is pressed on the row a view stands in; an iPhone has no such thing.
@propertyWrapper struct OnReturn: DynamicProperty {
    #if os(macOS)
    @Environment(\.presses) private var presses
    var wrappedValue: Int { presses }
    #else
    var wrappedValue: Int { 0 }
    #endif
}

/// One setting, drawn.
struct SettingRow: View {
    let setting: Setting, path: [String]
    init(setting: Setting, path: [String], symbols: Bool) { self.path = path; self.setting = symbols ? setting : setting.symbol(nil) }
    @Environment(\.sought) private var sought
    @Environment(\.settingsGo) private var go

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            control
            if let problem = setting.problem { Wrong(problem) }
        }
        .disabled(!setting.enabled).opacity(setting.enabled ? 1 : 0.4375)
        .motion(.quick, value: setting.problem).motion(.quick, value: setting.enabled).motion(.move, value: setting.detail)
        .accessibilityElement(children: .contain).accessibilityIdentifier("setting." + setting.id)
        #if os(macOS)
        .modifier(Walked(key: SettingsWalk.key(path, setting)))
        #endif
    }

    /// Whether the name starts after a symbol.
    static func inset(_ s: Setting, _ symbols: Bool) -> CGFloat {
        if case .colour(_, _, _, _, named: false) = s.kind { return Row<EmptyView>.line(symbol: symbols) }
        return Row<EmptyView>.line(symbol: symbols && s.symbol != nil || s.picture != nil)
    }

    private func row(wide: Bool = false, @ViewBuilder _ end: () -> some View = { EmptyView() }) -> some View {
        Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, wide: wide, end: end)
    }

    /// A control taller than a row, with its symbol in the rows' column.
    private func led(@ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .top, spacing: -4) {
            if setting.symbol != nil || setting.picture != nil { RowIcon(symbol: setting.symbol, picture: setting.picture).padding(.leading, Measure.inset).padding(.top, 12) }
            content()
        }
    }

    @ViewBuilder private var control: some View {
        switch setting.kind {
        case .toggle(let on):
            Button { on.wrappedValue.toggle(); Haptic.tick.play() } label: {
                row { Toggle(setting.title, isOn: on).labelsHidden().toggleStyle(.switch).tint(Appearance.shared.switched).allowsHitTesting(false) }
            }
            .buttonStyle(PressStyle())
            .accessibilityRepresentation { Toggle(setting.title, isOn: on) }
        case .asked(let on, let set): AskedRow(setting: setting, on: on, set: set)
        case .choice(let c): ChoiceRow(setting: setting, choice: c, path: path)
        case .slider(let s): led { SliderRow(title: setting.title, detail: setting.detail, slide: s) }
        case .number(let n): NumberRow(setting: setting, number: n)
        case .text(let w): led { TextRow(title: setting.title, detail: setting.detail, words: w) }
        case .shortcut(let keys, let standard, let held):
            #if os(macOS)
            row(wide: true) { ShortcutToken(title: setting.title, keys: keys, standard: standard, held: held) }
            #else
            EmptyView()
            #endif
        case .colour(let hex, let choices, let custom, let standard, let named): led { ColourRow(title: setting.title, named: named, hex: hex, choices: choices, custom: custom, standard: standard) }
        case .icon(let icons): IconRow(icons: icons)
        case .list(let l): ListRows(list: l)
        case .picture(let p): PictureRow(setting: setting, picture: p)
        case .page(let value, _, _), .ownPage(let value, _):
            Button { go(SettingsStep(path: path + [setting.id])) } label: { OnwardRow(setting: setting, value: value()) }.buttonStyle(PressStyle())
        case .link(let url):
            Link(destination: url) { row { Image(systemName: "arrow.up.forward").font(.system(.footnote, weight: .semibold)).foregroundStyle(Color.faint) } }.buttonStyle(PressStyle())
        case .action(let red, let value, let run): ActionRow(setting: setting, red: red, value: value(), run: run)
        case .status(let value, let tone): row(wide: true) { Standing(value: value, tone: tone) }.accessibilityElement(children: .combine)
        case .copy(let text): CopyRow(setting: setting, text: text)
        case .progress(let done, let note):
            led { VStack(alignment: .leading, spacing: 6) {
                HStack { Marked(setting.title, sought).type(.body).foregroundStyle(Color.ink); Spacer(); if let done { Value(done.formatted(.percent.precision(.fractionLength(0)))) } else { Working() } }
                if let done { Bar(done) }
                if let note { Text(note).type(.note).foregroundStyle(Color.quiet).monospacedDigit() }
            }
            .padding(.horizontal, Measure.inset).padding(.vertical, 12).accessibilityElement(children: .combine) }
        case .own(_, let view): view
        }
    }
}

/// What's wrong, under what it's about.
public struct Wrong: View {
    let text: String
    public init(_ text: String) { self.text = text }
    public var body: some View {
        // With a sign of its own: in a pink app red alone could be anything.
        (Text(Image(systemName: "exclamationmark.circle.fill")) + Text(" ") + Text(text)).type(.detail).foregroundStyle(Color.bad).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Measure.inset).padding(.bottom, 12).transition(.unfold)
    }
}

private struct Standing: View {
    let value: String, tone: Setting.Tone
    private var colour: Color { switch tone { case .good: .good; case .warn: .warn; case .bad: .bad; default: .quiet } }
    var body: some View {
        HStack(spacing: Space.x8) {
            if !value.isEmpty { Value(value, colour) }
            // A step says where it stands in a word, never in a circle to tick.
            switch tone {
            case .working: Working()
            case .done: Image(systemName: "checkmark").font(.system(.body, weight: .bold)).foregroundStyle(Color.good).transition(.appear)
            case .todo: if value.isEmpty { Value("Not yet").transition(.opacity) }
            default: EmptyView()
            }
        }
        .motion(.lively, value: tone)
    }
}

/// A switch whose keeper can say no.
private struct AskedRow: View {
    let setting: Setting, on: Bool, set: (Bool) async throws -> Void
    @OnReturn private var returned
    @State private var want: Bool?
    @State private var wrong: String?
    @State private var turn = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { flip() } label: {
                Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture) {
                    Toggle(setting.title, isOn: .constant(want ?? on)).labelsHidden().toggleStyle(.switch).tint(Appearance.shared.switched).allowsHitTesting(false)
                }
            }
            .buttonStyle(PressStyle()).accessibilityRepresentation { Toggle(setting.title, isOn: Binding { want ?? on } set: { _ in flip() }) }
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: wrong).motion(.quick, value: want).onChange(of: on) { want = nil }.onChange(of: returned) { flip() }
    }

    private func flip() {
        let to = !(want ?? on)
        turn += 1; let mine = turn
        want = to; wrong = nil; Haptic.tick.play()
        Task {
            // Flipped again meanwhile: only the last answer counts.
            do { try await set(to); if turn == mine, on == to { want = nil } } catch { if turn == mine { want = nil; wrong = error.localizedDescription; Haptic.no.play() } }
        }
    }
}

// MARK: Choices

private struct ChoiceRow: View {
    let setting: Setting, choice: Setting.Choice, path: [String]
    @Environment(\.dynamicTypeSize) private var text
    @Environment(\.settingsGo) private var go
    @State private var place = CGRect.zero

    private var chosen: Binding<Int?> { Binding(get: choice.chosen) { i in if let i, i != choice.chosen() { Haptic.tick.play(); if place != .zero { Appearance.shared.touched = CGPoint(x: place.minX + place.width * (CGFloat(i) + 0.5) / CGFloat(choice.options.count), y: place.midY) }; move(.quick) { choice.choose(i) } } } }
    private var title: String { choice.chosen().map { choice.options[$0].title } ?? choice.none }

    var body: some View {
        switch choice.look {
        case .automatic, .inline:
            if text.isAccessibilitySize { stacked } else { ViewThatFits(in: .horizontal) {
                Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, wide: true) { segments.fixedSize() }
                VStack(alignment: .leading, spacing: 0) {
                    Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture)
                    segments.padding(.horizontal, Measure.inset).padding(.bottom, 14)
                }
            } }
        case .menu:
            Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, wide: true) {
                Menu {
                    Picker(setting.title, selection: chosen) { ForEach(choice.options) { o in Label { Text(o.title) } icon: { if let s = o.symbol { Image(systemName: s) } }.tag(Optional(o.id)) } }.pickerStyle(.inline).labelsHidden()
                } label: {
                    Token { HStack(spacing: 6) { Text(title); Image(systemName: "chevron.up.chevron.down").font(.system(.caption2, weight: .bold)).opacity(0.5) } }.contentShape(.rect)
                }
                #if os(macOS)
                .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden).fixedSize()
                #endif
                .accessibilityLabel(setting.title).accessibilityValue(title)
            }
        case .page:
            Button { go(SettingsStep(path: path + [setting.id])) } label: {
                OnwardRow(setting: setting, value: title)
            }
            .buttonStyle(PressStyle())
        }
    }

    private var segments: some View {
        Group {
            #if os(macOS)
            Segments(names: choice.options.map(\.title), chosen: chosen)
            #else
            Picker(setting.title, selection: chosen) { ForEach(choice.options) { Text($0.title).tag(Optional($0.id)) } }.pickerStyle(.segmented).labelsHidden().controlRow()
            #endif
        }
            .accessibilityElement(children: .contain).accessibilityLabel(setting.title)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { place = $0 }
    }
    /// At the largest text sizes the choices stand under each other, as large as the text asks.
    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture)
            ForEach(choice.options) { o in
                let on = choice.chosen() == o.id
                Button { chosen.wrappedValue = o.id } label: { Row(o.title) { Tick(on) }.padding(.leading, setting.symbol == nil ? 0 : Measure.symbol + 12) }
                    .buttonStyle(PressStyle()).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// The options of a long choice, each with what there is to know about it.
struct ChoicePage: View {
    let choice: Setting.Choice
    var body: some View {
        Card {
            ForEach(choice.options) { o in
                let on = choice.chosen() == o.id
                HStack(spacing: 0) {
                    Button { if !on { Haptic.tick.play(); move(.lively) { choice.choose(o.id) } } } label: {
                        Row(o.title, detail: o.detail, symbol: o.symbol, picture: o.picture) {
                            Tick(on)
                        }
                    }
                    .buttonStyle(PressStyle()).accessibilityAddTraits(on ? .isSelected : [])
                    if let preview = o.preview {
                        Button(action: preview) { Image(systemName: "play.fill").font(.system(.body)).foregroundStyle(Appearance.shared.tint).frame(width: 52, height: Measure.row) }
                            .buttonStyle(PressStyle()).accessibilityLabel("Preview \(o.title)")
                    }
                }
                .transformPreference(LineStart.self) { $0 = Row<EmptyView>.line(symbol: o.symbol != nil || o.picture != nil) }
            }
        }
    }
}

#if os(macOS)
/// All as wide as the widest, so no word is cut while there is room.
private struct Alike: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let ideal = subviews.map { $0.sizeThatFits(.unspecified) }, wide = (ideal.map(\.width).max() ?? 0) * CGFloat(subviews.count)
        return CGSize(width: min(wide, proposal.width ?? wide), height: ideal.map(\.height).max() ?? 0)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let each = b.width / CGFloat(max(subviews.count, 1))
        for (i, v) in subviews.enumerated() { v.place(at: CGPoint(x: b.minX + CGFloat(i) * each, y: b.minY), proposal: ProposedViewSize(width: each, height: b.height)) }
    }
}

/// The iPhone's round choices for the Mac, whose own are square. Click or drag: the thumb goes where the pointer is.
private struct Segments: View {
    let names: [String]
    @Binding var chosen: Int?
    @Namespace private var thumb
    @State private var width: CGFloat = 1
    /// Always lighter than what it slides on, in dark too.
    private static let thumbColour = Color(light: RGBA(0xFFFFFFFF), dark: RGBA(0xFFFFFF40))

    var body: some View {
        Alike {
            ForEach(names.indices, id: \.self) { i in
                // Always as wide as when it's chosen, so nothing moves but the thumb.
                Text(names[i]).font(.system(size: 13, weight: .semibold)).opacity(0).lineLimit(1)
                    .overlay { Text(names[i]).font(.system(size: 13, weight: chosen == i ? .semibold : .regular)).foregroundStyle(Color.ink).lineLimit(1).fixedSize() }
                    .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 24)
                    .background { if chosen == i { Capsule().fill(Self.thumbColour).shadow(color: .black.opacity(0.125), radius: 2, y: 1).matchedGeometryEffect(id: "thumb", in: thumb) } }
                    .contentShape(.rect).accessibilityElement().accessibilityLabel(names[i]).accessibilityAddTraits(chosen == i ? [.isButton, .isSelected] : .isButton).accessibilityAction { chosen = i }
            }
        }
        .padding(2).background(Color.pressed, in: .capsule).onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .gesture(DragGesture(minimumDistance: 0).onChanged { d in
            let i = min(max(Int(d.location.x / width * CGFloat(names.count)), 0), names.count - 1)
            if i != chosen { move(.quick) { chosen = i } }
        })
        .motion(.quick, value: chosen)
    }
}
#endif

/// An address in a line of words may break anywhere, and never with a hyphen that isn't in it.
func whole(_ text: String) -> String {
    text.split(separator: " ", omittingEmptySubsequences: false).map { word in
        // Longer than words are, or with a sign in it that words don't have.
        word.count > 32 || word.count > 8 && word.dropFirst().dropLast().contains(where: { ".@/:=_".contains($0) }) ? word.map(String.init).joined(separator: "\u{200B}") : String(word)
    }.joined(separator: " ")
}

// MARK: Amounts

private struct SliderRow: View {
    let title: String, detail: String?, slide: Setting.Slide
    @Environment(\.sought) private var sought
    var body: some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            HStack(alignment: .firstTextBaseline) { Marked(title, sought).type(.body).foregroundStyle(Color.ink); Spacer(); Value(slide.says(slide.value.wrappedValue)) }
            Group {
                if let step = slide.step { Slider(value: slide.value, in: slide.range, step: step) { Text(title) } } else { Slider(value: slide.value, in: slide.range) { Text(title) } }
            }
            .labelsHidden().tint(Appearance.shared.switched).accessibilityValue(slide.says(slide.value.wrappedValue))
            if let detail { Text(detail).type(.detail).foregroundStyle(Color.quiet) }
        }
        .padding(.horizontal, Measure.inset).padding(.vertical, 12)
        .onChange(of: slide.value.wrappedValue) { if slide.step != nil { Haptic.tick.play() } }
    }
}

private struct NumberRow: View {
    let setting: Setting, number: Setting.Number
    @State private var wrong: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, wide: true) { NumberToken(title: setting.title, number: number, wrong: $wrong) }
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: wrong)
    }
}

/// Typed where it stands. The old value stays as the hint until there is a new one.
/// A number outside the range isn't taken: the one there was stays, and the row says why.
private struct NumberToken: View {
    let title: String, number: Setting.Number
    @Binding var wrong: String?
    @OnReturn private var returned
    @State private var typed = ""
    @FocusState private var typing: Bool

    private var said: String? { number.value.wrappedValue.map { $0.formatted(.number.precision(.fractionLength(0...max(number.decimals, 0))).grouping(.never)) } }

    var body: some View {
        Token(on: false) {
            HStack(spacing: 4) {
                TextField(title, text: $typed, prompt: Text(said ?? (typing ? "0" : "Add")).foregroundStyle(Color.quiet)).textFieldStyle(.plain).labelsHidden().focused($typing).multilineTextAlignment(.trailing).fixedSize()
                    #if os(iOS)
                    .keyboardType(number.decimals > 0 ? .decimalPad : .numberPad)
                    #endif
                    .onSubmit { typing = false }
                if !number.unit.isEmpty, typing || said != nil { Text(number.unit).foregroundStyle(Color.quiet) }
            }
        }
        .contentShape(.capsule).onTapGesture { typing = true }
        .onAppear { typed = said ?? "" }
        .onChange(of: said) { if !typing { typed = said ?? "" } }
        .onChange(of: typing) {
            if typing { typed = ""; wrong = nil } else {
                if !typed.isEmpty { take() }
                typed = said ?? ""
            }
        }
        .motion(.quick, value: typed).motion(.quick, value: typing).onChange(of: returned) { typing = true }
        #if os(iOS)
        .toolbar { if typing { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { typing = false }.fontWeight(.semibold) } } }
        #endif
        .accessibilityLabel(title)
    }

    private func take() {
        if let n = try? Double(typed, format: .number), number.range.contains(n) { number.value.wrappedValue = n; Haptic.tick.play(); return }
        let (low, high) = (number.range.lowerBound.formatted(), number.range.upperBound.formatted())
        wrong = "\(typed) wasn’t saved. It has to be from \(low) to \(high)\(number.unit.isEmpty ? "" : " " + number.unit)."
        Haptic.no.play()
    }
}

// MARK: Words

private struct TextRow: View {
    let title: String, detail: String?, words: Setting.Words
    @OnReturn private var returned
    @State private var kept: String?
    @State private var working = false
    @State private var wrong: String?
    @FocusState private var typing: Bool

    private var changed: Bool { words.submit != nil && kept != nil && kept != words.value.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: Space.x8) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).type(.body).foregroundStyle(Color.ink)
                    // On the card like every value he can change.
                    field.textFieldStyle(.plain).labelsHidden().type(.body).foregroundStyle(Color.ink).tint(Appearance.shared.tint).focused($typing)
                        .padding(.horizontal, 14).padding(.vertical, 6).frame(maxWidth: .infinity, minHeight: Measure.token, alignment: .leading)
                        .background(Color.raised, in: .rect(cornerRadius: Measure.token / 2, style: .continuous))
                }
                if working { Working() } else if changed { Button { send() } label: { Token(on: true) { Text("Save") } }.buttonStyle(.plain).transition(.appear) }
            }
            .padding(.horizontal, Measure.inset).padding(.vertical, 12).frame(minHeight: Measure.row).contentShape(.rect).onTapGesture { typing = true }
            if let wrong { Wrong(wrong) } else if let detail { Text(detail).type(.detail).foregroundStyle(Color.quiet).padding(.horizontal, Measure.inset).padding(.bottom, 12) }
        }
        .onAppear { if kept == nil { kept = words.value.wrappedValue } }
        .onChange(of: words.value.wrappedValue) { wrong = nil }.onChange(of: returned) { typing = true }
        .motion(.quick, value: changed).motion(.quick, value: working).motion(.quick, value: wrong)
    }

    @ViewBuilder private var field: some View {
        let hint = Text(words.prompt).foregroundStyle(Color.quiet)
        switch words.kind {
        case .secret: SecureField(title, text: words.value, prompt: hint).onSubmit(send)
        case .lines: TextField(title, text: words.value, prompt: hint, axis: .vertical).lineLimit(3...12)
        case .plain: TextField(title, text: words.value, prompt: hint).onSubmit(send)
        case .address, .email, .code:
            TextField(title, text: words.value, prompt: hint).onSubmit(send).autocorrectionDisabled()
                .fontDesign(words.kind == .code ? .monospaced : .default)
                #if os(iOS)
                .textInputAutocapitalization(.never).keyboardType(words.kind == .email ? .emailAddress : words.kind == .address ? .URL : .asciiCapable)
                #endif
        }
    }

    private func send() {
        guard let submit = words.submit, changed, !working else { typing = false; return }
        let text = words.value.wrappedValue
        working = true
        Task {
            do { try await submit(text); kept = text; typing = false; Haptic.done.play() } catch { wrong = error.localizedDescription; Haptic.no.play() }
            working = false
        }
    }
}

private struct ListRows: View {
    let list: Setting.Strings
    @OnReturn private var returned
    @State private var adding = ""
    @State private var refused: String?
    @State private var going: String?
    @FocusState private var typing: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(list.items.wrappedValue, id: \.self) { item in
                let about = list.about?(item)
                VStack(alignment: .leading, spacing: 0) {
                    Row(about?.name ?? item, detail: about?.detail, picture: about?.picture) {
                        if let word = list.removes {
                            Button { go(item) } label: { Token { Text(word) } }.buttonStyle(.plain)
                        } else {
                            Button { go(item) } label: { Image(systemName: "minus.circle.fill").font(.system(.title3)).symbolRenderingMode(.hierarchical).foregroundStyle(Color.quiet).frame(width: 44, height: 36).contentShape(.rect) }
                                .buttonStyle(.plain).padding(.trailing, -12)
                        }
                    }
                    // Its end tells two addresses of one site apart.
                    .lineLimit(1).truncationMode(.middle).accessibilityElement(children: .combine).accessibilityAction(named: list.removes ?? "Remove") { go(item) }
                    if let problem = about?.problem { Wrong(problem) }
                }
                .overlay(alignment: .bottom) { if list.prompt != nil || item != list.items.wrappedValue.last { Hairline().padding(.horizontal, Measure.inset) } }
                .transition(.unfold)
                .asks(Binding { going == item } set: { if !$0 { going = nil } }, list.asks?(item)) { remove(item) }
            }
            if let hint = list.prompt, list.pick != nil {
                Button(action: choose) { Row(hint, detail: nil, symbol: nil, picture: nil, colour: Appearance.shared.acting) { Image(systemName: "plus").font(.system(.body, weight: .semibold)).foregroundStyle(Appearance.shared.acting) } }.buttonStyle(PressStyle())
            } else if let hint = list.prompt { HStack(spacing: 12) {
                TextField(hint, text: $adding, prompt: Text(hint).foregroundStyle(Color.quiet)).textFieldStyle(.plain).labelsHidden().type(.body).autocorrectionDisabled().focused($typing).onSubmit(add)
                    #if os(iOS)
                    .textInputAutocapitalization(.never).keyboardType(list.kind == .address ? .URL : list.kind == .email ? .emailAddress : .default)
                    #endif
                Button(action: add) { Image(systemName: "plus").font(.system(.body, weight: .semibold)).foregroundStyle(adding.isEmpty ? Color.faint : Appearance.shared.tint).frame(width: 44, height: 36).contentShape(.rect) }
                    .buttonStyle(.plain).accessibilityLabel(hint).padding(.trailing, -12)
            }
            .padding(.horizontal, Measure.inset).frame(minHeight: Measure.row).contentShape(.rect).onTapGesture { typing = true } }
            if let refused { Wrong(refused) }
        }
        .motion(.quick, value: refused).onChange(of: adding) { refused = nil }.onChange(of: returned) { if list.pick != nil { choose() } else { typing = list.prompt != nil } }
    }

    private func choose() { guard let pick = list.pick else { return }; Task { let new = await pick(); move(.move) { list.items.wrappedValue += new.filter { !list.items.wrappedValue.contains($0) } } } }
    private func add() {
        let text = adding.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { typing = true; return }
        let kept: String
        do { guard let clean = try list.clean(text) else { refused = "“\(text)” can’t be added"; Haptic.no.play(); return }; kept = clean } catch { refused = error.localizedDescription; Haptic.no.play(); return }
        if !list.items.wrappedValue.contains(kept) { move(.move) { list.items.wrappedValue.append(kept) } }
        adding = ""; Haptic.tick.play()
    }
    private func go(_ item: String) { if list.asks != nil { going = item } else { remove(item) } }
    private func remove(_ item: String) { move(.move) { list.items.wrappedValue.removeAll { $0 == item } } }
}

// MARK: Pictures

struct ColourRow: View {
    let title: String, named: Bool, hex: Binding<String>, choices: [String], custom: Bool, standard: String?
    @Namespace private var ring
    #if os(macOS)
    private static let pointer = true
    #else
    private static let pointer = false
    #endif
    /// The app's own colour comes first, so it can always be had back; or in the place of one that looks the same.
    private var all: [String] { Self.all(choices, standard: standard) }
    static func all(_ choices: [String], standard: String?) -> [String] {
        guard let standard, !choices.contains(standard), let own = RGBA(hex: standard) else { return choices }
        let near = choices.firstIndex { c in RGBA(hex: c).map { abs($0.red - own.red) + abs($0.green - own.green) + abs($0.blue - own.blue) < 0.1875 } ?? false }
        guard let near else { return [standard] + choices }
        var all = choices; all[near] = standard; return all
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x8) {
            if named { Text(title).type(.body).foregroundStyle(Color.ink) }
            // By themselves they stand spread over the whole card, the first and last at its margins.
            let row = named || Self.pointer ? AnyLayout(Flow(spacing: 4)) : AnyLayout(Spread())
            row {
                ForEach(all, id: \.self) { swatch($0) }
                if custom {
                    ColorPicker("Another colour", selection: Binding { Color(RGBA(hex: hex.wrappedValue) ?? .black) } set: { c in move(.quick) { hex.wrappedValue = c.hex } }, supportsOpacity: false)
                        .labelsHidden()
                        #if os(macOS)
                        // The Mac's well is a long capsule: under a round one like the others it still opens the colours.
                        .opacity(0.015625).frame(width: 40, height: 40).clipped()
                        .background { Circle().strokeBorder(AngularGradient(colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red], center: .center), lineWidth: 4).background { Circle().fill(all.contains(hex.wrappedValue) ? Color.raised : Color(RGBA(hex: hex.wrappedValue) ?? .black)).padding(5) }.padding(6).allowsHitTesting(false) }
                        #endif
                        .frame(width: 40, height: 40).overlay { if !all.contains(hex.wrappedValue) { mark } }
                }
            }
            .padding(.horizontal, -6)
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, Measure.inset).padding(.vertical, 12)
        .accessibilityElement(children: .contain).accessibilityLabel(title)
    }

    private func swatch(_ c: String) -> some View {
        let on = hex.wrappedValue == c
        return Button { Haptic.tick.play(); move(.lively) { hex.wrappedValue = c } } label: {
            Circle().fill(Appearance.swatch(c)).padding(6).frame(width: 40, height: 40).overlay { if on { mark } }.contentShape(.rect)
        }
        .buttonStyle(.plain).accessibilityLabel("\(title), \(Appearance.name(c).lowercased())").accessibilityAddTraits(on ? .isSelected : []).accessibilityIdentifier("accent.\(c)")
    }
    private var mark: some View { Circle().inset(by: 2).stroke(Color.ink, lineWidth: 2).matchedGeometryEffect(id: "ring", in: ring) }
}

/// Even gaps from edge to edge, one row whatever the width.
private struct Spread: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        return CGSize(width: proposal.width ?? sizes.reduce(0) { $0 + $1.width }, height: sizes.map(\.height).max() ?? 0)
    }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let first = subviews.first else { return }
        let w = first.sizeThatFits(.unspecified).width, step = subviews.count > 1 ? (b.width - w) / CGFloat(subviews.count - 1) : 0
        for (i, v) in subviews.enumerated() { v.place(at: CGPoint(x: b.minX + w / 2 + step * CGFloat(i), y: b.midY), anchor: .center, proposal: .unspecified) }
    }
}

/// One after another, on as many lines as it takes.
struct Flow: Layout {
    var spacing: CGFloat = 8
    private func lines(_ width: CGFloat, _ views: Subviews) -> (CGSize, [CGPoint]) {
        var at = CGPoint.zero, tall: CGFloat = 0, wide: CGFloat = 0, places: [CGPoint] = []
        for v in views {
            let s = v.sizeThatFits(.unspecified)
            if at.x > 0, at.x + s.width > width { at = CGPoint(x: 0, y: at.y + tall + spacing); tall = 0 }
            places.append(at); at.x += s.width + spacing; tall = max(tall, s.height); wide = max(wide, at.x - spacing)
        }
        return (CGSize(width: wide, height: at.y + tall), places)
    }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { lines(proposal.width ?? .infinity, subviews).0 }
    func placeSubviews(in b: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, lines(b.width, subviews).1) { v.place(at: CGPoint(x: b.minX + p.x, y: b.minY + p.y), proposal: .unspecified) }
    }
}

/// A picture he picks: what stands there now, another one, and the way back to the standard one.
private struct PictureRow: View {
    let setting: Setting, picture: Setting.Picked
    @OnReturn private var returned
    @State private var item: PhotosPickerItem?
    @State private var opens = false
    @State private var working = false
    @State private var over = false
    @State private var wrong: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                #if os(iOS)
                PhotosPicker(selection: $item, matching: .images) { label }.buttonStyle(PressStyle())
                #else
                Button { opens = true } label: { label }.buttonStyle(PressStyle()).fileImporter(isPresented: $opens, allowedContentTypes: [.image]) { if case .success(let url) = $0 { take(url) } }
                #endif
            }
            if !picture.standard { Button { move(.quick) { picture.reset() }; Haptic.tick.play() } label: { Row("Use the standard one", detail: nil, symbol: nil, picture: nil, colour: Appearance.shared.acting) {} }.buttonStyle(PressStyle()).overlay(alignment: .top) { Hairline().padding(.horizontal, Measure.inset) }.transition(.unfold) }
            if let wrong { Wrong(wrong) }
        }
        .background { if over { Color.pressed } }.motion(.touch, value: over).motion(.quick, value: wrong).motion(.move, value: picture.standard).onChange(of: returned) { opens = true }
        .dropDestination(for: Data.self) { items, _ in if let d = items.first { keep { d } }; return !items.isEmpty } isTargeted: { over = $0 }
        .onChange(of: item) { if let item { keep { try await item.loadTransferable(type: Data.self) }; self.item = nil } }
    }
    private var label: some View {
        Row(setting.title, detail: setting.detail, symbol: setting.symbol) {
            ZStack { if let now = picture.now { now.resizable().scaledToFill() } else { Color.raised; Image(systemName: "photo").foregroundStyle(Color.quiet) }; if working { Color.card.opacity(0.75); Working() } }
                .frame(width: 64, height: 40).clipShape(.rect(cornerRadius: 10, style: .continuous))
        }
    }
    private func take(_ url: URL) { keep { let mine = url.startAccessingSecurityScopedResource(); defer { if mine { url.stopAccessingSecurityScopedResource() } }; return try Data(contentsOf: url) } }
    private func keep(_ data: @escaping () async throws -> Data?) {
        working = true; wrong = nil
        Task { do { if let d = try await data() { try await picture.pick(d); Haptic.done.play() } } catch { wrong = error.localizedDescription; Haptic.no.play() }; working = false }
    }
}

private struct IconRow: View {
    let icons: [AppIcon]
    @Namespace private var ring
    #if os(iOS)
    @State private var chosen = UIApplication.shared.alternateIconName
    #else
    @State private var chosen: String?
    #endif

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 72, maximum: 96), spacing: Space.x8)], spacing: 12) {
            ForEach(icons) { icon in
                let on = icon.id == chosen
                Button { choose(icon.id) } label: {
                    VStack(spacing: 6) {
                        icon.picture.resizable().scaledToFit().frame(width: 60, height: 60).clipShape(.rect(cornerRadius: 14, style: .continuous)).padding(4)
                            .overlay { if on { RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.ink, lineWidth: 2).matchedGeometryEffect(id: "ring", in: ring) } }
                        Text(icon.title).type(.note).foregroundStyle(on ? Color.ink : .quiet).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity).contentShape(.rect)
                }
                .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(.horizontal, 12).padding(.vertical, Measure.inset)
    }

    private func choose(_ id: String?) {
        #if os(iOS)
        guard id != chosen, UIApplication.shared.supportsAlternateIcons else { return }
        let was = chosen
        Haptic.tick.play(); move(.lively) { chosen = id }
        UIApplication.shared.setAlternateIconName(id) { error in if error != nil { Task { @MainActor in move(.lively) { chosen = was } } } }
        #endif
    }
}

// MARK: Actions

private struct ActionRow: View {
    let setting: Setting, red: Bool, value: String?, run: () async throws -> Void
    @OnReturn private var returned
    @State private var working = false
    @State private var done = false
    @State private var asks = false
    @State private var wrong: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: press) { 
                // In the app's colour, unless that could be taken for red: this one does something.
                Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, colour: red ? .bad : Appearance.shared.acting) {
                    ZStack(alignment: .trailing) {
                        if working { Working() } else if done { Image(systemName: "checkmark").font(.system(.body, weight: .bold)).foregroundStyle(Color.good).transition(.appear) } else if let value { Value(value).transition(.opacity) }
                    }
                }
            }
            .buttonStyle(PressStyle()).disabled(working)
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: working).motion(.lively, value: done).motion(.quick, value: wrong).onChange(of: returned) { press() }
        .asks($asks, setting.asks) { go() }
    }

    private func press() { guard !working else { return }; if setting.asks != nil { asks = true } else { go() } }
    private func go() {
        working = true; wrong = nil
        Task {
            do { try await run(); working = false; done = true; Haptic.done.play(); try? await Task.sleep(for: .seconds(1)); done = false }
            // He called it off himself: neither done nor wrong.
            catch is CancellationError { working = false } catch { working = false; wrong = error.localizedDescription; Haptic.no.play() }
        }
    }
}

/// One shape for every question: at the bottom, near his thumb, the whole width, one sentence, the button and a way out.
private struct Asks: ViewModifier {
    @Binding var shown: Bool
    let question: Setting.Question?, yes: () -> Void
    @State private var words: CGFloat = 64
    @State private var buttons: CGFloat = 148
    #if os(iOS)
    private static var below: CGFloat { UIDevice.current.userInterfaceIdiom == .pad ? Space.x16 : 0 }
    #endif

    func body(content: Content) -> some View {
        content.sheet(isPresented: $shown) {
            VStack(spacing: 0) {
                // The words give way when the text is large, and scroll; the buttons are always there to press.
                ScrollView {
                    VStack(spacing: Space.x8) {
                        Text(question?.title ?? "").type(.heading).foregroundStyle(Color.ink).accessibilityAddTraits(.isHeader)
                        if let m = question?.message { Text(m).type(.detail).foregroundStyle(Color.quiet) }
                    }
                    .frame(maxWidth: .infinity).fixedSize(horizontal: false, vertical: true).onGeometryChange(for: CGFloat.self) { $0.size.height } action: { words = $0 }
                }
                .scrollBounceBehavior(.basedOnSize).frame(maxHeight: words)
                VStack(spacing: Space.x8) {
                    if let first = question?.first { Press(first) { shown = false; question?.instead() }.accessibilityIdentifier("first") }
                    Press(question?.yes ?? "Yes", question?.first != nil ? .red : question?.red == false ? .main : .danger) { shown = false; yes() }.accessibilityIdentifier("yes")
                    if question?.told != true { Press("Cancel", .quiet) { shown = false }.accessibilityIdentifier("cancel") }
                }
                .padding(.top, 24).fixedSize(horizontal: false, vertical: true).onGeometryChange(for: CGFloat.self) { $0.size.height } action: { buttons = $0 }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, Measure.edge).padding(.top, 28)
            #if os(macOS)
            .padding(.bottom, Space.x16).frame(width: 320)
            #else
            // An iPad has no bar below that keeps the last button off the edge.
            .padding(.bottom, Self.below).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .presentationDetents([.height(28 + words + buttons + Self.below)]).presentationDragIndicator(.hidden).presentationBackground(Color.sheet)
            #endif
        }
    }
}

/// Asks about one thing: a book, a shelf. It keeps its words while the panel goes, when the thing is already nil.
private struct AsksOf<T>: ViewModifier {
    @Binding var item: T?
    let question: (T) -> Setting.Question, yes: (T) -> Void
    @State private var last: T?
    func body(content: Content) -> some View {
        let now = item ?? last
        content.modifier(Asks(shown: Binding { item != nil } set: { if !$0 { item = nil } }, question: now.map(question), yes: { if let now { yes(now) } }))
            .onChange(of: item.map { question($0).title }, initial: true) { if let item { last = item } }
    }
}

/// How far, as a line in the app's colour.
public struct Bar: View {
    let done: Double
    public init(_ done: Double) { self.done = done }
    public var body: some View {
        GeometryReader { g in Capsule().fill(Color.pressed).overlay(alignment: .leading) { Capsule().fill(Appearance.shared.tint).frame(width: max(g.size.height, g.size.width * min(max(done, 0), 1))) } }
            .frame(height: 4).motion(.move, value: done).accessibilityElement().accessibilityValue(done.formatted(.percent.precision(.fractionLength(0))))
    }
}

public extension View {
    /// The question before something that can't be undone, at the row that asks it.
    func asks(_ shown: Binding<Bool>, _ q: Setting.Question?, yes: @escaping () -> Void) -> some View { modifier(Asks(shown: shown, question: q, yes: yes)) }

    /// The same about one thing: `.asks($removing) { Setting.Question("Remove “\($0.title)”?", yes: "Remove") } yes: { remove($0) }`.
    func asks<T>(_ item: Binding<T?>, _ q: @escaping (T) -> Setting.Question, yes: @escaping (T) -> Void) -> some View { modifier(AsksOf(item: item, question: q, yes: yes)) }

    /// Something went wrong and has to be read: the same panel with one button. What can wait goes through `Passing.say`.
    func tells(_ problem: Binding<String?>, title: String = "That didn’t work") -> some View { tells(problem) { (title, $0) } }
    func tells<T>(_ problem: Binding<T?>, _ says: @escaping (T) -> (title: String, message: String?)) -> some View {
        asks(problem) { let s = says($0); var q = Setting.Question(s.title, s.message, yes: "OK", red: false); q.told = true; return q } yes: { _ in }
    }
}

/// Copies, and says so in its place.
private struct CopyRow: View {
    let setting: Setting, text: String
    @OnReturn private var returned
    @State private var copied = false
    private func copy() { Clipboard.copy(text); Haptic.done.play(); copied = true; Task { try? await Task.sleep(for: .seconds(1)); copied = false } }
    var body: some View {
        Button(action: copy) {
            Row(setting.title, detail: setting.detail, symbol: setting.symbol) { Image(systemName: copied ? "checkmark" : "square.on.square").contentTransition(.symbolEffect(.replace)).foregroundStyle(copied ? Color.good : .quiet) }
        }
        .buttonStyle(PressStyle()).accessibilityHint("Copies it").onChange(of: returned) { copy() }
    }
}

extension Appearance {
    /// For the name of an action. A pink or red app's would be taken for an error or for something that deletes: there it's ink.
    var acting: Color {
        guard let c = RGBA(hex: accent), accent != Self.standard else { return .ink }
        let top = max(c.red, c.green, c.blue), low = min(c.red, c.green, c.blue)
        guard top - low > 0.25, top == c.red else { return tint }
        let hue = (c.green - c.blue) / (top - low) * 60
        return hue > -45 && hue < 25 ? .ink : tint
    }
    /// For a switch or a slider: its thumb is white, so white can't be the track.
    var switched: Color { 
        guard accent != Self.standard, let c = RGBA(hex: accent) else { return Color(light: RGBA(0x1D1D1FFF), dark: RGBA(0x7C7C86FF)) }
        return Color(c.readable(on: .white, 2))
    }
    static func swatch(_ hex: String) -> Color { hex == standard ? Color(light: .black, dark: .white) : Color(RGBA(hex: hex) ?? .black) }
    static func name(_ hex: String) -> String { Accents.all.first { $0.hex == hex }?.name ?? "Colour \(hex)" }
}

/// A card that is one button: it darkens as rows do.
public struct CardPress: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.overlay { RoundedRectangle(cornerRadius: Measure.card, style: .continuous).fill(Color.pressed).opacity(configuration.isPressed ? 1 : 0).allowsHitTesting(false) }
            .animation(configuration.isPressed ? nil : Motion.quick.animation, value: configuration.isPressed)
    }
}

package enum Clipboard {
    package static func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}
