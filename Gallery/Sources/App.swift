import SwiftUI

enum Direction: String, CaseIterable { case plane, ledger, folio, stage }
enum Screen: String, CaseIterable { case chat, mail, coach, stream }

/// Opens at `-direction plane -screen chat`, or on a list of everything.
struct Shown: View {
    let direction: Direction, screen: Screen
    @State private var run = Run()
    var body: some View {
        Group {
            switch (direction, screen) {
            case (.plane, .chat): PlaneChat()
            case (.plane, .mail): PlaneMail()
            case (.plane, .coach): PlaneCoach()
            case (.plane, .stream): PlaneStream()
            case (.ledger, .chat): LedgerChat()
            case (.ledger, .mail): LedgerMail()
            case (.ledger, .coach): LedgerCoach()
            case (.ledger, .stream): LedgerStream()
            case (.folio, .chat): FolioChat()
            case (.folio, .mail): FolioMail()
            case (.folio, .coach): FolioCoach()
            case (.folio, .stream): FolioStream()
            case (.stage, .chat): StageChat()
            case (.stage, .mail): StageMail()
            case (.stage, .coach): StageCoach()
            case (.stage, .stream): StageStream()
            }
        }
        .environment(run)
        .task {
            // For recording the motion: presses Done by itself.
            guard UserDefaults.standard.bool(forKey: "play") else { return }
            for _ in 0..<2 { try? await Task.sleep(for: .seconds(2)); NotificationCenter.default.post(name: .pressDone, object: nil) }
        }
    }
}
extension Notification.Name { static let pressDone = Notification.Name("pressDone") }

#if os(iOS)
import UIKit

struct Index: View {
    @State private var open: Pick?
    struct Pick: Identifiable { let direction: Direction, screen: Screen; var id: String { direction.rawValue + screen.rawValue } }
    var body: some View {
        List(Direction.allCases, id: \.self) { d in
            Section(d.rawValue.capitalized) { ForEach(Screen.allCases, id: \.self) { s in Button(s.rawValue.capitalized) { open = Pick(direction: d, screen: s) } } }
        }
        .fullScreenCover(item: $open) { p in Shown(direction: p.direction, screen: p.screen) }
    }
}

final class Host: UIHostingController<AnyView> {
    var style = UIStatusBarStyle.default
    override var preferredStatusBarStyle: UIStatusBarStyle { style }
}

@main final class Delegate: UIResponder, UIApplicationDelegate {
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool { registerFonts(); return true }
    func application(_ a: UIApplication, configurationForConnecting s: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: s.role); c.delegateClass = Scene.self; return c
    }
}
final class Scene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var queue: [[String]] = []
    /// `design.screen.look`, each a tap after the last.
    @objc private func advance() {
        guard !queue.isEmpty, let window else { return }
        let n = queue.removeFirst(), key = n[0] + "." + n[1], host = Host(rootView: round2(n[0], n[1]) ?? AnyView(Color.red))
        host.style = lightBar.contains(key) ? .lightContent : darkBar.contains(key) ? .darkContent : .default
        window.overrideUserInterfaceStyle = n[2] == "dark" ? .dark : .light
        window.rootViewController = host
    }
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        let args = UserDefaults.standard, window = UIWindow(windowScene: scene as! UIWindowScene)
        if let d = args.string(forKey: "direction").flatMap(Direction.init), let s = args.string(forKey: "screen").flatMap(Screen.init) {
            let host = Host(rootView: AnyView(Shown(direction: d, screen: s)))
            // A stage carries its own colour, the same in light and dark.
            if d == .stage { host.style = s == .coach ? .darkContent : .lightContent }
            window.rootViewController = host
        } else if let list = args.string(forKey: "list") {
            queue = list.split(separator: ",").map { $0.split(separator: ".").map(String.init) }
            window.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(advance)))
            self.window = window; advance()
        } else if let d = args.string(forKey: "design"), let s = args.string(forKey: "screen"), let view = round2(d, s) {
            let host = Host(rootView: view); if lightBar.contains("\(d).\(s)") { host.style = .lightContent } else if darkBar.contains("\(d).\(s)") { host.style = .darkContent }
            window.rootViewController = host
        } else { window.rootViewController = Host(rootView: AnyView(Index())) }
        if let look = args.string(forKey: "look") { window.overrideUserInterfaceStyle = look == "dark" ? .dark : .light }
        window.makeKeyAndVisible(); self.window = window
        let slow = args.float(forKey: "slow"); if slow > 0 { window.layer.speed = 1 / slow }
    }
}
#else
import AppKit

/// Can't take the keyboard, whatever happens.
final class Still: NSWindow { override var canBecomeKey: Bool { false }; override var canBecomeMain: Bool { false } }

/// One window, never activated, behind everything, so it can be captured without taking the screen.
@main enum Main {
    static func main() {
        registerFonts()
        let app = NSApplication.shared; app.setActivationPolicy(.accessory)
        let args = UserDefaults.standard, d = args.string(forKey: "direction").flatMap(Direction.init) ?? .plane
        let window = Still(contentRect: NSRect(x: 0, y: 0, width: 1180, height: 740), styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true; window.titleVisibility = .hidden
        window.appearance = NSAppearance(named: args.string(forKey: "look") == "dark" ? .darkAqua : .aqua)
        let view: AnyView
        if let design = args.string(forKey: "design"), let made = round2(design, args.string(forKey: "screen") ?? "mac") { view = made } else {
            view = switch d { case .plane: AnyView(PlaneMac()); case .ledger: AnyView(LedgerMac()); case .folio: AnyView(FolioMac()); case .stage: AnyView(StageMac()) }
        }
        window.contentView = NSHostingView(rootView: view.ignoresSafeArea().frame(width: 1180, height: 740))
        window.orderBack(nil)
        print("window \(window.windowNumber)"); fflush(stdout)
        app.run()
    }
}
#endif
