// Made from tokens.json by scripts/tokens.ts. Do not edit.

/// The colours a theme fills.
public struct Palette: Hashable, Sendable {
    public let main: RGBA
    public let raised: RGBA
    public let sunken: RGBA
    public let float: RGBA
    public let hover: RGBA
    public let active: RGBA
    public let line: RGBA
    public let lineStrong: RGBA
    public let fg: RGBA
    public let muted: RGBA
    public let subtle: RGBA
    public let accent: RGBA
    public let mention: RGBA
    public let danger: RGBA
    public let success: RGBA
    public let warning: RGBA
    public let mine: RGBA
    public let mineFg: RGBA
    public let accentFg: RGBA?
}

public extension Theme {
    static let light: [Theme] = [
        Theme(id: "default", name: "Default", isDark: false, palette: Palette(main: RGBA(0xFFFFFFFF), raised: RGBA(0xF1F1F4FF), sunken: RGBA(0xF2F2F5FF), float: RGBA(0xFFFFFFFF), hover: RGBA(0x00000009), active: RGBA(0x00000011), line: RGBA(0x00000012), lineStrong: RGBA(0x0000001F), fg: RGBA(0x1D1D1FFF), muted: RGBA(0x5A5A5FFF), subtle: RGBA(0x6E6E73FF), accent: RGBA(0x5865F2FF), mention: RGBA(0x5865F2FF), danger: RGBA(0xE5372BFF), success: RGBA(0x1F9E47FF), warning: RGBA(0xC27C0EFF), mine: RGBA(0x1D1D1FFF), mineFg: RGBA(0xFFFFFFFF), accentFg: nil)),
        Theme(id: "dawn", name: "Rosé Pine Dawn", isDark: false, palette: Palette(main: RGBA(0xFAF4EDFF), raised: RGBA(0xF2E9E1FF), sunken: RGBA(0xF2E9E1FF), float: RGBA(0xFFFAF3FF), hover: RGBA(0x5752790D), active: RGBA(0x5752791A), line: RGBA(0x5752791A), lineStrong: RGBA(0x5752792B), fg: RGBA(0x575279FF), muted: RGBA(0x6A6686FF), subtle: RGBA(0x706C8CFF), accent: RGBA(0xAB5E74FF), mention: RGBA(0x286983FF), danger: RGBA(0xAB5E74FF), success: RGBA(0x286983FF), warning: RGBA(0xB47928FF), mine: RGBA(0xA85D72FF), mineFg: RGBA(0xFFFAF3FF), accentFg: nil)),
        Theme(id: "everforest", name: "Everforest Light", isDark: false, palette: Palette(main: RGBA(0xFDF6E3FF), raised: RGBA(0xEFEBD4FF), sunken: RGBA(0xF0ECD5FF), float: RGBA(0xFFFBEFFF), hover: RGBA(0x5C6A720D), active: RGBA(0x5C6A721A), line: RGBA(0x5C6A721A), lineStrong: RGBA(0x5C6A722B), fg: RGBA(0x5C6A72FF), muted: RGBA(0x606B71FF), subtle: RGBA(0x667377FF), accent: RGBA(0x287F5EFF), mention: RGBA(0x388EBDFF), danger: RGBA(0xEC514EFF), success: RGBA(0x7D8F01FF), warning: RGBA(0xAE7D00FF), mine: RGBA(0x287F5EFF), mineFg: RGBA(0xFFFBEFFF), accentFg: nil)),
        Theme(id: "ayu", name: "Ayu Light", isDark: false, palette: Palette(main: RGBA(0xFCFCFCFF), raised: RGBA(0xEEF0F2FF), sunken: RGBA(0xF0F2F4FF), float: RGBA(0xFFFFFFFF), hover: RGBA(0x5C61660D), active: RGBA(0x5C61661A), line: RGBA(0x5C61661A), lineStrong: RGBA(0x5C61662B), fg: RGBA(0x5C6166FF), muted: RGBA(0x696D73FF), subtle: RGBA(0x6F757CFF), accent: RGBA(0xCD7433FF), mention: RGBA(0x399EE6FF), danger: RGBA(0xE65050FF), success: RGBA(0x569936FF), warning: RGBA(0xB38136FF), mine: RGBA(0xCD7433FF), mineFg: RGBA(0x2B2118FF), accentFg: RGBA(0x2B2118FF))),
        Theme(id: "gruvbox", name: "Gruvbox Material Light", isDark: false, palette: Palette(main: RGBA(0xFBF1C7FF), raised: RGBA(0xF2E5BCFF), sunken: RGBA(0xF4E8BEFF), float: RGBA(0xFDF6D8FF), hover: RGBA(0x6547350D), active: RGBA(0x6547351A), line: RGBA(0x6547351A), lineStrong: RGBA(0x6547352B), fg: RGBA(0x654735FF), muted: RGBA(0x71655AFF), subtle: RGBA(0x7F6A5AFF), accent: RGBA(0xAE5409FF), mention: RGBA(0x45707AFF), danger: RGBA(0xC14A4AFF), success: RGBA(0x6C782EFF), warning: RGBA(0xB47109FF), mine: RGBA(0xAE5409FF), mineFg: RGBA(0xFBF1C7FF), accentFg: nil)),
        Theme(id: "one", name: "One Light", isDark: false, palette: Palette(main: RGBA(0xFAFAFAFF), raised: RGBA(0xECECEDFF), sunken: RGBA(0xEEEEEFFF), float: RGBA(0xFFFFFFFF), hover: RGBA(0x383A420D), active: RGBA(0x383A421A), line: RGBA(0x383A421A), lineStrong: RGBA(0x383A422B), fg: RGBA(0x383A42FF), muted: RGBA(0x5F626CFF), subtle: RGBA(0x71737BFF), accent: RGBA(0x3C71E3FF), mention: RGBA(0xA626A4FF), danger: RGBA(0xE45649FF), success: RGBA(0x4B974AFF), warning: RGBA(0xB57C01FF), mine: RGBA(0x3C71E3FF), mineFg: RGBA(0xFFFFFFFF), accentFg: nil)),
    ]
    static let dark: [Theme] = [
        Theme(id: "default", name: "Default", isDark: true, palette: Palette(main: RGBA(0x0F0F11FF), raised: RGBA(0x232326FF), sunken: RGBA(0x2A2A2DFF), float: RGBA(0x2C2C2EFF), hover: RGBA(0xFFFFFF0D), active: RGBA(0xFFFFFF1F), line: RGBA(0xFFFFFF17), lineStrong: RGBA(0xFFFFFF26), fg: RGBA(0xF2F2F7FF), muted: RGBA(0xAEAEB2FF), subtle: RGBA(0x8E8E93FF), accent: RGBA(0x7983F5FF), mention: RGBA(0x7983F5FF), danger: RGBA(0xFF5D52FF), success: RGBA(0x30D158FF), warning: RGBA(0xFFD60AFF), mine: RGBA(0xF2F2F7FF), mineFg: RGBA(0x0F0F11FF), accentFg: RGBA(0x0F0F11FF))),
        Theme(id: "oled", name: "OLED", isDark: true, palette: Palette(main: RGBA(0x000000FF), raised: RGBA(0x0F0F11FF), sunken: RGBA(0x060607FF), float: RGBA(0x0D0D0EFF), hover: RGBA(0xFFFFFF0F), active: RGBA(0xFFFFFF1A), line: RGBA(0xFFFFFF1A), lineStrong: RGBA(0xFFFFFF29), fg: RGBA(0xF2F2F7FF), muted: RGBA(0xAEAEB2FF), subtle: RGBA(0x8E8E93FF), accent: RGBA(0x7983F5FF), mention: RGBA(0x7983F5FF), danger: RGBA(0xFF5D52FF), success: RGBA(0x30D158FF), warning: RGBA(0xFFD60AFF), mine: RGBA(0xF2F2F7FF), mineFg: RGBA(0x000000FF), accentFg: RGBA(0x0F0F11FF))),
        Theme(id: "rosepine", name: "Rosé Pine", isDark: true, palette: Palette(main: RGBA(0x191724FF), raised: RGBA(0x26233AFF), sunken: RGBA(0x221F33FF), float: RGBA(0x1F1D2EFF), hover: RGBA(0xE0DEF40D), active: RGBA(0xE0DEF41A), line: RGBA(0xE0DEF414), lineStrong: RGBA(0xE0DEF426), fg: RGBA(0xE0DEF4FF), muted: RGBA(0xC4C1DCFF), subtle: RGBA(0x908CAAFF), accent: RGBA(0xC4A7E7FF), mention: RGBA(0x9CCFD8FF), danger: RGBA(0xEB6F92FF), success: RGBA(0x9CCFD8FF), warning: RGBA(0xF6C177FF), mine: RGBA(0xEBBCBAFF), mineFg: RGBA(0x191724FF), accentFg: RGBA(0x191724FF))),
        Theme(id: "kanagawa", name: "Kanagawa", isDark: true, palette: Palette(main: RGBA(0x1F1F28FF), raised: RGBA(0x2A2A37FF), sunken: RGBA(0x2A2A37FF), float: RGBA(0x252530FF), hover: RGBA(0xDCD7BA0D), active: RGBA(0xDCD7BA1A), line: RGBA(0xDCD7BA14), lineStrong: RGBA(0xDCD7BA26), fg: RGBA(0xDCD7BAFF), muted: RGBA(0xC8C093FF), subtle: RGBA(0x8A8980FF), accent: RGBA(0x7E9CD8FF), mention: RGBA(0xE6C384FF), danger: RGBA(0xE46876FF), success: RGBA(0x98BB6CFF), warning: RGBA(0xE6C384FF), mine: RGBA(0x7E9CD8FF), mineFg: RGBA(0x1F1F28FF), accentFg: RGBA(0x1F1F28FF))),
        Theme(id: "gruvbox", name: "Gruvbox Material", isDark: true, palette: Palette(main: RGBA(0x282828FF), raised: RGBA(0x3C3836FF), sunken: RGBA(0x32302FFF), float: RGBA(0x32302FFF), hover: RGBA(0xD4BE980D), active: RGBA(0xD4BE981A), line: RGBA(0xD4BE9817), lineStrong: RGBA(0xD4BE9829), fg: RGBA(0xD4BE98FF), muted: RGBA(0xBDAE93FF), subtle: RGBA(0x9C8C7AFF), accent: RGBA(0xE78A4EFF), mention: RGBA(0xD8A657FF), danger: RGBA(0xEA6962FF), success: RGBA(0xA9B665FF), warning: RGBA(0xD8A657FF), mine: RGBA(0xD8A657FF), mineFg: RGBA(0x282828FF), accentFg: RGBA(0x282828FF))),
        Theme(id: "nord", name: "Nord", isDark: true, palette: Palette(main: RGBA(0x2E3440FF), raised: RGBA(0x3B4252FF), sunken: RGBA(0x3B4252FF), float: RGBA(0x353C4AFF), hover: RGBA(0xECEFF40D), active: RGBA(0xECEFF41A), line: RGBA(0xECEFF417), lineStrong: RGBA(0xECEFF429), fg: RGBA(0xECEFF4FF), muted: RGBA(0xD8DEE9FF), subtle: RGBA(0x9AA5BAFF), accent: RGBA(0x88C0D0FF), mention: RGBA(0xEBCB8BFF), danger: RGBA(0xC7767DFF), success: RGBA(0xA3BE8CFF), warning: RGBA(0xEBCB8BFF), mine: RGBA(0x88C0D0FF), mineFg: RGBA(0x2E3440FF), accentFg: RGBA(0x2E3440FF))),
    ]
}

