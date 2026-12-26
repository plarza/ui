#if os(macOS)
import AppKit
import SwiftUI

/// A page that scrolls on the Mac. What's on it is laid out once; scrolling moves it and asks SwiftUI nothing, where its own
/// ScrollView goes through the whole page at every step. Rows still change by themselves, and the page grows with them.
struct Glide<Content: View>: NSViewRepresentable {
    var place: SettingsPage.Place?
    /// The last group, marked when the page ends before it gets to the top.
    var last: String?
    var top: CGFloat = Space.x16
    @ViewBuilder let content: Content

    /// All the room there is. Unasked, SwiftUI measures everything on the page to find that out, at every frame of whatever
    /// moves beside it.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: GlideView, context: Context) -> CGSize? { proposal.replacingUnspecifiedDimensions(by: CGSize(width: Measure.page, height: Measure.page)) }
    func makeNSView(context: Context) -> GlideView { GlideView(top: top, place: place) }
    func updateNSView(_ v: GlideView, context: Context) {
        v.last = last
        withTransaction(context.transaction) { v.show(AnyView(content.environment(\.self, context.environment))) }
    }
}

final class GlideView: NSScrollView {
    @Observable final class Room { var width: CGFloat = 0 }
    private struct Sheet: View {
        let page: AnyView, room: Room, grown: (CGFloat) -> Void
        var body: some View {
            page.frame(width: room.width).fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { grown($0) }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    /// AppKit tells whatever scrolls that it has moved, at every frame, and SwiftUI lays the whole page out again to hear that
    /// nothing changed. While it glides that waits; once it's still it's done, once.
    private final class Host: NSHostingView<Sheet?> {
        var gliding = false { didSet { if !gliding, oldValue { needsLayout = true } } }
        private var laid = NSSize.zero
        override func layout() {
            if gliding, bounds.size == laid { return }
            laid = bounds.size
            super.layout()
        }
    }

    private let room = Room(), host: Host, place: SettingsPage.Place?
    private var watches: [NSObjectProtocol] = []
    var last: String?

    init(top: CGFloat, place: SettingsPage.Place?) {
        host = Host(rootView: nil); self.place = place
        super.init(frame: .zero)
        drawsBackground = false; hasVerticalScroller = false; hasHorizontalScroller = false; horizontalScrollElasticity = .none
        automaticallyAdjustsContentInsets = false; contentInsets = NSEdgeInsets(top: top, left: 0, bottom: 0, right: 0)
        host.sizingOptions = []; host.safeAreaRegions = []
        documentView = host
        watches = [
            NotificationCenter.default.addObserver(forName: NSScrollView.willStartLiveScrollNotification, object: self, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.host.gliding = true; self?.travelling = false; self?.place?.chosen = nil } },
            NotificationCenter.default.addObserver(forName: NSScrollView.didEndLiveScrollNotification, object: self, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.host.gliding = false } },
        ]
        guard let place else { return }
        contentView.postsBoundsChangedNotifications = true
        watches += [
            NotificationCenter.default.addObserver(forName: NSView.boundsDidChangeNotification, object: contentView, queue: nil) { [weak self] _ in MainActor.assumeIsolated { self?.moved() } },
        ]
        place.travel = { [weak self] id in self?.go(to: id, moving: true) }
    }
    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("not from a file") }
    isolated deinit { watches.forEach(NotificationCenter.default.removeObserver) }

    func show(_ page: AnyView) { host.rootView = Sheet(page: page, room: room) { [weak self] in self?.grown($0) } }

    override func layout() {
        super.layout()
        let width = contentView.bounds.width
        guard width > 0, width != room.width else { return }
        room.width = width
        host.setFrameSize(NSSize(width: width, height: host.frame.height))
    }

    private func grown(_ height: CGFloat) {
        guard height != host.frame.height else { return }
        let first = host.frame.height == 0
        host.setFrameSize(NSSize(width: contentView.bounds.width, height: height))
        if first { contentView.setBoundsOrigin(NSPoint(x: 0, y: -contentInsets.top)) }
        // Asked for before there was a page to go to.
        if let id = place?.pending { place?.pending = nil; go(to: id, moving: false) }
        reflectScrolledClipView(contentView)
    }

    private var end: CGFloat { max(host.frame.height - contentView.bounds.height, -contentInsets.top) }

    private func moved() {
        guard let place, host.frame.height > 0 else { return }
        let y = contentView.bounds.minY, now = place.group(at: y + contentInsets.top)
        if place.at != now { place.at = now }
        if y >= end - 8 { if place.chosen == nil { place.chosen = last } } else if place.chosen == last, !travelling { place.chosen = nil }
    }

    /// On its way to a group.
    private(set) var travelling = false
    private var travels = 0
    private func go(to id: String, moving: Bool) {
        guard host.frame.height > 0, let top = place?.tops[id] else { place?.pending = id; return }
        let to = NSPoint(x: 0, y: min(top - contentInsets.top, end))
        guard moving, window?.isVisible == true else { contentView.setBoundsOrigin(to); reflectScrolledClipView(contentView); return }
        travelling = true; host.gliding = true; travels += 1
        let mine = travels
        // Caught halfway by a finger or another jump, it goes on from there.
        Motion.move.views { self.contentView.animator().setBoundsOrigin(to) } then: { [weak self] in
            // Another jump has taken over, or a finger: that one ends it.
            guard let self, travels == mine, travelling else { return }
            travelling = false; host.gliding = false; reflectScrolledClipView(contentView)
        }
    }
}
#endif
