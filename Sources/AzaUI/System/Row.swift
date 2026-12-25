import SwiftUI

/// A row: a symbol or picture, a name, a line under it, and what stands at the end. Every list, card and menu page is made
/// of these. At the largest text sizes a wide end (`wide`: a value, a menu) goes under the name, so neither is cut.
public struct Row<End: View>: View {
    let title: String, detail: String?, symbol: String?, picture: Image?, colour: Color, wide: Bool, end: End
    @Environment(\.dynamicTypeSize) private var text
    @Environment(\.sought) private var sought

    public init(_ title: String, detail: String? = nil, symbol: String? = nil, picture: Image? = nil, red: Bool = false, wide: Bool = false, @ViewBuilder end: () -> End = { EmptyView() }) {
        self.init(title, detail: detail, symbol: symbol, picture: picture, colour: red ? .bad : .ink, wide: wide, end: end)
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
                    Text(Marked.text(title, sought)).type(.body).foregroundStyle(colour)
                    if let detail { Text(Marked.text(detail, sought)).type(.detail).foregroundStyle(Color.quiet) }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                end
            }
        }
        .padding(.horizontal, Measure.inset).padding(.vertical, 10).frame(minHeight: Measure.row).contentShape(.rect)
    }

    private var icon: some View { RowIcon(symbol: symbol, picture: picture, colour: colour) }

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

/// The letters that were searched for, on the one yellow every app has.
public enum Marked {
    public static func text(_ s: String, _ query: String) -> AttributedString {
        var out = AttributedString(s)
        for word in query.split(separator: " ") {
            var from = s.startIndex
            while let r = s.range(of: word, options: [.caseInsensitive, .diacriticInsensitive], range: from..<s.endIndex) {
                // Where a word starts: "so" is in "song", not in "also".
                if r.lowerBound == s.startIndex || !s[s.index(before: r.lowerBound)].isLetter, let there = Range(r, in: out) { out[there].backgroundColor = Color.found }
                from = r.upperBound
            }
        }
        return out
    }
}

/// There is a page behind this row.
struct Onward: View { var body: some View { Image(systemName: "chevron.forward").font(.system(.footnote, weight: .semibold)).foregroundStyle(Color.faint).accessibilityHidden(true) } }

/// A row with a page behind it and what's chosen there. At the largest text sizes that goes under the name.
private struct OnwardRow: View {
    let setting: Setting, value: String?
    @Environment(\.dynamicTypeSize) private var text
    var body: some View {
        let under = text.isAccessibilitySize && value != nil
        Row(setting.title, detail: under ? value : setting.detail, symbol: setting.symbol, picture: setting.picture) { HStack(spacing: Space.x8) { if !under, let value { Value(value) }; Onward() } }
    }
}

/// A value beside a name that can't be changed here.
struct Value: View {
    let text: String, colour: Color
    init(_ text: String, _ colour: Color = .quiet) { self.text = text; self.colour = colour }
    var body: some View { Text(text).type(.body).foregroundStyle(colour).monospacedDigit().lineLimit(1).truncationMode(.middle).contentTransition(.numericText()) }
}

/// Something is under way. It takes the place of what was there and moves nothing.
struct Working: View { var body: some View { ProgressView().controlSize(.small).tint(Color.quiet).transition(.appear) } }

