#if os(macOS)
import SwiftUI

extension EnvironmentValues {
    /// A sheet's way out stands already.
    @Entry var leaves = false
}

/// A sheet on the Mac has no button of its own to close it. This is one that's seen, at the bottom, and Escape and ⌘W do the same.
/// `SettingsPage` has it in every sheet, whoever opened it; in a window or a tab there's nothing to add.
struct WayOut: ViewModifier {
    /// Known to be a sheet; else it finds out.
    var sheet = false
    @State private var found = false
    @Environment(\.leaves) private var stands
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content.environment(\.leaves, true)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !stands, sheet || found {
                    VStack(spacing: 0) {
                        Hairline()
                        HStack {
                            Spacer()
                            Button { dismiss() } label: { Token(on: true) { Text("Done") } }
                                .buttonStyle(.plain).keyboardShortcut(.cancelAction).accessibilityIdentifier("settings.close")
                        }
                        .padding(.horizontal, Measure.edge).padding(.vertical, 12)
                    }
                    .background { Button("Close") { dismiss() }.keyboardShortcut("w").opacity(0).accessibilityHidden(true) }
                    .background(Color.ground)
                }
            }
            .background { if !sheet, !stands { InSheet(found: $found).accessibilityHidden(true) } }
    }

    private struct InSheet: NSViewRepresentable {
        @Binding var found: Bool
        final class Reader: NSView {
            var found: (Bool) -> Void = { _ in }
            private var watch: NSObjectProtocol?
            // The window is made first and becomes a sheet after.
            override func viewDidMoveToWindow() {
                super.viewDidMoveToWindow()
                if let watch { NotificationCenter.default.removeObserver(watch) }
                watch = window.map { w in NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: w, queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.look() } } }
                look(); DispatchQueue.main.async { [weak self] in self?.look() }
            }
            private func look() { if let window { found(window.isSheet) } }
        }
        func makeNSView(context: Context) -> Reader { let v = Reader(); v.found = { now in if found != now { DispatchQueue.main.async { found = now } } }; return v }
        func updateNSView(_ v: Reader, context: Context) {}
    }
}
#endif
