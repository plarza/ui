#if os(iOS)
import SwiftUI
import UIKit

/// Where a message is written: the system's text view, as tall as what's in it up to `lines`, then scrolling with
/// the caret in view. What's bound is the text as it's sent; a token in it (a custom emoji's `:wave:`, someone's
/// `@mira:example.org`) is drawn as its picture or name, deletes as one character and copies as it's written.
///
///     TextBox("Message", text: $draft, focused: $writing, box: box, tokens: .init(/:[^\s:]+:/) { written, before in
///         emoji[written].map { url in .picture { await images.load(url) } }
///     })
public struct TextBox: View {
    /// What stands for a piece of the text.
    public enum Token {
        /// A picture as tall as the line; the same `written` always loads the same one.
        case picture(() async -> UIImage?)
        case name(String)
    }

    /// Which pieces of the text may be tokens, and what each is. Nil leaves it as it's written.
    public struct Tokens {
        let pattern: Regex<Substring>
        let token: (_ written: String, _ before: Substring) -> Token?
        public init(_ pattern: Regex<Substring>, token: @escaping (_ written: String, _ before: Substring) -> Token?) { self.pattern = pattern; self.token = token }
    }

    /// What's around the caret, for suggestions, and how to put something there.
    @Observable public final class Box {
        /// What's been typed since the last space, up to the caret: `@mi`, `:wav`. Empty while text is selected.
        public fileprivate(set) var word = ""
        @ObservationIgnored fileprivate weak var view: Field?
        public init() {}
        /// At the caret, over anything selected. The caret stays where it was while something else has the screen.
        public func insert(_ text: String) { view?.put(text) }
        /// Takes the place of `word`.
        public func complete(_ text: String) { view?.put(text, over: (word as NSString).length) }
    }

    let placeholder: String
    @Binding var text: String
    @Binding var focused: Bool
    let lines: Int?, style: UIFont.TextStyle, box: Box?, tokens: Tokens?

    /// - Parameters:
    ///   - lines: How tall it grows before it scrolls. Nil keeps growing, inside a page that scrolls.
    public init(_ placeholder: String, text: Binding<String>, focused: Binding<Bool>, lines: Int? = 6, style: UIFont.TextStyle = .body,
                box: Box? = nil, tokens: Tokens? = nil) {
        self.placeholder = placeholder; _text = text; _focused = focused; self.lines = lines; self.style = style; self.box = box; self.tokens = tokens
    }

    public var body: some View {
        Writing(box: self, tint: UIColor(Appearance.shared.tint))
            .background(alignment: .topLeading) {
                if text.isEmpty { Text(placeholder).font(Font(UIFont.preferredFont(forTextStyle: style))).foregroundStyle(Color(.placeholderText)).lineLimit(1).allowsHitTesting(false).accessibilityHidden(true) }
            }
    }

    // MARK: The text view

    nonisolated fileprivate final class Piece: NSTextAttachment, @unchecked Sendable {
        var written = ""

        /// Whole, as tall as the line, whatever its shape.
        func show(_ picture: UIImage, _ font: UIFont) {
            let height = font.lineHeight * 1.1
            let width = min(height * 3, picture.size.width / max(picture.size.height, 1) * height)
            bounds = CGRect(x: 0, y: (font.capHeight - height) / 2, width: width, height: height)
            image = picture
        }
        func show(_ name: String, _ font: UIFont, _ colour: UIColor) {
            let words = NSAttributedString(string: name, attributes: [.font: font, .foregroundColor: colour]), size = words.size()
            image = UIGraphicsImageRenderer(size: size).image { _ in words.draw(at: .zero) }
            bounds = CGRect(origin: CGPoint(x: 0, y: font.descender), size: size)
        }
    }

