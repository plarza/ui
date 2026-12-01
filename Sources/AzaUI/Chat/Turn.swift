import Foundation
import Observation

extension Chat {
    /// An assistant's turn as it streams in. Each event adds to the last part or starts a new one,
    /// so what's on screen only ever grows. Text arrives in bursts; `parts` lets the text being
    /// written out at an even pace, a little behind, so it reads as written rather than jumping a
    /// line at a time. The further behind it is, the faster it catches up.
    @MainActor @Observable
    public final class Turn {
        /// The ID the finished turn is stored under.
        public let id: String
        /// When the assistant started.
        public let started: Date
        /// The parts so far, as shown.
        public private(set) var parts: [Part] = []
        /// The stream has ended; the text may still be catching up.
        public private(set) var ended = false
        /// When the stream ended, so how long it worked stops counting there.
        public private(set) var finished: Date?

        /// What's arrived of the text being written and isn't shown yet. Each frame moves a tenth
        /// of it into `parts`, so a frame costs what's waiting, not the whole answer.
        private var waiting = ""
        private var pacing: Task<Void, Never>?

        public init(id: String, started: Date = .now) {
            self.id = id
            self.started = started
        }

        /// A new thought.
        public func think() { add(.thought) }

        /// More of the thought under way.
        public func thinking(_ more: String) {
            if parts.last?.kind != .thought { add(.thought) }
            parts[parts.count - 1].text += more
        }

        /// A tool, by what it does, like “Looking at COROS”.
        public func use(_ tool: String) { add(.tool, tool) }

        /// What the last tool looked at, once it's known.
        public func detail(_ detail: String) {
            guard let i = parts.lastIndex(where: { $0.kind == .tool }) else { return }
            parts[i].detail = detail
        }

        /// A new block of text.
        public func say() { add(.text) }

        /// More of the text being written.
        public func write(_ more: String) {
            if parts.last?.kind != .text { add(.text) }
            waiting += more
            pace()
        }

        /// The stream has ended.
        public func end() {
            guard !ended else { return }
            ended = true
            finished = .now
        }

        /// Whether anything is still to come or still to show.
        public var isActive: Bool { !ended || !waiting.isEmpty }

        /// How long it worked: until now while it works, until the stream ended after.
        public var worked: Duration { .seconds(max(0, (finished ?? .now).timeIntervalSince(started))) }

        /// Returns once all the text is shown, so the stored message can take the turn's place.
        public func settle() async {
            while !waiting.isEmpty, !Task.isCancelled {
                // Nothing is writing it out: show the rest at once rather than wait for ever.
                if pacing == nil {
                    return flush()
                }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }

        private func add(_ kind: Part.Kind, _ text: String = "") {
            flush()
            // A part that never got anything gives way to what comes next.
            if let last = parts.last, last.kind != .tool, last.text.isEmpty { parts.removeLast() }
            parts.append(Part(id: parts.count, kind: kind, text: text))
        }

        /// Shows all of the text being written before another part starts.
        private func flush() {
            if let i = parts.lastIndex(where: { $0.kind == .text }) { parts[i].text += waiting }
            waiting = ""
        }

        private func pace() {
            guard pacing == nil else { return }
            pacing = Task { [weak self] in
                while let self, !Task.isCancelled {
                    guard !self.waiting.isEmpty, let i = self.parts.indices.last, self.parts[i].kind == .text else { break }
                    // A tenth of what's waiting each frame, at least one character.
                    let next = self.waiting.prefix(max(1, (self.waiting.count + 9) / 10))
                    self.parts[i].text += next
                    self.waiting.removeFirst(next.count)
                    try? await Task.sleep(for: .milliseconds(16))
                }
                self?.pacing = nil
            }
        }
    }
}
