import AzaTokens
import SwiftUI

/// Theme and accent, kept under the keys the apps already have.
@MainActor @Observable public final class Appearance {
    public static let shared = Appearance()

    /// OLED Dark is the Mac's: dark, with black behind everything. The iPhone's dark is black already.
    public enum Mode: String, CaseIterable, Codable, Sendable, Identifiable {
        case system, light, dark, oledDark
        public var id: Self { self }
        public var title: String { self == .oledDark ? "OLED Dark" : rawValue.capitalized }
        public static var choices: [Mode] {
            #if os(macOS)
            allCases
            #else
            [.system, .light, .dark]
            #endif
        }
    }

    public var mode: Mode { didSet { if mode != oldValue { defaults.set(mode.rawValue, forKey: "appearance"); apply() } } }
    /// Six hex digits. `standard` is black on light and white on dark.
    public var accent: String { didSet { if accent != oldValue { defaults.set(accent, forKey: "accent") } } }
    public static let standard = "FFFFFF"
    package private(set) var own = standard
    var themes: (light: SystemPalette, dark: SystemPalette)?
    public static let presets = Accents.all.map(\.hex)

    private let defaults: UserDefaults
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        mode = defaults.string(forKey: "appearance").flatMap(Mode.init) ?? .system
        accent = defaults.string(forKey: "accent") ?? Self.standard
    }

    /// The app's own accent, until one is picked.
    package func start(accent: String) {
        own = accent
        defaults.register(defaults: ["accent": accent])
        self.accent = defaults.string(forKey: "accent") ?? accent
        apply()
    }

    /// For text, symbols and thin lines: the accent, darkened on light grounds until it reads (lime on white is 1.4 to 1).
    public var tint: Color {
        guard accent != Self.standard, let c = RGBA(hex: accent) else { return .primary }
        return Color(light: c.readable(on: .white), dark: c.readable(on: .black))
    }
    /// For a large fill, as it was picked. `onFill` is what reads on it.
    public var fill: Color { accent == Self.standard ? .primary : Color(RGBA(hex: accent) ?? .black) }
    public var onFill: Color { accent == Self.standard ? ground : Color((RGBA(hex: accent) ?? .black).label) }
    package var ground: Color {
        #if os(macOS)
        Color(nsColor: .windowBackgroundColor)
        #else
        Color(uiColor: .systemBackground)
        #endif
    }

    // MARK: Sync

    private struct Saved: Codable { var mode: Mode, accent: String }
    public var snapshot: Data { (try? JSONEncoder().encode(Saved(mode: mode, accent: accent))) ?? Data() }
    public func restore(_ snapshot: Data) throws {
        let saved = try JSONDecoder().decode(Saved.self, from: snapshot)
        guard RGBA(hex: saved.accent) != nil else { throw CocoaError(.coderInvalidValue) }
        (mode, accent) = (saved.mode, saved.accent)
    }

    /// On the windows, not `preferredColorScheme`: that doesn't reach a sheet already open.
    public func apply() {
        #if os(macOS)
        NSApplication.shared.appearance = switch mode { case .system: nil; case .light: NSAppearance(named: .aqua); case .dark, .oledDark: NSAppearance(named: .darkAqua) }
        #else
        let style: UIUserInterfaceStyle = switch mode { case .system: .unspecified; case .light: .light; case .dark, .oledDark: .dark }
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            let windows = scene.windows.filter { !($0 is Reveal) && $0.overrideUserInterfaceStyle != style }
            guard !windows.isEmpty else { continue }
            let reveal = scene.activationState == .foregroundActive ? Reveal(over: scene, from: touched) : nil
            UIView.performWithoutAnimation { for window in windows { window.overrideUserInterfaceStyle = style; window.layoutIfNeeded() } }
            reveal?.open()
        }
        touched = nil
        #endif
    }
    /// Where the choice was made, on the screen: a new look opens from there.
    @ObservationIgnored var touched: CGPoint?
}

#if os(iOS)
/// The old look, status bar and all, lying over the new one, with a hole in it that grows from where it was asked for.
/// On both sides of the edge everything is solid and can be read. It takes no touches, and another change starts from it.
private final class Reveal: UIWindow {
    private static var now: Reveal?
    private let hole = CAShapeLayer(), centre: CGPoint

    init?(over scene: UIWindowScene, from: CGPoint?) {
        let size = scene.screen.bounds.size
        centre = from ?? CGPoint(x: size.width / 2, y: 0)
        super.init(windowScene: scene)
        let old = scene.screen.snapshotView(afterScreenUpdates: false)
        windowLevel = .statusBar + 1; isUserInteractionEnabled = false; frame = scene.screen.bounds; backgroundColor = .clear
        rootViewController = Still(); rootViewController?.view.backgroundColor = .clear; rootViewController?.view.addSubview(old)
        hole.fillRule = .evenOdd; hole.path = path(0); old.layer.mask = hole
        Reveal.now?.isHidden = true
        Reveal.now = self; isHidden = false
    }
    required init?(coder: NSCoder) { nil }

