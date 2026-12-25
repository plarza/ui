import SwiftUI

/// A message that passes: what was done, with the way to take it back. One at a time, above the bottom bar.
///
///     Passing.say("Trashed", undo: { store.restore(id) })
@MainActor @Observable public final class Passing {
    public static let shared = Passing()
    struct Message: Equatable, Identifiable { let id: Int, text: String, symbol: String?, button: String?; static func == (a: Message, b: Message) -> Bool { a.id == b.id } }
    var message: Message?
    @ObservationIgnored var act: (() -> Void)?
    @ObservationIgnored private var count = 0
    @ObservationIgnored private var leaving: Task<Void, Never>?
    /// Where it is, in its own window.
    @ObservationIgnored var place = CGRect.zero
    /// How far above the bottom edge: a tab bar's or a field's height.
    public var above: CGFloat = 0
    /// The bars at the bottom that said they're there, the one in front last.
    fileprivate var bars: [(id: UUID, height: CGFloat)] = []
    fileprivate var clear: CGFloat { max(above, bars.last?.height ?? 0) }

    public static func say(_ text: String, symbol: String? = nil, undo: @escaping () -> Void) { shared.show(text, symbol, "Undo", undo, 8) }
    /// `stays`: he must see it, such as a message that didn't go. It leaves when he answers or sweeps it away.
    public static func say(_ text: String, symbol: String? = nil, button: String? = nil, stays: Bool = false, _ act: (() -> Void)? = nil) { shared.show(text, symbol, button, act, stays ? nil : button == nil ? 2 : 8) }

    private func show(_ text: String, _ symbol: String?, _ button: String?, _ act: (() -> Void)?, _ seconds: Double?) {
        count += 1; leaving?.cancel(); self.act = act
        move(.move) { message = Message(id: count, text: text, symbol: symbol, button: button) }
        AccessibilityNotification.Announcement(text).post()
        guard let seconds else { return }
        leaving = Task { try? await Task.sleep(for: .seconds(seconds)); if !Task.isCancelled { hide() } }
    }
    func hide() { leaving?.cancel(); move(.move) { message = nil } }
}

/// Where passing messages stand. The app's root has it; on the iPhone it's a window of its own over the lower part of the
/// screen, so a sheet or a cover never hides a message, and the clock at the top is left alone.
package struct PassingLayer: ViewModifier {
    package init() {}
    #if os(iOS)
    @State private var window = PassingWindow.Holder()
    package func body(content: Content) -> some View { content.background { SceneReader { window.stand(in: $0) }.accessibilityHidden(true) } }
    #else
    package func body(content: Content) -> some View { content.overlay(alignment: .bottom) { PassingMessage() } }
    #endif
}

private struct PassingMessage: View {
    @State private var passing = Passing.shared
    @State private var down: CGFloat = 0
    var body: some View {
        ZStack(alignment: .bottom) {
            Color.clear.allowsHitTesting(false)
            if let m = passing.message {
                HStack(spacing: 12) {
                    if let s = m.symbol { Image(systemName: s).font(.system(.body, weight: .medium)).accessibilityHidden(true) }
                    Text(m.text).type(.detail).lineLimit(2)
                    if let b = m.button { Button(b) { passing.act?(); passing.hide(); Haptic.tick.play() }.buttonStyle(.plain).font(.system(.subheadline, weight: .semibold)).foregroundStyle(Appearance.shared.acting).frame(minHeight: 44).contentShape(.rect) }
                }
                .foregroundStyle(Color.ink).padding(.horizontal, 20).frame(minHeight: 48)
                .background(Color.raised.opacity(0.875), in: .capsule).glassEffect(.regular.interactive(), in: .capsule)
                .contentTransition(.opacity).offset(y: down)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { passing.place = $0 }
                .gesture(DragGesture().onChanged { down = max($0.translation.height, $0.translation.height / 8) }.onEnded { d in
                    if Motion.rest(from: d.translation.height, speed: d.velocity.height) > 40 { passing.hide() }
                    withAnimation(Motion.quick.released(at: d.velocity.height, over: -d.translation.height)) { down = 0 }
                })
                .padding(.horizontal, Measure.edge).padding(.bottom, passing.clear + Space.x16)
                .transition(.from(.bottom)).accessibilityElement(children: .contain).accessibilityIdentifier("passing")
            }
        }
        .motion(.move, value: passing.message)
    }
}

