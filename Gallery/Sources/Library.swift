import AzaUI
import SwiftUI

/// Every screen AzaUI brings, as an app would show it: `-screen form | parts`, and the sign-in cover when nobody has answered it.
@main struct Library: App {
    var body: some Scene {
        WindowGroup {
            Group {
                switch UserDefaults.standard.string(forKey: "screen") {
                case "parts": Parts()
                case "form": Settings()
                case "settings": SampleSettings()
                case "states": States()
                case "empty": Nothing()
                default: Front()
                }
            }
            #if os(macOS)
            .modifier(SelfShot())
            #endif
            .azaUI(AzaApp(name: "Gallery", appID: "gallery.example"), accent: UserDefaults.standard.string(forKey: "own") ?? "A5F23C")
            #if os(iOS)
            // `-slow YES`: everything at a sixteenth of its speed, to look at a movement on its way.
            .task { if UserDefaults.standard.bool(forKey: "slow") { for case let scene as UIWindowScene in UIApplication.shared.connectedScenes { for w in scene.windows { w.layer.speed = 1 / 16 } } } }
            #endif
        }
    }
}


/// An app's first screen, with the way into its settings.
private struct Front: View {
    @State private var settings = false
    @State private var plain = false
    private let whose = UserDefaults.standard.string(forKey: "whose")
    var body: some View {
        NavigationStack {
            ScrollView { VStack(spacing: 12) { ForEach(0..<12) { Row("Song \($0 + 1)", detail: "Paper Harbour", symbol: "music.note") } } }
                .firstPage("Home")
                .toolbar { ProfileItem { settings = true } }
        }
        #if os(macOS)
        .task { if UserDefaults.standard.bool(forKey: "opens") { settings = true } }
        // The way an app might do it itself.
        .sheet(isPresented: $plain) { SampleSettings().frame(width: 860, height: 640) }
        .task { if UserDefaults.standard.bool(forKey: "plain") { plain = true } }
        #endif
        .settings($settings) { switch whose { case "browser": BrowserSettings(); case "chat": ChatSettings(); case "coach": CoachSettings(); default: SampleSettings() } }
    }
}

/// The settings page every app has: its account, its own rows, the theme.
private struct Settings: View {
    var body: some View {
        NavigationStack {
            Form {
                Section { AccountRow().listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
                Section("Reading") { Toggle("Two pages", isOn: .constant(true)) }
                Section("Appearance") { AppearanceSection().listRowInsets(EdgeInsets()).listRowBackground(Color.clear) }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
        }
    }
}

private struct Parts: View {
    private let people = [("Priya Raman", "priya"), ("jules", "jules"), ("Marcus Webb", "marcus"), ("Émile", "Émile"), ("Nora Lindqvist", "nora"), ("42", "42"), ("Kai Nakamura", "kai")]
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack { ForEach(people, id: \.1) { Avatar(name: $0.0, id: $0.1, size: 40) } }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Text in the accent reads").foregroundStyle(.tint)
                        Button("A plain button", systemImage: "star") {}
                        ProgressView(value: 0.6)
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading).card()
                    BigNumber("117.5", size: 128).frame(maxWidth: .infinity)
                    HStack { ForEach(["quote.bubble", "airplayaudio", "list.bullet"], id: \.self) { Button("", systemImage: $0) {}.labelStyle(.iconOnly).frame(maxWidth: .infinity) } }.font(.title3).controlRow()
                }
                .scenePadding()
            }
            #if os(iOS)
            .background(Color(.systemGroupedBackground))
            #endif
            .safeAreaBar(edge: .bottom) { Button("Done") {}.mainAction().scenePadding(.horizontal) }
            .navigationTitle("Parts")
            .toolbar { ProfileButton() {} }
        }
    }
}
