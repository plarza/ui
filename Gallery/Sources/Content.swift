import SwiftUI

/// The same invented content for every direction.
struct Chat: Identifiable {
    let name: String, image: String, from: String?, text: String, time: String, day: String
    var unread = 0, mention = false, online = false, group = false, typing = false, muted = false, draft = false
    var id: String { name }
    var when: String { day == "Today" ? time : day == "Yesterday" ? "Wed" : String(day.prefix(3)) }
    /// "kai: Lunch moved" for groups, the bare words for people.
    var line: String { typing ? "Typing…" : draft ? "Draft: \(text)" : from.map { "\($0): \(text)" } ?? text }
}

let chats: [Chat] = [
    Chat(name: "mira", image: "mira", from: nil, text: "The hall’s free after six. Bring the long cable", time: "9:41", day: "Today", unread: 2, online: true),
    Chat(name: "general", image: "manifold", from: "kai", text: "Lunch moved to Thursday, same place", time: "9:38", day: "Today", unread: 5, group: true),
    Chat(name: "proofs", image: "proofs", from: "Nadia", text: "@Jules page 12 still has the old caption", time: "9:20", day: "Today", unread: 1, mention: true, group: true),
    Chat(name: "tobi", image: "tobi", from: nil, text: "", time: "9:12", day: "Today", online: true, typing: true),
    Chat(name: "paradoxes", image: "paradoxes", from: "Val", text: "Ship of Theseus, but it’s my bike", time: "8:57", day: "Today", group: true),
    Chat(name: "Oskar", image: "oskar", from: "You", text: "Keys are with the neighbour", time: "8:31", day: "Today", online: true),
    Chat(name: "reading-group", image: "reading", from: "fern", text: "Chapter nine by Sunday", time: "8:04", day: "Today", unread: 1, group: true),
    Chat(name: "Nadia", image: "nadia", from: nil, text: "Voice message, 0:42", time: "21:16", day: "Yesterday"),
    Chat(name: "quantum", image: "quantum", from: "dex", text: "Slides are up", time: "19:02", day: "Yesterday", group: true),
    Chat(name: "cosmology", image: "cosmology", from: "kai", text: "Clear sky from ten tonight", time: "18:40", day: "Yesterday", group: true),
    Chat(name: "Val", image: "val", from: nil, text: "See you at the", time: "17:25", day: "Yesterday", online: true, draft: true),
    Chat(name: "topology", image: "topology", from: "mira", text: "The knot table is printed", time: "20:11", day: "Tuesday", group: true, muted: true),
    Chat(name: "fern", image: "fern", from: nil, text: "Train gets in at 11:20", time: "14:52", day: "Tuesday"),
    Chat(name: "philosophy", image: "mind", from: "Oskar", text: "Read the reply first", time: "11:37", day: "Tuesday", group: true),
    Chat(name: "dex", image: "dex", from: "You", text: "Thanks, got it", time: "16:08", day: "Monday"),
    Chat(name: "kai", image: "kai", from: nil, text: "Photo", time: "12:19", day: "Monday"),
    Chat(name: "category", image: "category", from: "tobi", text: "Coffee at three", time: "9:55", day: "Monday", group: true),
    Chat(name: "numbers", image: "numbers", from: "Val", text: "It’s prime. I checked twice", time: "9:02", day: "Monday", group: true),
]
let days = ["Today", "Yesterday", "Tuesday", "Monday"]

enum Mail {
    static let subject = "Proofs for the winter issue"
    static let from = "Nadia Rahimi", first = "Nadia", address = "nadia@northwind.studio", to = "Jules, mira", time = "9:12", date = "24 Dec"
    static let greeting = "Hi Jules,"
    static let body = [
        "The second proofs are attached. Pages 4 to 11 are final. Page 12 still has the old caption, and the cover is back to the darker blue.",
        "The printer holds our slot until Friday at noon. If the cover is right, I’ll send everything on Thursday night.",
        "Paper samples are on your desk. The uncoated one is heavier than it looks.",
    ]
    static let files = [("Winter proofs", "PDF", "4.2 MB"), ("Cover B", "PNG", "1.8 MB")]
    static let earlier = [("mira", "mira", "Can we keep the darker blue?", "22 Dec"), ("You", "jules", "Both covers please, side by side", "23 Dec")]
}

struct Lift: Identifiable { let name: String, sets: Int, kg: String, reps: Int; var id: String { name } }
enum Workout {
    static let lifts = [Lift(name: "Flat bench", sets: 5, kg: "62.5", reps: 8), Lift(name: "EZ curl", sets: 5, kg: "31.5", reps: 12),
                        Lift(name: "Pull-up", sets: 4, kg: "+20", reps: 8), Lift(name: "Upright row", sets: 2, kg: "46.5", reps: 12)]
    static let last = ["60 × 9", "60 × 9", "60 × 8", "60 × 8", "60 × 7"]
    static let elapsed = "18:24", volume = "1,000 kg", best = "79 kg"
    static let trend: [Double] = [71, 72.5, 72, 73.5, 74, 73.5, 75.5, 76, 76.5, 76, 78, 79]
}

/// Where the workout is. `Done` moves it on, and rest starts.
@Observable final class Run {
    var set = 2          // 0-based: the third set
    var rest = 62.0      // seconds left
    let length = 128.0
    var restText: String { String(format: "%d:%02d", Int(rest) / 60, Int(rest) % 60) }
    func done() { set = min(set + 1, 4); rest = length }
}

struct Track: Identifiable { let id: Int; let title: String, time: String }
enum Music {
    static let album = "Night Ferry", artist = "Paper Harbour", year = "2026", quality = "FLAC 24/96"
    static let tracks = [("Slipway", "3:12"), ("Marker Buoy", "4:20"), ("Low Tide", "4:05"), ("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"),
                         ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10"), ("Home Port", "3:26")].enumerated().map { Track(id: $0.offset + 1, title: $0.element.0, time: $0.element.1) }
    static let playing = 3, at = 108.0, length = 245.0, atText = "1:48", leftText = "2:17"
    static var progress: Double { at / length }
    static let lyrics = ["We left the lamp on the landing", "and the water went out without us", "Low tide, low tide", "all the boats on their sides", "waiting for the moon to change its mind"]
    static let places = ["Home", "Search", "Playlists", "Albums", "Artists", "Downloaded", "History"]
    static let symbols = ["house", "magnifyingglass", "music.note.list", "square.stack", "music.mic", "arrow.down.circle", "clock"]
    static let playlists = ["Late trains", "Sunday kitchen", "Long runs", "Rain"]
    static let queue = [("Salt Road", "Paper Harbour", 0), ("Lanterns", "Paper Harbour", 0), ("Glass Hours", "Mona Vale", 1), ("Field Notes", "Ines Duarte", 2), ("Kilometre Zero", "Tram 11", 3), ("Undertow", "Mona Vale", 1), ("Small Hours", "Kestrel", 4)]
    /// Loudness across the song, invented but fixed.
    static let wave: [Double] = (0..<128).map { i in
        let x = Double(i) / 128, swell = 0.35 + 0.5 * pow(sin(x * .pi), 0.6)
        return swell * (0.55 + 0.45 * abs(sin(Double(i) * 1.7) * cos(Double(i) * 0.53))) * (x > 0.44 && x < 0.5 ? 0.45 : 1)
    }
}
