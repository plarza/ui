import Foundation

/// A colour as red, green, blue and alpha bytes.
public struct RGBA: Hashable, Sendable {
    public let value: UInt32
    public init(_ value: UInt32) { self.value = value }

    /// Six or three hex digits, with or without #.
    public init?(hex: String) {
        var digits = hex.hasPrefix("#") ? hex.dropFirst() : hex[...]
        let doubled = digits.count == 3 ? String(digits.flatMap { [$0, $0] }) : nil
        if let doubled { digits = doubled[...] }
        guard digits.count == 6, let v = UInt32(digits, radix: 16) else { return nil }
        self.init(v << 8 | 0xFF)
    }

    public var hex: String { let s = String(value >> 8, radix: 16, uppercase: true); return String(repeating: "0", count: 6 - s.count) + s }
    public var red: Double { Double(value >> 24) / 255 }
    public var green: Double { Double(value >> 16 & 0xFF) / 255 }
    public var blue: Double { Double(value >> 8 & 0xFF) / 255 }
    public var alpha: Double { Double(value & 0xFF) / 255 }

    /// Black or white, whichever reads better on this colour.
    public var ink: RGBA { contrast(.black) >= contrast(.white) ? .black : .white }
    /// The label on a button or a chosen day filled with this colour: white wherever it has 3 to 1, Apple's and WCAG's
    /// minimum for bold and large text, and black only on lighter colours. So blue and pink keep white, lime takes black.
    public var label: RGBA { contrast(.white) >= 3 ? .white : .black }
    public static let black = RGBA(0x0000_00FF), white = RGBA(0xFFFF_FFFF)

    /// WCAG contrast, ignoring alpha.
    public func contrast(_ other: RGBA) -> Double {
        let a = luminance, b = other.luminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
    /// This colour, or as near to it as reads on `ground`: 4.5 to 1, Apple's minimum for body text.
    public func readable(on ground: RGBA, _ ratio: Double = 4.5) -> RGBA {
        let away = ground.ink
        for step in 0...64 {
            let t = Double(step) / 64, mix = { (a: Double, b: Double) in UInt32(((a + (b - a) * t) * 255).rounded()) }
            let c = RGBA(mix(red, away.red) << 24 | mix(green, away.green) << 16 | mix(blue, away.blue) << 8 | value & 0xFF)
            if c.contrast(ground) >= ratio { return c }
        }
        return away
    }
    private var luminance: Double {
        func linear(_ c: Double) -> Double { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }
}

public struct Theme: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let isDark: Bool
    public let palette: Palette
}