    func open() {
        let far = [CGPoint.zero, CGPoint(x: bounds.maxX, y: 0), CGPoint(x: 0, y: bounds.maxY), CGPoint(x: bounds.maxX, y: bounds.maxY)].map { hypot($0.x - centre.x, $0.y - centre.y) }.max() ?? 0
        // From the next frame, when the new look is drawn under it.
        DispatchQueue.main.async { [self] in
            CATransaction.begin(); CATransaction.setCompletionBlock { [weak self] in guard let self else { return }; isHidden = true; if Reveal.now === self { Reveal.now = nil } }
            if Motion.reduced {
                let a = CABasicAnimation(keyPath: "opacity"); a.fromValue = 1; a.toValue = 0; a.duration = Springs.quick.duration; layer.opacity = 0; layer.add(a, forKey: nil)
            } else {
                let a = CASpringAnimation(perceptualDuration: Springs.move.duration, bounce: 0)
                a.keyPath = "path"; a.fromValue = hole.path; a.toValue = path(far); a.duration = a.settlingDuration
                hole.path = path(far); hole.add(a, forKey: nil)
            }
            CATransaction.commit()
        }
    }
    private func path(_ r: CGFloat) -> CGPath {
        let p = CGMutablePath(); p.addRect(bounds); p.addEllipse(in: CGRect(x: centre.x - r, y: centre.y - r, width: 2 * r, height: 2 * r)); return p
    }
    /// It must not have a say in the status bar.
    private final class Still: UIViewController { override var childForStatusBarStyle: UIViewController? { nil } }
}
#endif

public extension Color {
    nonisolated init(_ c: RGBA) { self.init(.sRGB, red: c.red, green: c.green, blue: c.blue, opacity: c.alpha) }
    nonisolated init(light: RGBA, dark: RGBA) {
        #if os(macOS)
        self.init(nsColor: NSColor(name: nil) { NSColor(Color($0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light)) })
        #else
        self.init(uiColor: UIColor { UIColor(Color($0.userInterfaceStyle == .dark ? dark : light)) })
        #endif
    }
}

/// Theme and accent, as a section of the app's settings `Form`.
public struct AppearanceSection: View {
    @State private var appearance = Appearance.shared
    @Namespace private var ring
    private static let presets = [(Appearance.standard, "Black and white"), ("FF375F", "Pink"), ("FF9F0A", "Orange"), ("30D158", "Green"), ("0A84FF", "Blue"), ("5E5CE6", "Indigo")]
    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Theme").foregroundStyle(.primary.opacity(0.6))
                Spacer()
                Picker("Theme", selection: $appearance.mode) { ForEach(Appearance.Mode.choices) { Text($0.title).tag($0) } }
                    .pickerStyle(.segmented).labelsHidden().fixedSize().accessibilityIdentifier("theme")
            }
            .frame(minHeight: 50)
            Divider().opacity(0.5)
            HStack(spacing: 0) {
                ForEach(choices, id: \.0) { hex, name in swatch(hex, name) }
                ColorPicker("Custom colour", selection: Binding { appearance.fill } set: { appearance.accent = $0.hex }, supportsOpacity: false)
                    .labelsHidden().frame(maxWidth: .infinity)
            }
            .padding(.vertical, 12)
            .accessibilityElement(children: .contain).accessibilityLabel("Colour").accessibilityIdentifier("accent")
        }
        .padding(.horizontal, 16)
        .glassEffect(.regular, in: .rect(cornerRadius: 24))
        .controlRow()
        .sensoryFeedback(.selection, trigger: appearance.mode).sensoryFeedback(.selection, trigger: appearance.accent)
    }

    private func swatch(_ hex: String, _ name: String) -> some View {
        let chosen = appearance.accent == hex
        return Button { withAnimation(.spring(duration: 0.4, bounce: 0.3)) { appearance.accent = hex } } label: {
            Circle().fill(hex == Appearance.standard ? Color(light: RGBA(hex: "000000")!, dark: RGBA(hex: "FFFFFF")!) : Color(RGBA(hex: hex) ?? .black)).frame(width: 30, height: 30).padding(4)
                .overlay { if chosen { Circle().stroke(.primary, lineWidth: 2).matchedGeometryEffect(id: "ring", in: ring) } }
                .frame(maxWidth: .infinity).contentShape(Rectangle().inset(by: -3))
        }
        .buttonStyle(.plain).accessibilityLabel(name).accessibilityIdentifier("accent.\(hex)").accessibilityAddTraits(chosen ? .isSelected : [])
    }

    /// The app's own colour comes first, so it can always be had back.
    private var choices: [(String, String)] { (Self.presets.contains { $0.0 == appearance.own } ? [] : [(appearance.own, "The app’s own")]) + Self.presets }
}

public extension Color {
    /// Six hex digits, as a colour is kept.
    var hex: String {
        let c = resolve(in: EnvironmentValues()), byte = { (x: Float) in UInt32((min(max(x, 0), 1) * 255).rounded()) }
        return RGBA(byte(c.red) << 24 | byte(c.green) << 16 | byte(c.blue) << 8 | 0xFF).hex
    }
}
