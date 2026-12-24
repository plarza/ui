import SwiftUI
import CoreText
#if os(iOS)
import UIKit
typealias NativeColor = UIColor
#else
import AppKit
typealias NativeColor = NSColor
#endif

extension Color {
    init(_ hex: UInt32, _ opacity: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: opacity)
    }
    static func both(_ light: Color, _ dark: Color) -> Color {
        let l = NativeColor(light), d = NativeColor(dark)
        #if os(iOS)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? d : l })
        #else
        return Color(NSColor(name: nil) { $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? d : l })
        #endif
    }
}

/// A variable font at a point on its axes, with tabular figures when asked.
enum Face: String { case onest = "Onest", geist = "Geist", mono = "GeistMono", news = "Newsreader", mona = "MonaSans" }
private var made: [String: Font] = [:]
func face(_ f: Face, _ size: CGFloat, _ weight: CGFloat = 400, width: CGFloat? = nil, optical: CGFloat? = nil, tabular: Bool = false) -> Font {
    let key = "\(f.rawValue) \(size) \(weight) \(width ?? 0) \(optical ?? 0) \(tabular)"
    if let font = made[key] { return font }
    func tag(_ s: String) -> NSNumber { NSNumber(value: s.utf8.reduce(UInt32(0)) { $0 << 8 | UInt32($1) }) }
    var axes = [tag("wght"): weight]
    if let width { axes[tag("wdth")] = width }
    if let optical { axes[tag("opsz")] = optical }
    var traits: [CFString: Any] = [kCTFontNameAttribute: f.rawValue + "-Regular", kCTFontVariationAttribute: axes]
    if tabular { traits[kCTFontFeatureSettingsAttribute] = [[kCTFontOpenTypeFeatureTag: "tnum", kCTFontOpenTypeFeatureValue: 1]] }
    let font = Font(CTFontCreateWithFontDescriptor(CTFontDescriptorCreateWithAttributes(traits as CFDictionary), size, nil))
    made[key] = font
    return font
}
func registerFonts() {
    for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
}

struct Photo: View {
    let name: String
    var body: some View {
        Color.clear.overlay { image.resizable().interpolation(.high).aspectRatio(contentMode: .fill) }.clipped()
    }
    private var image: Image {
        let path = Bundle.main.path(forResource: name, ofType: "png") ?? ""
        #if os(iOS)
        return Image(uiImage: UIImage(contentsOfFile: path) ?? UIImage())
        #else
        return Image(nsImage: NSImage(contentsOfFile: path) ?? NSImage())
        #endif
    }
}

