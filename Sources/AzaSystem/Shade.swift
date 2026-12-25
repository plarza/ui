#if os(iOS)
import SwiftUI

public extension View {
    /// On a sheet's page: the page behind darkens exactly as far as the sheet has grown, frame for frame, on its way in,
    /// under the finger and on its way out. The system's own shade comes in one step. A `Page` in it takes the sheet's ground,
    /// which in dark is a step above black, so its edge shows.
    func shaded() -> some View { environment(\.settingsGround, .sheet).presentationBackground(Color.sheet).background { Shade().frame(width: 0, height: 0).accessibilityHidden(true) }.presentationBackgroundInteraction(.enabled) }
}

private struct Shade: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Driver { Driver() }
    func updateUIViewController(_ c: Driver, context: Context) {}

    final class Driver: UIViewController {
        /// How dark at full size, as the system's.
        private static let depth: CGFloat = 0.2
        private let shade = UIView()
        private var link: CADisplayLink?
        private var last: CGFloat = 0
        private var still = 0
        private var leaving = false
        private var watched: [UIGestureRecognizer] = []

        /// The sheet this page is in.
        private var sheet: UIViewController? {
            var c: UIViewController? = self
            while let up = c?.parent { c = up }
            return c
        }

        override func viewIsAppearing(_ animated: Bool) {
            super.viewIsAppearing(animated)
            guard let container = sheet?.presentationController?.containerView, shade.superview !== container else { return run() }
            // It also takes the touches the page behind would get.
            hush()
            shade.backgroundColor = .black; shade.alpha = 0; shade.frame = container.bounds; shade.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            container.insertSubview(shade, at: 0)
            var v: UIView? = sheet?.view
            while let now = v { for g in now.gestureRecognizers ?? [] where g is UIPanGestureRecognizer { g.addTarget(self, action: #selector(run)); watched.append(g) }; if now === container { break }; v = now.superview }
            run()
        }
        /// On the way back into its button the page's frame says nothing of the movement: the shade goes with the transition
        /// itself then, under the finger too, and comes back with it when he lets it come back.
        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            leaving = true; link?.invalidate(); link = nil
            let taken = sheet?.transitionCoordinator?.animate(alongsideTransition: { [shade] _ in shade.alpha = 0 }) { [weak self] end in
                guard let self else { return }
                leaving = false
                if end.isCancelled { last = 1; shade.alpha = Self.depth; run() }
            }
            // It doesn't always take one along. Never full until the sheet is gone, then away at once.
            if taken != true { leaving = false; last = 0; Motion.move.views { [shade] in shade.alpha = 0 } }
        }
        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            guard sheet?.presentingViewController == nil || sheet?.isBeingDismissed == true else { return }
            link?.invalidate(); link = nil; shade.removeFromSuperview()
            for g in watched { g.removeTarget(self, action: #selector(run)) }
        }

        /// The system lays its own shade over the page behind, inside that page: it comes in one step and stays until long after
        /// the sheet has gone. Known by what it is: an empty black see-through view that covers a page of the presenter.
        private func hush() {
            var page = sheet?.presentingViewController?.view
            while let now = page, let above = now.superview {
                for v in above.subviews where v !== now && v !== shade && v.subviews.isEmpty && !v.isHidden && v.frame.contains(above.bounds) {
                    var white: CGFloat = 1, alpha: CGFloat = 0
                    if v.backgroundColor?.getWhite(&white, alpha: &alpha) == true, white == 0, alpha > 0, alpha < 1 { v.isHidden = true }
                }
                page = above
            }
        }

        /// Goes while something moves and stops by itself: at rest it costs nothing.
        @objc private func run() {
            still = 0
            guard link == nil, !leaving else { return }
            let l = CADisplayLink(target: self, selector: #selector(frame)); l.add(to: .main, forMode: .common); link = l
        }

        @objc private func frame() {
            guard let page = sheet?.view, let container = shade.superview, let drawn = page.layer.presentation(), let room = container.layer.presentation() else { return }
            let now = drawn.convert(drawn.bounds, to: room), full = room.bounds
            // As wide and as high as it will stand: 1. A bubble by the button, or swept nearly away: near 0.
            let rest = page.convert(page.bounds, to: container).minY
            let grown = min(max(now.width / max(page.bounds.width, 1), 0), 1), up = min(max((full.height - now.minY) / max(full.height - rest, 1), 0), 1)
            hush()
            // After a frame that came late it catches up over a few: never in one step.
            let far = last + min(max(grown * up - last, -1 / 8), 1 / 8)
            if abs(far - last) > 0.001 { last = far; still = 0; shade.alpha = far * Self.depth } else { still += 1 }
            if still > 32 { link?.invalidate(); link = nil }
        }
    }
}
#endif