/// Points between things.
public enum Space {
    public static let x2: Double = 2
    public static let x4: Double = 4
    public static let x8: Double = 8
    public static let x16: Double = 16
    public static let x32: Double = 32
    public static let x64: Double = 64
}

/// Corners. A shape inside another is rounder by nothing and smaller by the gap between them.
public enum Corner {
    public static let small: Double = 8
    public static let medium: Double = 16
    public static let large: Double = 32
}

/// The colours an app can be given, in the order they're offered. The first is black on light and white on dark.
public enum Accents {
    public static let all = [(hex: "FFFFFF", name: "Black and white"), (hex: "FF375F", name: "Pink"), (hex: "FF9F0A", name: "Orange"), (hex: "30D158", name: "Green"), (hex: "12B8B4", name: "Teal"), (hex: "0A84FF", name: "Blue"), (hex: "5E5CE6", name: "Indigo")]
}

/// Sizes for a pointer; a finger's are iOS's own text styles, which grow with the text size.
public enum PointerType {
    public static let title = (size: 26.0, bold: true, semibold: false)
    public static let heading = (size: 17.0, bold: false, semibold: true)
    public static let label = (size: 12.0, bold: false, semibold: true)
    public static let body = (size: 14.0, bold: false, semibold: false)
    public static let strong = (size: 14.0, bold: false, semibold: true)
    public static let detail = (size: 13.0, bold: false, semibold: false)
    public static let note = (size: 12.0, bold: false, semibold: false)
    public static let badge = (size: 10.0, bold: false, semibold: true)
}

