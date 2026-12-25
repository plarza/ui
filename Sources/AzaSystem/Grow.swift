#if os(iOS)
import AzaTokens
import SwiftUI

// The settings grow out of the profile button and go back into it. The system's own zoom fades the page away early, so for
// most of the way a blank card moves; here the page stays in the card until it's nearly as small as the picture.
//
// Everything on screen follows from one pose: where the card's top middle is, and how wide it is. The finger sets it, or a
// spring does; the page's scale, the card's corners, the shade behind and the picture are worked out from it, so none can be
// ahead of another. The spring is worked out for every frame beforehand and handed over whole: it goes on evenly while the
// app is busy, and at any moment it's known where it is and how fast, to be caught or turned round there.

/// Where a page can grow out of: the button he tapped, and what it shows.
extension Door {
    struct Place { weak var view: UIView?; let picture: AnyView }
    static var places: [String: Place] = [:]
    /// Whose picture is in the card at this moment, and not in its place.
    @Observable final class Away { var id: String? }
    static let away = Away()
}

public extension View {
    /// On a button that opens the settings and isn't a `ProfileButton`: they grow out of it and go back into it.
    /// `picture`: what stands here, a circle, as it's drawn in the card on its way.
    func doorway(_ picture: some View) -> some View { doorway("own", picture) }
    package func doorway(_ id: String, _ picture: some View) -> some View { modifier(Doorway(id: id, picture: AnyView(picture))) }
}

private struct Doorway: ViewModifier {
    let id: String, picture: AnyView
    func body(content: Content) -> some View { content.opacity(Door.away.id == id ? 0 : 1).background { Mark(id: id, picture: picture).allowsHitTesting(false).accessibilityHidden(true) } }

    private struct Mark: UIViewRepresentable {
        let id: String, picture: AnyView
        func makeCoordinator() -> String { id }
        func makeUIView(context: Context) -> UIView { let v = UIView(); v.isUserInteractionEnabled = false; return v }
        func updateUIView(_ v: UIView, context: Context) { Door.places[id] = Door.Place(view: v, picture: picture) }
        static func dismantleUIView(_ v: UIView, coordinator: String) { if Door.places[coordinator]?.view === v { Door.places[coordinator] = nil } }
    }
}

struct Grown<Page: View>: ViewModifier {
    @Binding var shown: Bool
    let page: () -> Page
    /// The cover is there: from before the card leaves the button until it's back in it.
    @State private var up = false
    @State private var flight = Flight()

    func body(content: Content) -> some View {
        // The page asking to go only starts the way back: the cover stays until the card is home.
        content.fullScreenCover(isPresented: Binding { up } set: { if !$0 { shown = false } }) {
            GeometryReader { g in
                let pad = Flight.pad(g.size)
                page().padding(.top, pad == nil ? Space.x16 : 0).background(Color.sheet.ignoresSafeArea()).frame(width: pad?.width, height: pad?.height).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .background { Driver(flight: flight).accessibilityHidden(true) }
            .presentationBackground(.clear)
        }
        .onChange(of: shown, initial: true) {
            flight.wants = { shown = $0 }
            flight.gone = { still { up = false } }
            if shown { if up { flight.open() } else { still { up = true } } } else if up { flight.close() }
        }
    }
    private func still(_ change: () -> Void) { var t = Transaction(); t.disablesAnimations = true; withTransaction(t, change) }
}

private struct Driver: UIViewControllerRepresentable {
    let flight: Flight
    func makeUIViewController(context: Context) -> Controller { let c = Controller(); c.flight = flight; return c }
    func updateUIViewController(_ c: Controller, context: Context) {}
    final class Controller: UIViewController {
        var flight: Flight?
        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            var c: UIViewController = self
            while let up = c.parent { c = up }
            if let container = c.view.superview { flight?.begin(c.view, in: container) }
        }
        override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); flight?.laidOut() }
    }
}

@MainActor final class Flight: NSObject, UIGestureRecognizerDelegate {
    /// The card's top middle, and its width.
    struct Pose { var x, y, w: CGFloat }
    var wants: (Bool) -> Void = { _ in }, gone: () -> Void = {}

    private weak var page: UIView?, container: UIView?
    private let shade = UIView(), mask = CALayer()
    private var face: UIView?, id: String?
    private var leg: Leg?, held: Pose?, turn = 0, closing = false
    private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
    private lazy var tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
    private static let depth: CGFloat = 0.2, corner: CGFloat = 38

