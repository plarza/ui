import AzaUI
import SwiftUI

/// Every screen AzaUI brings, as an app would show it: `-screen form | parts`, and the sign-in cover when nobody has answered it.
@main struct Library: App {
    var body: some Scene {
        WindowGroup {
            Group {
                if UserDefaults.standard.string(forKey: "screen") == "parts" { Parts() } else { Settings() }
            }
            .azaUI(AzaApp(name: "Gallery", appID: "gallery.example"), accent: UserDefaults.standard.string(forKey: "own") ?? "A5F23C")
        }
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
            .toolbar { ProfileButton(size: 36) {} }
        }
    }
}