/// One setting, drawn.
struct SettingRow: View {
    let setting: Setting, path: [String]
    init(setting: Setting, path: [String], symbols: Bool) { self.path = path; self.setting = symbols ? setting : setting.symbol(nil) }
    @Environment(\.sought) private var sought

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            control
            if let problem = setting.problem { Wrong(problem) }
        }
        .disabled(!setting.enabled).opacity(setting.enabled ? 1 : 0.4375)
        .motion(.quick, value: setting.problem).motion(.quick, value: setting.enabled)
        .accessibilityElement(children: .contain).accessibilityIdentifier("setting." + setting.id)
    }

    /// Whether the name starts after a symbol.
    static func inset(_ s: Setting, _ symbols: Bool) -> CGFloat { Row<EmptyView>.line(symbol: symbols && s.symbol != nil || s.picture != nil) }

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
        case .number(let n): row(wide: true) { NumberToken(title: setting.title, number: n) }
        case .text(let w): led { TextRow(title: setting.title, detail: setting.detail, words: w) }
        case .shortcut(let keys):
            #if os(macOS)
            row(wide: true) { ShortcutToken(title: setting.title, keys: keys) }
            #else
            EmptyView()
            #endif
        case .colour(let hex, let choices, let custom, let standard, let named): led { ColourRow(title: setting.title, named: named, hex: hex, choices: choices, custom: custom, standard: standard) }
        case .icon(let icons): IconRow(icons: icons)
        case .list(let l): ListRows(list: l)
        case .page(let value, _), .ownPage(let value, _):
            NavigationLink(value: SettingsStep(path: path + [setting.id])) { OnwardRow(setting: setting, value: value) }.buttonStyle(PressStyle())
        case .link(let url):
            Link(destination: url) { row { Image(systemName: "arrow.up.forward").font(.system(.footnote, weight: .semibold)).foregroundStyle(Color.faint) } }.buttonStyle(PressStyle())
        case .action(let red, let value, let run): ActionRow(setting: setting, red: red, value: value, run: run)
        case .status(let value, let tone): row(wide: value.count > 12) { Standing(value: value, tone: tone) }.accessibilityElement(children: .combine)
        case .progress(let done, let note):
            led { VStack(alignment: .leading, spacing: 6) {
                HStack { Text(Marked.text(setting.title, sought)).type(.body).foregroundStyle(Color.ink); Spacer(); if let done { Value(done.formatted(.percent.precision(.fractionLength(0)))) } }
                ProgressView(value: done).progressViewStyle(.linear).tint(Appearance.shared.tint).motion(.move, value: done)
                if let note { Text(note).type(.note).foregroundStyle(Color.quiet).monospacedDigit() }
            }
            .padding(.horizontal, Measure.inset).padding(.vertical, 12).accessibilityElement(children: .combine) }
        case .own(_, let view): view
        }
    }
}

/// What's wrong, under what it's about.
struct Wrong: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).type(.detail).foregroundStyle(Color.bad).fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, Measure.inset).padding(.bottom, 12).transition(.unfold)
    }
}

private struct Standing: View {
    let value: String, tone: Setting.Tone
    private var colour: Color { switch tone { case .good: .good; case .warn: .warn; case .bad: .bad; default: .quiet } }
    var body: some View {
        HStack(spacing: Space.x8) {
            if !value.isEmpty { Value(value, colour) }
            ZStack {
                switch tone {
                case .working: Working()
                case .done: Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.good).transition(.appear)
                case .todo: Image(systemName: "circle").foregroundStyle(Color.faint).transition(.opacity)
                default: EmptyView()
                }
            }
            .font(.system(.title3))
        }
        .motion(.lively, value: tone)
    }
}

/// A switch whose keeper can say no.
private struct AskedRow: View {
    let setting: Setting, on: Bool, set: (Bool) async throws -> Void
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
        .motion(.quick, value: wrong).motion(.quick, value: want).onChange(of: on) { want = nil }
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

    private var style: Setting.ChoiceStyle {
        guard choice.style == .automatic else { return choice.style }
        let letters = choice.options.reduce(0) { $0 + $1.title.count }
        if choice.options.contains(where: { $0.preview != nil || $0.detail != nil || $0.picture != nil }) || choice.options.count > 8 { return .page }
        return choice.options.count <= 3 && letters <= 28 ? .inline : .menu
    }
    private var chosen: Binding<Int?> { Binding(get: choice.chosen) { i in if let i, i != choice.chosen() { Haptic.tick.play(); move(.quick) { choice.choose(i) } } } }
    private var title: String { choice.chosen().map { choice.options[$0].title } ?? "Choose" }

