#if os(macOS)
import AppKit
import SwiftUI

/// Draws its own window into files and ends: works with the screen locked. $SHOTS: `file|width|height;file|width|height`.
struct SelfShot: ViewModifier {
    func body(content: Content) -> some View {
        // As it looks in front: the system greys the switches of a window that isn't.
        content.environment(\.controlActiveState, .key).environment(\.appearsActive, true).task {
            guard let list = ProcessInfo.processInfo.environment["SHOTS"] else { return }
            for shot in list.split(separator: ";") {
                let p = shot.split(separator: "|").map(String.init)
                guard p.count == 3, let w = Double(p[1]), let h = Double(p[2]), let window = NSApp.windows.first(where: { $0.contentView != nil && $0.frame.width > 100 }) else { continue }
                window.setContentSize(NSSize(width: w, height: h))
                try? await Task.sleep(for: .seconds(1.5))
                guard let view = window.contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(filePath: p[0]))
            }
            exit(0)
        }
    }
}
#endif