    /// On an iPad as wide as the index and a page beside it, in the middle; on a phone from under the clock to the end.
    static func pad(_ room: CGSize) -> CGSize? { UIDevice.current.userInterfaceIdiom == .pad && room.width >= 640 ? CGSize(width: min(768, room.width - 64), height: min(960, room.height - 64)) : nil }
    private var stands: CGRect {
        guard let container else { return .zero }
        let all = container.bounds, safe = container.window?.safeAreaInsets ?? .zero, room = all.inset(by: safe)
        if let s = Self.pad(room.size) { return CGRect(x: room.midX - s.width / 2, y: room.midY - s.height / 2, width: s.width, height: s.height) }
        return CGRect(x: 0, y: safe.top, width: all.width, height: all.height - safe.top)
    }
    private var open_: Pose { let r = stands; return Pose(x: r.midX, y: r.minY, w: r.width) }
    /// The button, if it's on the screen.
    private var button: CGRect? {
        guard let id, let container, let v = Door.places[id]?.view, v.window === container.window, v.window != nil else { return nil }
        let r = container.convert(v.bounds, from: v)
        return container.bounds.intersects(r) && r.width > 0 ? r : nil
    }
    /// Without a button it comes up from below.
    private var home: Pose { if let b = button { Pose(x: b.midX, y: b.minY, w: b.width) } else { Pose(x: stands.midX, y: container?.bounds.height ?? 0, w: stands.width) } }

    // MARK: Coming and going

    func begin(_ page: UIView, in container: UIView) {
        guard self.page !== page else { return }
        self.page = page; self.container = container; id = Door.places[Door.tapped] != nil ? Door.tapped : Door.places.first { $0.value.view?.window === container.window }?.key; closing = false; leg = nil
        shade.backgroundColor = .black; shade.frame = container.bounds; shade.autoresizingMask = [.flexibleWidth, .flexibleHeight]; shade.alpha = Self.depth
        container.insertSubview(shade, belowSubview: page)
        mask.backgroundColor = UIColor.black.cgColor; mask.anchorPoint = .zero; mask.cornerCurve = .continuous; page.layer.mask = mask
        for g in [pan, tap] { g.delegate = self; container.addGestureRecognizer(g) }
        page.superview?.accessibilityViewIsModal = true
        // The page is made before the card leaves: what it takes to make it isn't taken out of the movement.
        page.layoutIfNeeded()
        laidOut()
        if Motion.reduced { page.alpha = 0; shade.alpha = 0; fade(1) } else { takeFace(); hold(home); fly(to: open_) }
    }

    func open() {
        guard closing else { return }
        closing = false; page?.isUserInteractionEnabled = true
        if Motion.reduced { fade(1) } else { fly(to: open_, speed: speed) }
    }

    func close(speed given: Pose? = nil) {
        guard !closing, page != nil else { return }
        closing = true; page?.isUserInteractionEnabled = false; page?.endEditing(true)
        if Motion.reduced { return fade(0) }
        takeFace(); fly(to: home, speed: given ?? speed)
    }