/// Album covers, drawn flat. 0 is Night Ferry.
struct Cover: View {
    var index = 0
    var body: some View {
        Canvas { c, s in
            let w = s.width, h = s.height
            func box(_ x: Double, _ y: Double, _ ww: Double, _ hh: Double, _ color: UInt32) { c.fill(Path(CGRect(x: x * w, y: y * h, width: ww * w, height: hh * h)), with: .color(Color(color))) }
            func dot(_ x: Double, _ y: Double, _ r: Double, _ color: UInt32) { c.fill(Path(ellipseIn: CGRect(x: (x - r) * w, y: y * h - r * w, width: 2 * r * w, height: 2 * r * w)), with: .color(Color(color))) }
            switch index {
            case 0:
                box(0, 0, 1, 1, 0x10263F); box(0, 0.62, 1, 0.38, 0x0A1A2E)
                dot(0.67, 0.33, 0.17, 0xF3E3C3)
                // The ferry: hull, deck, bridge, funnel and lit windows
                c.fill(Path { p in p.move(to: CGPoint(x: 0.12 * w, y: 0.555 * h)); p.addLine(to: CGPoint(x: 0.88 * w, y: 0.555 * h)); p.addLine(to: CGPoint(x: 0.82 * w, y: 0.62 * h)); p.addLine(to: CGPoint(x: 0.17 * w, y: 0.62 * h)); p.closeSubpath() }, with: .color(Color(0xE4572E)))
                box(0.2, 0.495, 0.56, 0.06, 0xF3E3C3); box(0.27, 0.44, 0.34, 0.055, 0xF3E3C3); box(0.34, 0.36, 0.07, 0.08, 0xE4572E)
                for i in 0..<11 { box(0.225 + Double(i) * 0.0475, 0.515, 0.026, 0.02, 0x10263F) }
                for i in 0..<6 { box(0.295 + Double(i) * 0.05, 0.458, 0.026, 0.02, 0x10263F) }
                // The moon and the windows on the water
                for i in 0..<9 { let y = 0.655 + Double(i) * 0.036, half = 0.17 * (1 - Double(i) * 0.085) * (i % 2 == 0 ? 1 : 0.72); box(0.67 - half, y, half * 2, 0.012, 0xF3E3C3) }
                for i in 0..<5 { box(0.2 + Double(i) * 0.012, 0.67 + Double(i) * 0.036, 0.22 - Double(i) * 0.03, 0.01, 0xE4572E) }
            case 1: box(0, 0, 1, 1, 0xF2B8A0); for i in 0..<5 { dot(0.5, 1, 0.62 - Double(i) * 0.12, i % 2 == 0 ? 0xC8452F : 0xF2B8A0) }
            case 2: box(0, 0, 1, 1, 0xDDE3D0); for i in 0..<6 { box(0.12, 0.16 + Double(i) * 0.12, [0.76, 0.5, 0.64, 0.3, 0.7, 0.42][i], 0.05, 0x2F5D46) }
            case 3: box(0, 0, 1, 1, 0xF6C945); box(0.46, 0, 0.08, 1, 0x1C1C1C); dot(0.5, 0.5, 0.2, 0xD43D2A); dot(0.5, 0.5, 0.1, 0xF6C945)
            case 4: box(0, 0, 1, 1, 0x24202E); for i in 0..<4 { for j in 0..<4 { dot(0.2 + Double(i) * 0.2, 0.2 + Double(j) * 0.2, 0.03 + Double((i * 3 + j * 5) % 7) * 0.009, 0xC9B6F2) } }
            default: box(0, 0, 1, 1, 0x2A6F97); c.fill(Path { p in p.move(to: CGPoint(x: 0, y: h)); p.addLine(to: CGPoint(x: 0.4 * w, y: 0.3 * h)); p.addLine(to: CGPoint(x: 0.65 * w, y: 0.65 * h)); p.addLine(to: CGPoint(x: 0.8 * w, y: 0.45 * h)); p.addLine(to: CGPoint(x: w, y: h)); p.closeSubpath() }, with: .color(Color(0xEAF0F2)))
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// An attachment's first page, drawn.
struct PagePreview: View {
    let kind: String
    var body: some View {
        if kind == "PNG" { Cover(index: 5).scaledToFill() } else {
            Canvas { c, s in
                c.fill(Path(CGRect(origin: .zero, size: s)), with: .color(.white))
                let m = s.width * 0.14
                c.fill(Path(CGRect(x: m, y: m, width: s.width * 0.5, height: s.width * 0.07)), with: .color(Color(0x1D1D1F)))
                c.fill(Path(CGRect(x: m, y: m + s.width * 0.14, width: s.width - 2 * m, height: s.width * 0.34)), with: .color(Color(0x10263F)))
                for i in 0..<12 {
                    let y = m + s.width * (0.56 + Double(i) * 0.065)
                    if y < s.height - m * 0.6 { c.fill(Path(CGRect(x: m, y: y, width: (s.width - 2 * m) * (i % 4 == 3 ? 0.6 : 1), height: s.width * 0.022)), with: .color(Color(0xB4B4BA))) }
                }
            }
        }
    }
}

struct Line: Shape {
    let values: [Double]
    func path(in r: CGRect) -> Path {
        let lo = values.min()!, hi = values.max()!
        return Path { p in for (i, v) in values.enumerated() {
            let at = CGPoint(x: r.minX + r.width * Double(i) / Double(values.count - 1), y: r.maxY - r.height * (v - lo) / (hi - lo))
            i == 0 ? p.move(to: at) : p.addLine(to: at)
        } }
    }
}

struct Wave: View {
    let progress: Double, played: Color, rest: Color
    var bar: CGFloat = 2
    var body: some View {
        Canvas { c, s in
            let n = Int(s.width / (bar * 2)), v = Music.wave
            for i in 0..<n {
                let h = max(bar, s.height * v[i * v.count / n])
                c.fill(Path(CGRect(x: Double(i) * bar * 2, y: (s.height - h) / 2, width: bar, height: h)), with: .color(Double(i) / Double(n) < progress ? played : rest))
            }
        }
    }
}

/// A button that only dims.
struct Quiet: ButtonStyle { func makeBody(configuration: Configuration) -> some View { configuration.label.contentShape(.rect).opacity(configuration.isPressed ? 0.55 : 1) } }

struct Symbol: View {
    let name: String; var size: CGFloat = 20; var weight: Font.Weight = .medium
    var body: some View { Image(systemName: name).font(.system(size: size, weight: weight)) }
}
