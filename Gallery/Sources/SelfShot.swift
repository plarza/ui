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
                guard let view = (window.attachedSheet ?? window).contentView, let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(filePath: p[0]))
            }
            // `-leaves escape|w`: that key, given to the sheet itself, never to the keyboard; what came of it goes to $LEFT.
            if let key = UserDefaults.standard.string(forKey: "leaves"), let out = ProcessInfo.processInfo.environment["LEFT"], let main = NSApp.windows.first(where: { $0.attachedSheet != nil }), let sheet = main.attachedSheet {
                let w = key == "w", e = NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: w ? .command : [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: sheet.windowNumber, context: nil, characters: w ? "w" : "\u{1b}", charactersIgnoringModifiers: w ? "w" : "\u{1b}", isARepeat: false, keyCode: w ? 13 : 53)!
                let took = sheet.performKeyEquivalent(with: e); if !took { sheet.sendEvent(e) }
                try? await Task.sleep(for: .seconds(1))
                try? "\(key): \(main.attachedSheet == nil ? "closed" : "still open")".write(toFile: out, atomically: true, encoding: .utf8)
            }
            exit(0)
        }
    }
}
#endif
