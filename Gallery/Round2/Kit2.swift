import SwiftUI
import ImageIO

/// A cover, decoded once at the size it is drawn.
private var loaded: [String: CGImage] = [:]
func picture(_ name: String, _ pixels: Int = 1024, ext: String = "jpg") -> CGImage? {
    let key = "\(name) \(pixels)"
    if let hit = loaded[key] { return hit }
    guard let url = Bundle.main.url(forResource: name, withExtension: ext), let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: pixels, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary)
    loaded[key] = image
    return image
}

struct Album: Identifiable, Hashable {
    let title: String, artist: String, year: String, format: String, songs: Int, minutes: Int
    var id: String { title }
    var file: String { title.lowercased().replacingOccurrences(of: " ", with: "-") }
}
let library: [Album] = [
    Album(title: "Night Ferry", artist: "Paper Harbour", year: "2026", format: "FLAC 24/96", songs: 10, minutes: 41),
    Album(title: "Violet Hour", artist: "Juno Adair", year: "2025", format: "FLAC 16/44.1", songs: 2, minutes: 8),
    Album(title: "Small Hours", artist: "Kestrel", year: "2026", format: "FLAC 24/96", songs: 2, minutes: 10),
    Album(title: "Glass Hours", artist: "Mona Vale", year: "2025", format: "FLAC 16/44.1", songs: 3, minutes: 9),
    Album(title: "Still Life", artist: "Ottoline", year: "2026", format: "FLAC 24/96", songs: 2, minutes: 8),
    Album(title: "Undergrowth", artist: "The Understudies", year: "2023", format: "FLAC 16/44.1", songs: 2, minutes: 8),
    Album(title: "Encore", artist: "Vesna", year: "2024", format: "FLAC 16/44.1", songs: 2, minutes: 7),
    Album(title: "Field Notes", artist: "Ines Duarte", year: "2024", format: "FLAC 16/44.1", songs: 2, minutes: 8),
    Album(title: "Kilometre Zero", artist: "Tram 11", year: "2024", format: "FLAC 16/44.1", songs: 2, minutes: 7),
    Album(title: "Blue Bay", artist: "Hana Mori", year: "2025", format: "FLAC 16/44.1", songs: 2, minutes: 8),
    Album(title: "Cradle", artist: "Ivo Lund", year: "2025", format: "FLAC 24/96", songs: 2, minutes: 8),
    Album(title: "Open Mic", artist: "Low Company", year: "2022", format: "FLAC 16/44.1", songs: 2, minutes: 7),
    Album(title: "Barre", artist: "Petite Reine", year: "2023", format: "FLAC 16/44.1", songs: 2, minutes: 6),
    Album(title: "Slack Water", artist: "Paper Harbour", year: "2023", format: "FLAC 16/44.1", songs: 3, minutes: 12),
]
func album(_ t: String) -> Album { library.first { $0.title == t }! }
let ferry = library[0]
/// What plays next: song, album, length.
let upNext: [(String, Album, String)] = [("Salt Road", ferry, "3:48"), ("Lanterns", ferry, "5:02"), ("Violet Hour", album("Violet Hour"), "3:51"), ("Red Sky", album("Small Hours"), "4:47"), ("Undertow", album("Glass Hours"), "3:09"), ("Anemone", album("Still Life"), "3:22"), ("Canopy", album("Undergrowth"), "4:18"), ("Blue Bay", album("Blue Bay"), "3:58"), ("Last Doors", album("Kilometre Zero"), "3:03")]
let verse = ["We left the lamp on the landing", "and the water went out without us", "all the ropes were still tied", "to the place where it was", "Low tide, low tide", "all the boats on their sides", "waiting for the moon to change its mind", "Low tide, low tide", "I can walk to where you are"]

struct Art: View {
    let album: Album; var pixels = 1024
    var body: some View {
        Color.clear.aspectRatio(1, contentMode: .fit).overlay { if let i = picture(album.file, pixels) { Image(decorative: i, scale: 1).resizable().interpolation(.high).scaledToFill() } }.clipped()
    }
}
/// The cover filling any shape, cropped.
struct Fill: View {
    let album: Album; var pixels = 1024; var anchor = Alignment.center
    var body: some View { Color.clear.overlay(alignment: anchor) { if let i = picture(album.file, pixels) { Image(decorative: i, scale: 1).resizable().interpolation(.high).scaledToFill() } }.clipped() }
}

/// Loudness across a song: invented, the same each time, with verses, choruses and a break.
func wave(_ seed: String, _ n: Int) -> [Double] {
    var s = seed.unicodeScalars.reduce(UInt64(1469598103934665603)) { ($0 ^ UInt64($1.value)) &* 1099511628211 }
    func rnd() -> Double { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Double(s % 10_000) / 10_000 }
    let parts = (0..<9).map { i in i == 0 || i == 8 ? 0.28 + rnd() * 0.12 : i % 3 == 0 ? 0.9 : i == 5 ? 0.3 : 0.52 + rnd() * 0.2 }
    return (0..<n).map { i in
        let x = Double(i) / Double(n), p = x * 8, a = parts[min(8, Int(p))], b = parts[min(8, Int(p) + 1)], f = p - floor(p), blend = f < 0.8 ? 0 : (f - 0.8) / 0.2
        let level = a + (b - a) * blend, beat = 0.72 + 0.28 * abs(sin(Double(i) * 0.9))
        return max(0.06, min(1, level * beat * (0.7 + 0.45 * rnd()))) * min(1, x * 20 + 0.2) * min(1, (1 - x) * 14 + 0.12)
    }
}
struct Bars: Shape {
    let values: [Double]; var fill = 0.6; var top = false
    func path(in r: CGRect) -> Path {
        let step = r.width / Double(values.count), w = step * fill
        return Path { p in for (i, v) in values.enumerated() {
            let h = max(w, r.height * v), box = CGRect(x: r.minX + Double(i) * step + (step - w) / 2, y: top ? r.maxY - h : r.midY - h / 2, width: w, height: h)
            p.addRoundedRect(in: box, cornerSize: CGSize(width: w / 2, height: w / 2))
        } }
    }
}

/// `Color.both`, short.
func lit(_ light: UInt32, _ dark: UInt32) -> Color { .both(Color(light), Color(dark)) }
extension View {
    /// Shows as much as there is room for, from the top.
    func cut() -> some View { Color.clear.overlay(alignment: .top) { self }.clipped() }
    func at(_ font: Font, _ color: Color) -> some View { self.font(font).foregroundStyle(color) }
}
