import AzaTokens
import SwiftUI

/// Everything moves with one of these four, and with nothing else. Each can be caught halfway: a new target takes over
/// from where the thing is and how fast it's going.
public enum Motion: Sendable, CaseIterable {
    /// Under the finger: a press, a highlight.
    case touch
    /// A change in place: a value, a symbol, a fade, rows that come and go while typing.
    case quick
    /// Something travels: a page, a sheet, a card that opens.
    case move
    /// Something lands that was let go or done: a tick, a ring, a thumb.
    case lively

    public var spring: Spring {
        let s = switch self { case .touch: Springs.touch; case .quick: Springs.quick; case .move: Springs.move; case .lively: Springs.lively }
        return Spring(duration: s.duration, bounce: s.bounce)
    }

    /// With Reduce Motion nothing travels or bounces: it changes in place, quickly.
    @MainActor public var animation: Animation { Motion.reduced ? .linear(duration: Springs.touch.duration) : .spring(spring) }

    /// Goes on at the finger's speed. `speed` in points a second, along the way from where it is to where it goes.
    @MainActor public func released(at speed: CGFloat, over distance: CGFloat) -> Animation {
        guard !Motion.reduced, abs(distance) > 0.5, speed.isFinite else { return animation }
        return .interpolatingSpring(spring, initialVelocity: min(max(speed / distance, -64), 64))
    }

    /// Where something let go at this speed would come to rest: what a swipe meant, not where the finger was.
    public static func rest(from: CGFloat, speed: CGFloat) -> CGFloat { from + speed * 0.128 }

    @MainActor public static var reduced: Bool {
        #if os(macOS)
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #else
        UIAccessibility.isReduceMotionEnabled
        #endif
    }
}

/// `withAnimation`, for the system's springs.
@MainActor @discardableResult public func move<R>(_ motion: Motion = .move, _ change: () throws -> R, then done: @escaping () -> Void = {}) rethrows -> R {
    try withAnimation(motion.animation, completionCriteria: .logicallyComplete, change, completion: done)
}

public extension Motion {
    /// For views of UIKit and AppKit: the same springs, from wherever they are now. On the Mac what changes goes through
    /// `animator()`, or through layers.
    @MainActor func views(_ change: @escaping () -> Void, then done: @escaping () -> Void = {}) {
        let s = spring, reduced = Motion.reduced
        #if os(macOS)
        NSAnimationContext.runAnimationGroup { c in
            c.duration = reduced ? Springs.touch.duration : s.duration; c.allowsImplicitAnimation = true
            c.timingFunction = reduced ? CAMediaTimingFunction(name: .linear) : CAMediaTimingFunction(controlPoints: 0.25, 1, 0.5, 1)
            change()
        } completionHandler: { MainActor.assumeIsolated(done) }
        #else
        if reduced { UIView.animate(withDuration: Springs.touch.duration, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction, .curveLinear], animations: change) { _ in done() } }
        else { UIView.animate(springDuration: s.duration, bounce: s.bounce, options: [.beginFromCurrentState, .allowUserInteraction], animations: change) { _ in done() } }
        #endif
    }
}

public extension View {
    func motion<V: Equatable>(_ motion: Motion, value: V) -> some View { animation(motion.animation, value: value) }
}

public extension AnyTransition {
    /// Comes into being where it stands.
    @MainActor static var appear: AnyTransition { Motion.reduced ? .opacity : .opacity.combined(with: .scale(scale: 0.9375)) }
    /// Opens out of the row above it.
    @MainActor static var unfold: AnyTransition { Motion.reduced ? .opacity : .opacity.combined(with: .offset(y: -8)) }
    /// Comes in from an edge and goes back to it.
    @MainActor static func from(_ edge: Edge) -> AnyTransition { Motion.reduced ? .opacity : .move(edge: edge).combined(with: .opacity) }
}

/// What the hand feels. One of these, never a generator of the app's own.
@MainActor public enum Haptic {
    /// A value passes a step, a choice changes.
    case tick
    /// Something is picked up, or let go in its place.
    case grab
    /// Done.
    case done
    /// Not that: refused, or past the end.
    case no

    /// Kept under `haptics`; off, nothing is felt.
    public static var on: Bool {
        get { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "haptics") }
    }

    #if os(iOS)
    private static let selection = UISelectionFeedbackGenerator(), impact = UIImpactFeedbackGenerator(style: .medium), notice = UINotificationFeedbackGenerator()
    #endif

    public func play() {
        guard Haptic.on else { return }
        #if os(iOS)
        switch self {
        case .tick: Haptic.selection.selectionChanged()
        case .grab: Haptic.impact.impactOccurred()
        case .done: Haptic.notice.notificationOccurred(.success)
        case .no: Haptic.notice.notificationOccurred(.warning)
        }
        #else
        NSHapticFeedbackManager.defaultPerformer.perform(self == .tick ? .alignment : .generic, performanceTime: .now)
        #endif
    }
}