    fileprivate final class Field: UITextView {
        var tokens: Tokens?
        var changed: (String) -> Void = { _ in }
        var base: [NSAttributedString.Key: Any] = [:]
        private var pictures: [String: UIImage] = [:]
        var type: UIFont { base[.font] as? UIFont ?? .preferredFont(forTextStyle: .body) }
        var whole: NSRange { NSRange(location: 0, length: textStorage.length) }

        func written(_ range: NSRange) -> String {
            var out = ""
            let string = textStorage.string as NSString
            textStorage.enumerateAttribute(.attachment, in: range) { piece, r, _ in out += (piece as? Piece)?.written ?? string.substring(with: r) }
            return out
        }

        func show(_ text: String) {
            attributedText = NSAttributedString(string: text, attributes: base)
            selectedRange = NSRange(location: textStorage.length, length: 0)
            settle()
        }

        /// Draws the tokens written out, but not in what a keyboard is still composing.
        private func draw() {
            typingAttributes = base
            guard markedTextRange == nil, let tokens else { return }
            let string = textStorage.string
            for match in string.matches(of: tokens.pattern).reversed() {
                guard let token = tokens.token(String(match.output), string[..<match.range.lowerBound]) else { continue }
                let r = NSRange(match.range, in: string), caret = selectedRange
                textStorage.replaceCharacters(in: r, with: piece(String(match.output), token))
                if caret.location >= NSMaxRange(r) { selectedRange = NSRange(location: caret.location - r.length + 1, length: caret.length) }
                else if caret.location > r.location { selectedRange = NSRange(location: r.location + 1, length: 0) }
            }
            typingAttributes = base
        }

        private func piece(_ written: String, _ token: Token) -> NSAttributedString {
            // Made without data: with none at all it would be drawn as a document until its picture is here.
            let piece = Piece(data: nil, ofType: nil)
            piece.written = written; piece.accessibilityLabel = written; piece.show(UIImage(), type)
            switch token {
            case .name(let name): piece.accessibilityLabel = name; piece.show(name, type, tintColor)
            case .picture(let load):
                if let picture = pictures[written] { piece.show(picture, type) } else {
                    Task { [weak self] in
                        guard let picture = await load(), let self else { return }
                        self.pictures[written] = picture; piece.show(picture, self.type); self.redraw(piece)
                    }
                }
            }
            let out = NSMutableAttributedString(attachment: piece)
            out.addAttributes(base, range: NSRange(location: 0, length: out.length))
            return out
        }

        private func redraw(_ piece: Piece) {
            textStorage.enumerateAttribute(.attachment, in: whole) { found, r, _ in if found as? Piece === piece { textStorage.edited(.editedAttributes, range: r, changeInLength: 0) } }
        }

        func put(_ text: String, over: Int = 0) {
            unmarkText()
            var r = selectedRange
            r.location -= over; r.length += over
            textStorage.replaceCharacters(in: r, with: NSAttributedString(string: text, attributes: base))
            selectedRange = NSRange(location: r.location + (text as NSString).length, length: 0)
            settle()
            changed(written(whole))
        }

        /// After any change: tokens drawn, its new height asked for, and the caret in view.
        func settle() { draw(); invalidateIntrinsicContentSize(); reveal() }

        /// Once it has its new height: asked for before then, the box it scrolls in is the old one.
        func reveal() {
            Task { [weak self] in
                guard let self else { return }
                self.layoutIfNeeded()
                guard let end = self.selectedTextRange?.end else { return }
                let caret = self.caretRect(for: end).insetBy(dx: 0, dy: -4)
                guard !caret.isNull, !caret.isInfinite else { return }
                if self.isScrollEnabled {
                    if self.contentSize.height <= self.bounds.height + 0.5 { if self.contentOffset.y != 0 { self.contentOffset = .zero } } else { self.scrollRectToVisible(caret, animated: false) }
                } else if self.isFirstResponder {
                    var above = self.superview
                    while let view = above, !(view is UIScrollView) { above = view.superview }
                    if let page = above as? UIScrollView { page.scrollRectToVisible(self.convert(caret, to: page), animated: false) }
                }
            }
        }

        override func layoutSubviews() {
            super.layoutSubviews()
            // Shrunk until everything fits: nothing left scrolled out of sight above.
            if isScrollEnabled, contentSize.height <= bounds.height + 0.5, contentOffset.y != 0 { contentOffset = .zero }
        }

        /// The word before the caret, unless something is selected.
        var word: String {
            guard selectedRange.length == 0 else { return "" }
            let before = (textStorage.string as NSString).substring(to: selectedRange.location)
            return String(before.reversed().prefix { !$0.isWhitespace && $0 != "\u{FFFC}" }.reversed())
        }

        // Copied, a token is what it's written as, which pastes back as the token.
        override func copy(_ sender: Any?) { UIPasteboard.general.string = written(selectedRange) }
        override func cut(_ sender: Any?) { copy(sender); put("") }
        /// Only words: a style from somewhere else would be sent as nothing.
        override func paste(_ sender: Any?) { if let words = UIPasteboard.general.string { put(words) } }
    }