    var body: some View {
        switch style {
        case .automatic, .inline:
            ViewThatFits(in: .horizontal) {
                Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, wide: true) { segments.fixedSize() }
                VStack(alignment: .leading, spacing: 0) {
                    Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture)
                    segments.padding(.horizontal, Measure.inset).padding(.bottom, 14)
                }
            }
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
            NavigationLink(value: SettingsStep(path: path + [setting.id])) {
                OnwardRow(setting: setting, value: title)
            }
            .buttonStyle(PressStyle())
        }
    }

    private var segments: some View {
        Picker(setting.title, selection: chosen) { ForEach(choice.options) { Text($0.title).tag(Optional($0.id)) } }
            .pickerStyle(.segmented).labelsHidden().controlRow()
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
                            Image(systemName: "checkmark").font(.system(.body, weight: .bold)).foregroundStyle(Appearance.shared.tint).scaleEffect(on ? 1 : 0.5).opacity(on ? 1 : 0)
                        }
                    }
                    .buttonStyle(PressStyle()).accessibilityAddTraits(on ? .isSelected : [])
                    if let preview = o.preview {
                        Button(action: preview) { Image(systemName: "play.fill").font(.system(.body)).foregroundStyle(Appearance.shared.tint).frame(width: 52, height: Measure.row) }
                            .buttonStyle(PressStyle()).accessibilityLabel("Preview \(o.title)")
                    }
                }
                .containerValue(\.lineInset, Row<EmptyView>.line(symbol: o.symbol != nil || o.picture != nil))
            }
        }
    }
}

// MARK: Amounts

private struct SliderRow: View {
    let title: String, detail: String?, slide: Setting.Slide
    @Environment(\.sought) private var sought
    var body: some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            HStack(alignment: .firstTextBaseline) { Text(Marked.text(title, sought)).type(.body).foregroundStyle(Color.ink); Spacer(); Value(slide.says(slide.value.wrappedValue)) }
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

/// Typed where it stands. The old value stays as the hint until there is a new one.
private struct NumberToken: View {
    let title: String, number: Setting.Number
    @State private var typed = ""
    @FocusState private var typing: Bool

    private var said: String? { number.value.wrappedValue.map { $0.formatted(.number.precision(.fractionLength(0...max(number.decimals, 0))).grouping(.never)) } }

    var body: some View {
        Token(on: false) {
            HStack(spacing: 4) {
                TextField(title, text: $typed, prompt: Text(said ?? "Add").foregroundStyle(Color.quiet)).textFieldStyle(.plain).labelsHidden().focused($typing).multilineTextAlignment(.trailing).fixedSize()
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
            if typing { typed = "" } else {
                if let n = try? Double(typed, format: .number) { number.value.wrappedValue = min(max(n, number.range.lowerBound), number.range.upperBound); Haptic.tick.play() }
                typed = said ?? ""
            }
        }
        .motion(.quick, value: typed).motion(.quick, value: typing)
        #if os(iOS)
        .toolbar { if typing { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { typing = false }.fontWeight(.semibold) } } }
        #endif
        .accessibilityLabel(title)
    }
}

// MARK: Words

private struct TextRow: View {
    let title: String, detail: String?, words: Setting.Words
    @State private var kept: String?
    @State private var working = false
    @State private var wrong: String?
    @FocusState private var typing: Bool