    private func fade(_ to: CGFloat) {
        turn += 1; let mine = turn
        UIView.animate(withDuration: Springs.quick.duration, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction]) { self.page?.alpha = to; self.shade.alpha = to * Self.depth } completion: { _ in if mine == self.turn, to == 0 { self.leave() } }
    }

    private func landed() {
        leg = nil
        if closing { leave() } else { held = nil; clear(); face?.removeFromSuperview(); face = nil; Door.away.id = nil; laidOut() }
    }

    private func leave() {
        // His picture is back in its place under the one in the card, and only then the card goes: never a frame without.
        Door.away.id = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + 1 / 30) { [self] in
            guard closing else { return }
            for g in [pan, tap] { g.view?.removeGestureRecognizer(g) }
            gone(); shade.removeFromSuperview(); face?.removeFromSuperview(); face = nil; page = nil; container = nil; closing = false; held = nil
        }
    }

    private func takeFace() {
        guard face == nil, let id, let button, let container, let place = Door.places[id] else { return }
        let host = UIHostingController(rootView: place.picture); host.safeAreaRegions = []
        let v = host.view!; v.backgroundColor = .clear; v.isUserInteractionEnabled = false; v.isAccessibilityElement = false; v.accessibilityElementsHidden = true
        v.bounds.size = button.size; v.center = CGPoint(x: button.midX, y: button.midY); v.overrideUserInterfaceStyle = container.traitCollection.userInterfaceStyle
        container.addSubview(v); v.layoutIfNeeded(); face = v
        Door.away.id = id
    }

    /// The card stands: its corners where the page is now.
    func laidOut() {
        guard page != nil, leg == nil, held == nil else { return }
        let r = stands
        CATransaction.begin(); CATransaction.setDisableActions(true)
        mask.position = r.origin; mask.bounds.size = r.size; mask.cornerRadius = Self.corner
        CATransaction.commit()
    }

    // MARK: What a pose looks like

    private struct Look { var page: CATransform3D, size: CGSize, radius, shade: CGFloat, face: CATransform3D, faceAlpha: CGFloat }
    private struct Ground { let r: CGRect, all: CGRect, button: CGRect?, end: CGFloat }
    private var ground: Ground { Ground(r: stands, all: container?.bounds ?? .zero, button: button, end: container?.bounds.height ?? 0) }

    private static func look(_ p: Pose, _ g: Ground) -> Look {
        let s = max(p.w / g.r.width, 0.001), b = g.button
        let grown = b.map { min(max((p.w - $0.width) / max(g.r.width - $0.width, 1), 0), 1) } ?? 1
        let light = b == nil ? min(max((g.end - p.y) / max(g.end - g.r.minY, 1), 0), 1) : grown * min(max((g.end - p.y) / max(g.end - g.r.minY, 1), 0), 1)
        // Round at the button, and a card soon after.
        let t = min(grown / 0.5, 1), shape = t * t * (3 - 2 * t), tall = p.w * (1 + (g.r.height / g.r.width - 1) * shape)
        let c = CGPoint(x: g.all.midX, y: g.all.midY), o = CGPoint(x: p.x - p.w / 2, y: p.y)
        let move = CATransform3DMakeTranslation(o.x - s * g.r.minX - c.x + s * c.x, o.y - s * g.r.minY - c.y + s * c.y, 0)
        // A circle for as long as it's as small as the picture: nothing of the page shows round it.
        let round = b == nil ? corner : p.w / 2 * (1 - shape) + corner * shape
        var look = Look(page: CATransform3DScale(move, s, s, 1), size: CGSize(width: g.r.width, height: tall / s), radius: min(round, tall / 2) / s, shade: depth * light, face: CATransform3DIdentity, faceAlpha: 0)
        if let b {
            // The picture takes over while the card is two and a half of it wide and less, and covers it whole.
            let near = min(max(1 - (p.w - b.width) / (b.width * 1.5), 0), 1), big = max(p.w, tall) / b.width
            look.faceAlpha = near * near * (3 - 2 * near)
            look.face = CATransform3DScale(CATransform3DMakeTranslation(p.x - b.midX, p.y + tall / 2 - b.midY, 0), big, big, 1)
        }
        return look
    }

    private func show(_ poses: [Pose], over time: CFTimeInterval, then done: (() -> Void)?) {
        guard let page else { return }
        let g = ground, looks = poses.map { Self.look($0, g) }
        func go(_ layer: CALayer?, _ path: String, _ values: [Any]) {
            let a = CAKeyframeAnimation(keyPath: path); a.values = values; a.calculationMode = .linear; a.duration = time; a.fillMode = .both; a.isRemovedOnCompletion = false
            layer?.add(a, forKey: path)
        }
        CATransaction.begin(); CATransaction.setCompletionBlock(done)
        go(page.layer, "transform", looks.map { NSValue(caTransform3D: $0.page) })
        go(mask, "position", looks.map { _ in NSValue(cgPoint: g.r.origin) })
        go(mask, "bounds.size", looks.map { NSValue(cgSize: $0.size) })
        go(mask, "cornerRadius", looks.map(\.radius))
        go(shade.layer, "opacity", looks.map(\.shade))
        go(face?.layer, "transform", looks.map { NSValue(caTransform3D: $0.face) })
        go(face?.layer, "opacity", looks.map(\.faceAlpha))
        CATransaction.commit()
    }
    private func hold(_ p: Pose) { held = p; leg = nil; turn += 1; show([p, p], over: 1024, then: nil) }
    private func clear() { for l in [page?.layer, mask, shade.layer, face?.layer] { for k in ["transform", "position", "bounds.size", "cornerRadius", "opacity"] { l?.removeAnimation(forKey: k) } } }

    // MARK: The spring

    /// One way from here to there, by the spring everything travels with.
    private struct Leg {
        let from: Pose, to: Pose, speed: Pose, start = CACurrentMediaTime()
        private static let w = 2 * Double.pi / Springs.move.duration
        private func one(_ a: CGFloat, _ b: CGFloat, _ v: CGFloat, _ t: Double) -> (at: CGFloat, speed: CGFloat) {
            let d = a - b, k = v + Self.w * d, e = exp(-Self.w * t)
            return (b + (d + k * t) * e, (k - Self.w * (d + k * t)) * e)
        }
        func at(_ t: Double) -> Pose { Pose(x: one(from.x, to.x, speed.x, t).at, y: one(from.y, to.y, speed.y, t).at, w: one(from.w, to.w, speed.w, t).at) }
        func speed(_ t: Double) -> Pose { Pose(x: one(from.x, to.x, speed.x, t).speed, y: one(from.y, to.y, speed.y, t).speed, w: one(from.w, to.w, speed.w, t).speed) }
        /// Until nothing is a quarter of a point from where it ends.
        var frames: [Pose] {
            var all: [Pose] = [from], n = 1
            while n < 256 { let p = at(Double(n) / 120); all.append(p); if n > 8, abs(p.x - to.x) < 0.25, abs(p.y - to.y) < 0.25, abs(p.w - to.w) < 0.25 { break }; n += 1 }
            return all + [to]
        }
    }
    private var now: Pose { leg.map { $0.at(CACurrentMediaTime() - $0.start) } ?? held ?? open_ }
    private var speed: Pose { leg.map { $0.speed(CACurrentMediaTime() - $0.start) } ?? Pose(x: 0, y: 0, w: 0) }

    private func fly(to: Pose, speed: Pose = Pose(x: 0, y: 0, w: 0)) {
        let l = Leg(from: now, to: to, speed: speed), all = l.frames
        leg = l; held = nil; turn += 1; let mine = turn
        show(all, over: Double(all.count - 1) / 120) { [weak self] in MainActor.assumeIsolated { if let self, mine == self.turn { self.landed() } } }
    }

    // MARK: The finger

    private var grip = CGPoint.zero, first = CGPoint.zero, from = Pose(x: 0, y: 0, w: 0)

    @objc private func panned() {
        guard let container, page != nil, !Motion.reduced else { return }
        let at = pan.location(in: container), h = container.bounds.height
        func pose(_ p: CGPoint) -> Pose {
            // The more it's pulled the smaller it gets, and what he holds stays under his finger.
            let down = p.y - first.y, w = from.w * (1 - 0.5 * min(max(down / h, 0), 1)), y = down < 0 && !closing ? first.y + down / 8 : p.y
            return Pose(x: p.x - grip.x * w + w / 2, y: y - grip.y * w, w: w)
        }
        switch pan.state {
        case .began:
            page?.endEditing(true)
            from = now; first = at
            grip = CGPoint(x: (at.x - (from.x - from.w / 2)) / from.w, y: (at.y - from.y) / from.w)
            takeFace(); hold(from)
        case .changed: hold(pose(at))
        case .ended, .cancelled, .failed:
            let v = pan.velocity(in: container), p = pose(at), ahead = pose(CGPoint(x: at.x + v.x / 128, y: at.y + v.y / 128))
            let quick = Pose(x: (ahead.x - p.x) * 128, y: (ahead.y - p.y) * 128, w: (ahead.w - p.w) * 128)
            held = p
            let away = pan.state == .ended && Motion.rest(from: at.y - first.y, speed: v.y) + (stands.width - from.w) > h / 5
            if away { closing = false; close(speed: quick); wants(false) } else { closing = false; page?.isUserInteractionEnabled = true; fly(to: open_, speed: quick); wants(true) }
        default: break
        }
    }

    /// Beside the card it closes it; on its way back a tap turns it round.
    @objc private func tapped() { wants(closing) }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { g !== tap || closing || touch.view === shade }

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        guard g === pan, let container, let page else { return true }
        if leg != nil { return true }
        let v = pan.velocity(in: container)
        guard v.y > 0, v.y > abs(v.x) else { return false }
        // A list that isn't at its top scrolls. So does what's being slid.
        var u = page.hitTest(pan.location(in: page), with: nil)
        while let now = u, now !== page {
            if now is UISlider { return false }
            if let s = now as? UIScrollView, s.contentOffset.y > -s.adjustedContentInset.top + 0.5 { return false }
            u = now.superview
        }
        return u != nil
    }
    /// A list waits to hear that this isn't a pull on the card, which is at once unless it's at its top and pulled down.
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool { g === pan && other is UIPanGestureRecognizer && other.view is UIScrollView }
}
#endif
