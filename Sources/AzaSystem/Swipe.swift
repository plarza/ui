import SwiftUI

/// What a pull to the side does.
public struct SwipeAction {
    let title: String, symbol: String, red: Bool, run: () async throws -> Void
    /// - Parameters:
    ///   - red: it takes the row away: the row leaves with the finger's speed and the rest closes up.
    ///   - run: what it throws is said, and a row that had left comes back.
    public init(_ title: String, _ symbol: String, red: Bool = false, _ run: @escaping () async throws -> Void) { self.title = title; self.symbol = symbol; self.red = red; self.run = run }
}

public extension View {
    /// The row stays under the finger; a capsule grows from the margin behind it and, past the mark, fills and says what
    /// letting go will do. Pulled back before that, nothing happens. It can be caught again on its way home.
    /// VoiceOver has the same actions by name, and the pointer has them in the menu.
    func swipes(right: SwipeAction? = nil, left: SwipeAction? = nil) -> some View { modifier(Swipes(right: right, left: left)) }
}

private struct Swipes: ViewModifier {
    let right: SwipeAction?, left: SwipeAction?
    @State private var at: CGFloat = 0
    @State private var done = false
    @State private var width: CGFloat = 0
    /// Where it's drawn at this moment, on its way somewhere too: caught there, it goes on from there.
    @State private var seen = Seen()
    @State private var from: CGFloat = 0
    static let mark: CGFloat = 112

    func body(content: Content) -> some View {
        Stage(at: at, done: done, seen: seen, right: right, left: left, row: content)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            #if os(iOS)
            .gesture(Pull(right: right != nil, left: left != nil, began: { from = seen.at }, moved: { moved(from + $0) }, ended: { ended(from + $0, $1) }))
            #else
            .contextMenu { ForEach([right, left].compactMap(\.self), id: \.title) { a in Button(a.title, systemImage: a.symbol, role: a.red ? .destructive : nil) { perform(a) } } }
            #endif
            .onChange(of: abs(at) >= Self.mark && !done) { was, now in if now, !was { Haptic.grab.play() } }
            .accessibilityActions { ForEach([right, left].compactMap(\.self), id: \.title) { a in Button(a.title) { perform(a) } } }
    }

    private func perform(_ a: SwipeAction) {
        Task {
            do {
                try await a.run()
                // Still here a moment later: the row's place went to another one, or it wasn't taken away after all.
                if a.red { try? await Task.sleep(for: .seconds(0.512)); at = 0; done = false }
            } catch {
                move(.move) { at = 0 }; done = false; Haptic.no.play()
                Passing.say(error.localizedDescription, symbol: "exclamationmark.circle.fill")
            }
        }
    }

    private func moved(_ x: CGFloat) {
        done = false
        // The side with nothing to do gives a little and holds.
        at = x > 0 && right == nil || x < 0 && left == nil ? x / 8 : x
    }

    private func ended(_ x: CGFloat, _ speed: CGFloat) {
        let action = x > 0 ? right : left
        // Past the mark, or flicked so that it would be. Never against the way it was last moving.
        let meant = abs(x) >= Self.mark && x * speed > -512 * abs(x) || x * speed > 0 && abs(x) > 24 && abs(speed) > 512 && abs(Motion.rest(from: x, speed: speed)) >= Self.mark
        guard let action, meant else { return withAnimation(Motion.quick.released(at: speed, over: -x)) { at = 0 } }
        done = true
        if action.red {
            let out = (x > 0 ? 1 : -1) * width
            withAnimation(Motion.quick.released(at: speed, over: out - x), completionCriteria: .logicallyComplete) { at = out } completion: { perform(action) }
        } else {
            perform(action)
            withAnimation(Motion.move.released(at: speed, over: -x)) { at = 0 } completion: { done = false }
        }
    }
}

private final class Seen { var at: CGFloat = 0 }

/// One moment of the swipe, drawn from how far the row is: so it can be pulled, let go and caught at any of them.
private struct Stage<R: View>: View, Animatable {
    var at: CGFloat
    let done: Bool, seen: Seen, right: SwipeAction?, left: SwipeAction?, row: R
    var animatableData: CGFloat { get { at } set { at = newValue } }

    var body: some View {
        seen.at = at
        return row
            .background { if at != 0 { RoundedRectangle(cornerRadius: Corner.medium, style: .continuous).fill(Color.raised).shadow(color: .black.opacity(0.125), radius: 8, y: 2).padding(.horizontal, 8).opacity(min(1, abs(at) / 12)) } }
            .offset(x: at)
            .background(alignment: at < 0 ? .trailing : .leading) { if abs(at) > 24, let a = at > 0 ? right : left { capsule(a) } }
            .contentShape(.rect)
    }

    private func capsule(_ a: SwipeAction) -> some View {
        let on = abs(at) >= Swipes.mark || done, ground = a.red ? Color.bad : Appearance.shared.fill, onGround = a.red ? Color.ground : Appearance.shared.onFill
        return HStack(spacing: 6) {
            if at < 0, on, !done { Text(a.title).fixedSize() }
            Image(systemName: done && !a.red ? "checkmark" : a.symbol)
            if at > 0, on, !done { Text(a.title).fixedSize() }
        }
        .font(.system(.subheadline, weight: .semibold)).foregroundStyle(on ? onGround : a.red ? Color.bad : Appearance.shared.tint)
        .frame(width: max(24, abs(at) - 20), height: 36).background { Capsule().fill(ground).opacity(on ? 1 : 0.1875) }.clipShape(.capsule)
        .opacity(min(1, (abs(at) - 24) / 24)).padding(.horizontal, Measure.edge)
        .motion(.touch, value: on).accessibilityHidden(true)
    }
}

#if os(iOS)
/// A pull to the side, and only that: up and down stays the page's, and the screen's left edge stays Back's.
private struct Pull: UIGestureRecognizerRepresentable {
    let right: Bool, left: Bool, began: () -> Void, moved: (CGFloat) -> Void, ended: (CGFloat, CGFloat) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var right = false, left = false
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let g = g as? UIPanGestureRecognizer else { return false }
            let v = g.velocity(in: g.view)
            return abs(v.x) > 1.5 * abs(v.y) && (v.x > 0 ? right : left)
        }
        /// Going back has two swipes: from the screen's edge, and from anywhere on the page.
        private func back(_ g: UIGestureRecognizer) -> UINavigationController? { sequence(first: g.view as UIResponder?, next: { $0?.next }).lazy.compactMap { $0 as? UINavigationController }.first }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool { other === back(g)?.interactivePopGestureRecognizer }
        /// The one from anywhere, and what else pans here, waits to hear that this isn't a pull: up and down, that's at once.
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            let back = back(g)
            return other === back?.interactiveContentPopGestureRecognizer || (other is UIPanGestureRecognizer && other !== back?.interactivePopGestureRecognizer)
        }
    }
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.maximumNumberOfTouches = 1; g.delegate = context.coordinator
        return g
    }
    func updateUIGestureRecognizer(_ g: UIPanGestureRecognizer, context: Context) { context.coordinator.right = right; context.coordinator.left = left }
    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        // In the window, not in the row, which moves along.
        let x = g.translation(in: g.view?.window).x
        switch g.state {
        case .began: g.setTranslation(.zero, in: g.view?.window); began()
        case .changed: moved(x)
        case .ended: ended(x, g.velocity(in: g.view?.window).x)
        case .cancelled, .failed: ended(0, 0)
        default: break
        }
    }
}
#endif