    private var changed: Bool { words.submit != nil && kept != nil && kept != words.value.wrappedValue }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).type(.note).foregroundStyle(Color.quiet)
                    field.textFieldStyle(.plain).labelsHidden().type(.body).foregroundStyle(Color.ink).tint(Appearance.shared.tint).focused($typing)
                }
                if working { Working() } else if changed { Button { send() } label: { Token(on: true) { Text("Save") } }.buttonStyle(.plain).transition(.appear) }
            }
            .padding(.horizontal, Measure.inset).padding(.vertical, 9).frame(minHeight: Measure.row).contentShape(.rect).onTapGesture { typing = true }
            if let wrong { Wrong(wrong) } else if let detail { Text(detail).type(.detail).foregroundStyle(Color.quiet).padding(.horizontal, Measure.inset).padding(.bottom, 12) }
        }
        .onAppear { if kept == nil { kept = words.value.wrappedValue } }
        .onChange(of: words.value.wrappedValue) { wrong = nil }
        .motion(.quick, value: changed).motion(.quick, value: working).motion(.quick, value: wrong)
    }

    @ViewBuilder private var field: some View {
        let hint = Text(words.prompt).foregroundStyle(Color.faint)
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
    @State private var adding = ""
    @State private var refused = false
    @State private var going: String?
    @FocusState private var typing: Bool

    var body: some View {
        VStack(spacing: 0) {
            ForEach(list.items.wrappedValue, id: \.self) { item in
                Row(item, picture: list.picture?(item)) {
                    Button { if list.asks != nil { going = item } else { remove(item) } } label: { Image(systemName: "minus.circle.fill").font(.system(.title3)).symbolRenderingMode(.hierarchical).foregroundStyle(Color.quiet).frame(width: 44, height: 36).contentShape(.rect) }
                        .buttonStyle(.plain).accessibilityLabel("Remove \(item)").padding(.trailing, -12)
                }
                .overlay(alignment: .bottom) { Hairline().padding(.horizontal, Measure.inset) }
                .transition(.unfold)
                .asks(Binding { going == item } set: { if !$0 { going = nil } }, list.asks?(item)) { remove(item) }
            }
            HStack(spacing: 12) {
                TextField(list.prompt, text: $adding, prompt: Text(list.prompt).foregroundStyle(Color.quiet)).textFieldStyle(.plain).labelsHidden().type(.body).autocorrectionDisabled().focused($typing).onSubmit(add)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                Button(action: add) { Image(systemName: "plus").font(.system(.body, weight: .semibold)).foregroundStyle(adding.isEmpty ? Color.faint : Appearance.shared.tint).frame(width: 44, height: 36).contentShape(.rect) }
                    .buttonStyle(.plain).accessibilityLabel(list.prompt).padding(.trailing, -12)
            }
            .padding(.horizontal, Measure.inset).frame(minHeight: Measure.row).contentShape(.rect).onTapGesture { typing = true }
            if refused { Wrong("“\(adding)” can’t be added") }
        }
        .motion(.quick, value: refused).onChange(of: adding) { refused = false }
    }

    private func add() {
        let text = adding.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { typing = true; return }
        guard let kept = list.clean(text) else { refused = true; Haptic.no.play(); return }
        if !list.items.wrappedValue.contains(kept) { move(.move) { list.items.wrappedValue.append(kept) } }
        adding = ""; Haptic.tick.play()
    }
    private func remove(_ item: String) { move(.move) { list.items.wrappedValue.removeAll { $0 == item } } }
}

// MARK: Pictures

private struct ColourRow: View {
    let title: String, named: Bool, hex: Binding<String>, choices: [String], custom: Bool, standard: String?
    @Namespace private var ring
    private var all: [String] { (standard.map { choices.contains($0) ? [] : [$0] } ?? []) + choices }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x8) {
            if named { Text(title).type(.body).foregroundStyle(Color.ink) }
            // By themselves they stand spread over the whole card, the first and last at its margins.
            let row = named ? AnyLayout(Flow(spacing: 4)) : AnyLayout(Spread())
            row {
                ForEach(all, id: \.self) { swatch($0) }
                if custom {
                    ColorPicker("Another colour", selection: Binding { Color(RGBA(hex: hex.wrappedValue) ?? .black) } set: { c in move(.quick) { hex.wrappedValue = c.hex } }, supportsOpacity: false)
                        .labelsHidden().frame(width: 40, height: 40).overlay { if !all.contains(hex.wrappedValue) { mark } }
                }
            }
            .padding(.horizontal, -6)
        }
        .padding(.horizontal, Measure.inset).padding(.vertical, 12)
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
    @State private var working = false
    @State private var done = false
    @State private var asks = false
    @State private var wrong: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { if setting.asks != nil { asks = true } else { go() } } label: {
                // In the app's colour, as far as it reads: this one does something.
                Row(setting.title, detail: setting.detail, symbol: setting.symbol, picture: setting.picture, colour: red ? .bad : Appearance.shared.tint) {
                    ZStack(alignment: .trailing) {
                        if working { Working() } else if done { Image(systemName: "checkmark").font(.system(.body, weight: .bold)).foregroundStyle(Color.good).transition(.appear) } else if let value { Value(value).transition(.opacity) }
                    }
                }
            }
            .buttonStyle(PressStyle()).disabled(working)
            if let wrong { Wrong(wrong) }
        }
        .motion(.quick, value: working).motion(.lively, value: done).motion(.quick, value: wrong)
        .asks($asks, setting.asks) { go() }
    }

    private func go() {
        working = true; wrong = nil
        Task {
            do { try await run(); working = false; done = true; Haptic.done.play(); try? await Task.sleep(for: .seconds(1)); done = false } catch { working = false; wrong = error.localizedDescription; Haptic.no.play() }
        }
    }
}

