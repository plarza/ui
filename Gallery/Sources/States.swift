import AzaUI
import SwiftUI

/// What goes wrong, what's empty, what passes: `-screen states`, `-screen things`, `-screen empty`.
struct States: View {
    @State private var songs = (1...6).map { "Song \($0)" }
    @State private var stage: Press<Text>.Stage = .ready
    @State private var name = ""
    var body: some View {
        NavigationStack {
            Page("States") {
                AccountStates()
                Block("Refused") {
                    Card {
                        Refusing()
                    }
                }
                Notice("Your account is full", "Nothing is lost: what’s new stays on this device.", tone: .warn) {}
                Notice("Reading the request")
                Card { Field("Backup password", text: $name, prompt: "At least 8 letters", secret: true, wrong: "The two aren’t the same") }
                VStack(spacing: 8) {
                    Press("Sign in", stage: stage) { stage = .working; Task { try? await Task.sleep(for: .seconds(1.5)); stage = .done; try? await Task.sleep(for: .seconds(1)); stage = .ready } }
                    Press("Not now", .quiet) { Passing.say("Trashed", undo: {}) }
                    Press("Remove Stream", .red) { Passing.say("Not sent: no network", button: "Open", stays: true) }
                    HStack { Press("Try again", .small) {}; Token(red: true) { Text("Sign out") }; Token(working: true) { Text("Sign out") } }
                }
                Card { ForEach(songs, id: \.self) { s in Row(s, detail: "Paper Harbour", symbol: "music.note") { More { Button("Rename") {} } }.swipes(right: SwipeAction("Next", "text.line.first.and.arrowtriangle.forward") {}, left: SwipeAction("Remove", "minus.circle", red: true) { songs.removeAll { $0 == s } }) } }
                Hero("Stream", lines: ["stream.aza.network"]) { AppMark.image("Stream", id: "stream.aza.network").resizable().clipShape(.rect(cornerRadius: 20)) }
            }
        }
    }
    private struct Refusing: View {
        @State private var on = false
        var body: some View {
            SettingsPiece(Setting.toggle("Mentions of me", isOn: on) { _ in try await Task.sleep(for: .seconds(0.7)); throw No(errorDescription: "The server said no: you left this room") })
            SettingsPiece(Setting.action("Rebuild the index") { try await Task.sleep(for: .seconds(0.7)); throw No(errorDescription: "The disk is full. Nothing was changed.") })
        }
        struct No: LocalizedError { let errorDescription: String? }
    }
}
struct Nothing: View {
    var body: some View { Says("tray", "Nothing downloaded", "Songs you download play without a network.") { Press("Find something") {} } }
}
