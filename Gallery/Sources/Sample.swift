import AzaUI
import SwiftUI

/// A settings page with one of everything, made up: `-screen settings`.
struct SampleSettings: View {
    @State private var normalize = true
    @State private var autoplay = true
    @State private var skip = false
    @State private var scrobble = true
    @State private var receipts = true
    @State private var undo = 10
    @State private var quality = "Lossless"
    @State private var position = "Below"
    @State private var fade = 4.0
    @State private var weight: Double? = 72.5
    @State private var name = "Mira Osei"
    @State private var key = ""
    @State private var engine = "https://example.com/search?q=%s"
    @State private var voice = "Emmi"
    @State private var domains = ["example.com", "maps.example"]
    @State private var keys: KeyShortcut? = KeyShortcut(key: 49, modifiers: 1 << 20, name: "Space")
    @State private var bubble = "5E5CE6"
    @State private var groups = "All messages"
    @State private var state: Setting.Tone = .todo

    @State private var path = UserDefaults.standard.string(forKey: "open").map { $0.split(separator: ",").map(String.init) } ?? []

    var body: some View {
        SettingsPage(sync: SyncStatus(.done(.now.addingTimeInterval(-140)), waiting: 0, inAccount: 1_203_000_000, onDevice: 884_000_000)) {
            SettingGroup("Playback", symbol: "play.circle", value: quality) {
                Setting.toggle("Normalise loudness", symbol: "speaker.wave.2", $normalize).detail("Quiet and loud songs play alike")
                Setting.toggle("Autoplay similar songs", symbol: "infinity", $autoplay)
                Setting.slider("Fade between songs", $fade, in: 0...12, step: 1) { $0 == 0 ? "Off" : "\(Int($0)) s" }.words("crossfade").symbol("arrow.trianglehead.merge")
                Setting.choice("Quality", symbol: "waveform", $quality, ["Lossless", "High", "Data saver", "Automatic"]) { $0 }
                Setting.toggle("Skip silence", symbol: "forward.end", $skip).enabled(autoplay)
            }
            SettingGroup("Services", symbol: "square.stack", value: "Last.fm", note: "A service that’s off stays signed in.") {
                Setting.page("Your music", symbol: "opticaldisc", value: "1,204 songs") { SettingGroup("In your account") { Setting.status("Storage", "1.2 GB"); Setting.progress("Uploading 14 songs", 0.62, note: "77 MB of 124 MB") } }
                Setting.page("Spotify", symbol: "dot.radiowaves.left.and.right", value: "Not connected") {
                    SettingGroup("Account", note: "From developer.spotify.com, with the Web API on.") { Setting.text("Client ID", $key, prompt: "32 letters and digits", .code) }
                    SettingGroup("Steps") {
                        Setting.status("Spotify account", state == .todo ? "" : "Mira", state == .todo ? .todo : .done)
                        Setting.status("Playback", "", state)
                        Setting.action("Sign in with Spotify") { state = .working; try await Task.sleep(for: .seconds(1.5)); state = .done }
                    }
                }
                Setting.toggle("Scrobble to Last.fm", symbol: "waveform", $scrobble)
            }
            SettingGroup("You", symbol: "figure", value: weight.map { "\($0.formatted()) kg" }) {
                Setting.text("Name", $name) { if $0.count < 2 { throw Refused(errorDescription: "A name needs two letters") }; try await Task.sleep(for: .seconds(0.6)) }
                Setting.number("Bodyweight", $weight, unit: "kg", in: 20...300, decimals: 1)
                Setting.choice("Undo a send", $undo, [5, 10, 20, 30]) { "\($0) seconds" }
                Setting.choice("Voice", $voice, ["Emmi", "Aino", "Eero", "Leo"].map { .init($0, $0, detail: "Finnish", preview: {}) })
                Setting.shortcut("Open", $keys, standard: KeyShortcut(key: 49, modifiers: 1 << 19, name: "Space"))
            }
            SettingGroup("Browsing", symbol: "globe", value: "\(domains.count) sites") {
                Setting.text("Search address", $engine, .address)
                Setting.choice("New tabs open", $position, ["Below", "Top", "Bottom"]) { $0 }
                Setting.page("Keep cookies from", value: "\(domains.count) sites") { SettingGroup(note: "Every other site’s cookies go when you close its tab.") { Setting.list("Sites", $domains, prompt: "Add a site") { $0.contains(".") ? $0.lowercased() : nil } } }
                Setting.colour("Your bubbles", $bubble)
            }
        }
        .storage {
            Setting.action("Export everything", symbol: "square.and.arrow.up") { try await Task.sleep(for: .seconds(1)) }
            Setting.action("Rebuild the index", symbol: "arrow.clockwise", value: "3 days ago") { try await Task.sleep(for: .seconds(1)); throw Refused(errorDescription: "The disk is full. Nothing was changed.") }
            Setting.action("Reset progress", symbol: "arrow.counterclockwise", red: true, asks: .init("Reset progress on all devices?", "Decks and settings stay.", yes: "Reset progress")) { try await Task.sleep(for: .seconds(1)) }
        }
        .notifications {
            Setting.choice("Groups", $groups, ["All messages", "Mentions", "Nothing"]) { $0 }
            Setting.toggle("Send read receipts", $receipts)
        }
        .about { Setting.link("What’s new", symbol: "sparkles", URL(string: "https://example.com")!) }
        .signsOut(unsent: { 3 }, send: { try await Task.sleep(for: .seconds(1)) }) {}
        .opens($path)
    }
    private struct Refused: LocalizedError { let errorDescription: String? }
}
