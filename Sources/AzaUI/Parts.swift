import SwiftUI

public extension Font {
    /// SF Pro, heavy and condensed: a number to read from across a room.
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).width(.condensed) }
}

/// One number as large as `size`, or as the space allows. Grows with the text size, never past its frame.
public struct BigNumber: View {
    let value: String
    @ScaledMetric private var size: CGFloat
    public init(_ value: String, size: CGFloat) { self.value = value; _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle) }
    public var body: some View { Text(value).font(.number(size)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.3).contentTransition(.numericText()) }
}

/// What just happened, and taking it back.
public struct Toast: Equatable, Sendable {
    let id = UUID(), title: String, undo: (@MainActor @Sendable () -> Void)?
    public init(_ title: String, undo: (@MainActor @Sendable () -> Void)? = nil) { self.title = title; self.undo = undo }
    public nonisolated static func == (a: Self, b: Self) -> Bool { a.id == b.id }
}
public extension View {
    /// Shows the message over the bottom bar for four seconds.
    func toast(_ toast: Binding<Toast?>) -> some View { modifier(Toasts(toast: toast)) }
}
private struct Toasts: ViewModifier {
    @Binding var toast: Toast?
    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let toast {
                HStack(spacing: 4) {
                    Text(toast.title).padding(.leading, 18).padding(.trailing, toast.undo == nil ? 18 : 0)
                    if let undo = toast.undo { Button("Undo") { undo(); self.toast = nil }.bold().padding(.horizontal, 14).frame(minHeight: 44).contentShape(.rect).buttonStyle(.plain).foregroundStyle(.tint) }
                }
                .frame(minHeight: 48).glassEffect(.regular, in: .capsule).padding(.bottom, 12)
                .transition(.move(edge: .bottom).combined(with: .opacity)).id(toast.id)
                .task(id: toast.id) { AccessibilityNotification.Announcement(toast.title).post(); try? await Task.sleep(for: .seconds(4)); if !Task.isCancelled, self.toast == toast { self.toast = nil } }
            }
        }
        .animation(.snappy, value: toast)
    }
}

/// Where a song or book is, on a line you can grab anywhere: 44 points to touch, 7 to see. While it plays, one
/// animation carries the line to the end and the times change once a second; nothing else runs.
public struct Scrub: View {
    let position, duration: Double, playing: Bool, marks: [Double], seek: (Double) -> Void
    @State private var held: Double?
    @State private var shown = 0.0
    public init(position: Double, duration: Double, playing: Bool = false, marks: [Double] = [], seek: @escaping (Double) -> Void) {
        self.position = position; self.duration = max(duration, 0.001); self.playing = playing; self.marks = marks; self.seek = seek
    }

    public var body: some View {
        VStack(spacing: 0) {
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(.tertiary)
                    Capsule().fill(.primary).scaleEffect(x: (held ?? shown) / duration, anchor: .leading)
                    ForEach(marks, id: \.self) { m in Rectangle().fill(.background).frame(width: 2).offset(x: g.size.width * m / duration) }
                }
                .clipShape(.capsule).frame(height: held == nil ? 7 : 13).frame(maxHeight: .infinity).contentShape(.rect)
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { held = min(max($0.location.x / g.size.width, 0), 1) * duration }
                    .onEnded { _ in if let held { shown = held; seek(held) }; held = nil })
            }
            .frame(height: 44)
            TimelineView(.periodic(from: .now, by: playing && held == nil ? 1 : 3600)) { _ in
                HStack { Text(Self.time(held ?? position)); Spacer(); Text("-" + Self.time(duration - (held ?? position))) }.font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            .padding(.top, -8)
        }
        .animation(.snappy(duration: 0.2), value: held == nil)
        .sensoryFeedback(.selection, trigger: held == nil)
        .onChange(of: [position, playing ? 1 : 0], initial: true) { move() }
        .accessibilityElement().accessibilityLabel("Position").accessibilityValue("\(Int(position)) seconds").accessibilityIdentifier("scrub")
        .accessibilityAdjustableAction { seek(min(max(position + ($0 == .increment ? 15 : -15), 0), duration)) }
    }

    private func move() {
        shown = position
        if playing { withAnimation(.linear(duration: max(0, duration - position))) { shown = duration } }
    }

    nonisolated static func time(_ seconds: Double) -> String {
        let s = max(0, Int(seconds)), m = s / 60 % 60
        return s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, m, s % 60) : String(format: "%d:%02d", m, s % 60)
    }
}