/// What rows, cards and pages measure, for a finger and for a pointer.
public enum Measures {
    public static let edge = (finger: 16.0, pointer: 24.0)
    public static let inset = (finger: 16.0, pointer: 16.0)
    public static let row = (finger: 56.0, pointer: 40.0)
    public static let symbol = (finger: 28.0, pointer: 20.0)
    public static let card = (finger: 28.0, pointer: 16.0)
    public static let token = (finger: 36.0, pointer: 26.0)
    public static let gap = (finger: 24.0, pointer: 24.0)
    public static let page = (finger: 640.0, pointer: 640.0)
}

/// The springs everything moves with: how long, and how far past.
public enum Springs {
    public static let touch = (duration: 0.128, bounce: 0.00)
    public static let quick = (duration: 0.256, bounce: 0.00)
    public static let move = (duration: 0.512, bounce: 0.00)
    public static let lively = (duration: 0.512, bounce: 0.25)
}

/// The colours a page is made of: light; dim, the Mac's and the web's dark; and dark, on black.
public struct SystemPalette: Hashable, Sendable {
    public var ground, card, raised, ink, quiet, faint, line, press, good, warn, bad, sheet: RGBA
    public init(ground: RGBA, card: RGBA, raised: RGBA, ink: RGBA, quiet: RGBA, faint: RGBA, line: RGBA, press: RGBA, good: RGBA, warn: RGBA, bad: RGBA, sheet: RGBA) { self.ground = ground; self.card = card; self.raised = raised; self.ink = ink; self.quiet = quiet; self.faint = faint; self.line = line; self.press = press; self.good = good; self.warn = warn; self.bad = bad; self.sheet = sheet }
    public static let light = SystemPalette(ground: RGBA(0xFFFFFFFF), card: RGBA(0xEFEFF2FF), raised: RGBA(0xFFFFFFFF), ink: RGBA(0x1D1D1FFF), quiet: RGBA(0x606066FF), faint: RGBA(0xB4B4BAFF), line: RGBA(0x0000001A), press: RGBA(0x00000012), good: RGBA(0x17742FFF), warn: RGBA(0x9A5B00FF), bad: RGBA(0xC4231AFF), sheet: RGBA(0xFFFFFFFF))
    public static let dim = SystemPalette(ground: RGBA(0x18181AFF), card: RGBA(0x26262AFF), raised: RGBA(0x343438FF), ink: RGBA(0xF5F5F7FF), quiet: RGBA(0xA1A1A8FF), faint: RGBA(0x636369FF), line: RGBA(0xFFFFFF1F), press: RGBA(0xFFFFFF1A), good: RGBA(0x3FCE67FF), warn: RGBA(0xFFB340FF), bad: RGBA(0xFF5F57FF), sheet: RGBA(0x1F1F22FF))
    public static let dark = SystemPalette(ground: RGBA(0x000000FF), card: RGBA(0x1D1D21FF), raised: RGBA(0x2C2C30FF), ink: RGBA(0xF5F5F7FF), quiet: RGBA(0xA1A1A8FF), faint: RGBA(0x5A5A61FF), line: RGBA(0xFFFFFF1F), press: RGBA(0xFFFFFF1A), good: RGBA(0x3FCE67FF), warn: RGBA(0xFFB340FF), bad: RGBA(0xFF5F57FF), sheet: RGBA(0x111113FF))
}

/// Seconds a change takes.
public enum Time {
    public static let quick: Double = 0.128
    public static let move: Double = 0.256
    public static let settle: Double = 0.512
}