#if os(iOS)
private final class PassingWindow: UIWindow {
    /// Only the message itself takes a touch.
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard Passing.shared.message != nil, Passing.shared.place.insetBy(dx: -4, dy: -4).contains(point) else { return nil }
        return super.hitTest(point, with: event)
    }

    @MainActor final class Holder {
        private var window: PassingWindow?
        func stand(in scene: UIWindowScene) {
            // Not to the top: a window that reaches the clock has a say in its colour. An iPad turns, and gives an app part of its screen.
            let all = scene.coordinateSpace.bounds, frame = CGRect(x: 0, y: all.height / 4, width: all.width, height: all.height * 3 / 4)
            if let window, window.windowScene === scene { if window.frame != frame { window.frame = frame }; return }
            let w = PassingWindow(windowScene: scene)
            w.frame = frame
            w.windowLevel = .normal + 1; w.backgroundColor = .clear
            let host = UIHostingController(rootView: PassingMessage()); host.view.backgroundColor = .clear
            w.rootViewController = host; w.isHidden = false; window = w
        }
    }
}

private struct SceneReader: UIViewRepresentable {
    let found: (UIWindowScene) -> Void
    final class Reader: UIView {
        var found: ((UIWindowScene) -> Void)?
        override func didMoveToWindow() { if let s = window?.windowScene { found?(s) } }
        override func layoutSubviews() { super.layoutSubviews(); if let s = window?.windowScene { found?(s) } }
    }
    func makeUIView(context: Context) -> Reader { let v = Reader(); v.isUserInteractionEnabled = false; v.found = found; return v }
    func updateUIView(_ v: Reader, context: Context) {}
}
#endif

public extension View {
    /// On a bar at the bottom of a screen, a tab bar or a field to write in: messages pass above it, as high as it is.
    func passesUnder() -> some View { modifier(PassesUnder()) }
}
private struct PassesUnder: ViewModifier {
    @State private var id = UUID()
    @State private var height: CGFloat = 0
    func body(content: Content) -> some View {
        content.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0; if let i = Passing.shared.bars.firstIndex(where: { $0.id == id }) { Passing.shared.bars[i].height = $0 } }
            .onAppear { Passing.shared.bars.removeAll { $0.id == id }; Passing.shared.bars.append((id, height)) }
            .onDisappear { Passing.shared.bars.removeAll { $0.id == id } }
    }
}

/// How the network stands, in one small quiet place beside a title. Being offline is normal: nothing waits for it.
public struct Offline: View {
    let on: Bool
    public init(_ on: Bool) { self.on = on }
    public var body: some View {
        ZStack { if on { Image(systemName: "icloud.slash").font(.system(.subheadline, weight: .medium)).foregroundStyle(Color.quiet).transition(.appear).accessibilityLabel("Offline") } }.motion(.quick, value: on)
    }
}

/// A sheet that goes from step to step without closing: the old step leaves the way it came, the sheet grows to the new
/// one, and going back turns it round.
public struct Steps<Step: Hashable, Page: View>: View {
    let step: Step, order: [Step], page: (Step) -> Page
    @State private var was: Step?
    public init(_ step: Step, order: [Step], @ViewBuilder page: @escaping (Step) -> Page) { self.step = step; self.order = order; self.page = page }
    public var body: some View {
        let forward = (order.firstIndex(of: step) ?? 0) >= (was.flatMap(order.firstIndex) ?? 0)
        ZStack(alignment: .top) {
            page(step).id(step).transition(Motion.reduced ? .opacity : .asymmetric(insertion: .move(edge: forward ? .trailing : .leading), removal: .move(edge: forward ? .leading : .trailing)).combined(with: .opacity))
        }
        .clipped().motion(.move, value: step).onChange(of: step) { old, _ in was = old }
    }
}