extension View {
    /// The question before something that can't be undone, at the row that asks it.
    func asks(_ shown: Binding<Bool>, _ q: Setting.Question?, yes: @escaping () -> Void) -> some View {
        confirmationDialog(q?.title ?? "", isPresented: shown, titleVisibility: .visible) {
            Button(q?.yes ?? "Yes", role: .destructive, action: yes)
            Button("Cancel", role: .cancel) {}
        } message: { if let m = q?.message { Text(m) } }
    }
}

#if os(macOS)
/// Click, then press the keys. ⎋ leaves it as it was, ⌫ takes it away.
private struct ShortcutToken: View {
    let title: String
    @Binding var keys: KeyShortcut?
    @State private var listening = false
    @State private var monitor: Any?

    var body: some View {
        HStack(spacing: Space.x8) {
            Button { listening ? stop() : listen() } label: { Token(on: listening) { Text(listening ? "Press the keys" : keys?.text ?? "None") } }.buttonStyle(.plain)
            if keys != nil, !listening { Button { move(.quick) { keys = nil } } label: { Image(systemName: "xmark.circle.fill").symbolRenderingMode(.hierarchical).foregroundStyle(Color.quiet) }.buttonStyle(.plain).accessibilityLabel("Clear \(title)") }
        }
        .motion(.quick, value: listening).motion(.quick, value: keys).onDisappear(perform: stop)
    }

    private func listen() {
        listening = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            let held = event.modifierFlags.intersection([.command, .option, .control, .shift])
            if held.isEmpty, event.keyCode == 53 { stop(); return nil }
            if held.isEmpty, event.keyCode == 51 { keys = nil; stop(); return nil }
            keys = KeyShortcut(key: event.keyCode, modifiers: held.rawValue, name: Self.name(event)); stop()
            return nil
        }
    }
    private func stop() { listening = false; if let monitor { NSEvent.removeMonitor(monitor) }; monitor = nil }
    private static let named: [UInt16: String] = [49: "Space", 36: "↩", 48: "⇥", 51: "⌫", 53: "⎋", 123: "←", 124: "→", 125: "↓", 126: "↑", 116: "⇞", 121: "⇟", 115: "↖", 119: "↘"]
    private static func name(_ e: NSEvent) -> String { named[e.keyCode] ?? e.charactersIgnoringModifiers?.uppercased() ?? "?" }
}
#endif

extension Appearance {
    /// For a switch or a slider: its thumb is white, so white can't be the track.
    var switched: Color { accent == Self.standard ? Color(light: RGBA(0x1D1D1FFF), dark: RGBA(0x7C7C86FF)) : fill }
    static func swatch(_ hex: String) -> Color { hex == standard ? Color(light: .black, dark: .white) : Color(RGBA(hex: hex) ?? .black) }
    static func name(_ hex: String) -> String { Accents.all.first { $0.hex == hex }?.name ?? "Colour \(hex)" }
}