    fileprivate struct Writing: UIViewRepresentable {
        let box: TextBox, tint: UIColor

        func makeCoordinator() -> Coordinator { Coordinator(box) }

        func makeUIView(context: Context) -> Field {
            let v = Field()
            v.backgroundColor = .clear; v.textContainerInset = .zero; v.textContainer.lineFragmentPadding = 0; v.showsVerticalScrollIndicator = false
            // Set once: turned on and off as it grows, a long message ends up in a box too short that can't be scrolled.
            v.isScrollEnabled = box.lines != nil
            v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            v.delegate = context.coordinator
            v.changed = { [c = context.coordinator] in c.box.text = $0 }
            return v
        }

        func updateUIView(_ v: Field, context: Context) {
            let c = context.coordinator
            c.box = box; box.box?.view = v; v.tokens = box.tokens; v.accessibilityLabel = box.placeholder
            let font = UIFont.preferredFont(forTextStyle: box.style, compatibleWith: v.traitCollection), restyled = v.base[.font] as? UIFont != font || v.tintColor != tint
            if restyled { v.base = [.font: font, .foregroundColor: UIColor.label]; v.font = font; v.textColor = .label; v.tintColor = tint }
            if v.written(v.whole) != box.text || (restyled && v.markedTextRange == nil) { v.show(box.text) }
            // After this update: taking the keyboard changes the state this is drawn from.
            guard box.focused != v.isFirstResponder, c.asked != box.focused else { return }
            c.asked = box.focused
            Task { [on = box.focused] in
                _ = on ? v.becomeFirstResponder() : v.resignFirstResponder()
                c.asked = nil
                // Refused (something else has the screen): what's bound says so.
                if v.isFirstResponder != on { c.box.focused = v.isFirstResponder }
            }
        }

        func sizeThatFits(_ proposal: ProposedViewSize, uiView v: Field, context: Context) -> CGSize? {
            guard let width = proposal.width, width > 0, width.isFinite else { return nil }
            let line = v.type.lineHeight, wanted = max(v.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height, line)
            let most = box.lines.map { line * CGFloat($0) } ?? .infinity
            v.showsVerticalScrollIndicator = wanted > most + 1
            return CGSize(width: width, height: min(wanted, most).rounded(.up))
        }

        final class Coordinator: NSObject, UITextViewDelegate {
            var box: TextBox
            var asked: Bool?
            init(_ box: TextBox) { self.box = box }

            private func look(_ v: Field) { if let b = box.box, b.word != v.word { b.word = v.word } }
            func textViewDidChange(_ v: UITextView) {
                guard let v = v as? Field else { return }
                v.settle(); box.text = v.written(v.whole); look(v)
            }
            func textViewDidChangeSelection(_ v: UITextView) {
                guard let v = v as? Field, v.isFirstResponder else { return }
                look(v)
                if v.selectedRange.length == 0 { v.reveal() }
            }
            func textViewDidBeginEditing(_ v: UITextView) { if !box.focused { box.focused = true } }
            func textViewDidEndEditing(_ v: UITextView) { if box.focused { box.focused = false } }
        }
    }
}
#endif
