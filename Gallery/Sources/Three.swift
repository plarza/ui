import AzaUI
import SwiftUI

/// The three hardest settings pages, declared from what the apps have today: `-screen browser | chat | coach`.
struct BrowserSettings: View {
    @State private var engine = "DuckDuckGo"
    @State private var address = "https://duckduckgo.com/?q=%s"
    @State private var tabs = "Below"
    @State private var blank = "Image"
    @State private var fill = true
    @State private var blur = 0.4
    @State private var clear = 0.2
    @State private var sites = ["example.com", "maps.example", "bank.example"]
    @State private var lists = ["https://lists.example/easylist.txt", "https://lists.example/privacy.txt"]
    @State private var one = true
    @State private var two = false
    @State private var history = true
    var body: some View {
        SettingsPage(sync: SyncStatus(.done(.now), inAccount: 4_200_000)) {
            SettingGroup("Search", symbol: "magnifyingglass", value: engine) {
                Setting.choice("Search with", symbol: "magnifyingglass", $engine, ["DuckDuckGo", "Google", "Kagi", "Brave", "Bing"], none: "Your own") { $0 }
                Setting.text("Search address", $address, .address).symbol("link").words("engine", "url")
            }
            SettingGroup("Tabs", symbol: "square.on.square", value: tabs) {
                Setting.choice("New tabs open", symbol: "plus.square.on.square", $tabs, ["Below", "Top", "Bottom"]) { $0 }
                Setting.choice("A new tab shows", symbol: "photo", $blank, ["Image", "Colour", "Blank"]) { $0 }
                if blank == "Image" { Setting.picture("Picture", symbol: "photo.on.rectangle", Image(systemName: "mountain.2.fill"), standard: true, pick: { _ in }, reset: {}) }
                Setting.toggle("Fill behind the sidebar", symbol: "sidebar.left", $fill)
                if fill { Setting.slider("Blur", $blur, in: 0...1) { "\(Int($0 * 100))%" }.symbol("drop"); Setting.slider("Transparency", $clear, in: 0...1) { "\(Int($0 * 100))%" }.symbol("circle.lefthalf.filled") }
            }
            SettingGroup("Privacy", symbol: "hand.raised", value: "\(sites.count) keep cookies") {
                Setting.page("Keep cookies from", symbol: "hand.raised", value: "\(sites.count) sites") { SettingGroup(note: "Every other site’s cookies go when you close its tab.") { Setting.list("Sites", $sites, prompt: "Add a site", kind: .address, asks: { .init("Remove \($0)?", "Its cookies and site data are deleted.", yes: "Remove") }) } }
                Setting.page("Filter lists", symbol: "line.3.horizontal.decrease.circle", value: "84,210 rules") {
                    SettingGroup { Setting.list("Lists", $lists, prompt: "Add a list’s address", kind: .address, about: { .init(detail: $0.contains("easy") ? "61,340 rules" : nil, problem: $0.contains("privacy") ? "Couldn’t be fetched: the server said 404" : nil) }) }
                    SettingGroup { Setting.action("Update now") {}; Setting.action("Use the standard lists", red: true, asks: .init("Use the standard lists?", yes: "Use them")) {} }
                }
            }
            SettingGroup("Safari extensions", symbol: "puzzlepiece.extension", value: "1 on") { Setting.toggle("Dark Reader", symbol: "puzzlepiece.extension", $one); Setting.toggle("1Password", symbol: "puzzlepiece.extension", $two) }
        }
        .storage { Setting.toggle("Sync history", symbol: "clock", $history); Setting.page("Downloads", symbol: "arrow.down.circle", value: "12") { Text("Downloads") } }
    }
}

struct ChatSettings: View {
    @State private var messages = "Bubbles"
    @State private var mine = "5E5CE6"
    @State private var deleted = false
    @State private var updates = true
    @State private var groups = "Mentions"
    @State private var dms = "All messages"
    @State private var mention = true
    @State private var room = true
    @State private var invites = true
    @State private var calls = true
    @State private var words = ["paradox", "lattice"]
    @State private var reply = true
    @State private var direction = "Left"
    @State private var react = true
    @State private var back = true
    @State private var receipts = true
    @State private var typing = true
    @State private var online = false
    @State private var previews = true
    var body: some View {
        SettingsPage {
            SettingGroup("Emoji", symbol: "face.smiling", value: "42") { Setting.page("Emoji and stickers", symbol: "face.smiling", value: "42") { Text("Packs") } }
            SettingGroup("Security", symbol: "lock.shield", value: "Not verified", warns: true) {
                Setting.status("This device", symbol: "iphone", "Not verified", .warn)
                Setting.action("Verify with another device", symbol: "checkmark.shield") {}
                Setting.status("Key backup", symbol: "key", "On", .good)
                Setting.toggle("Send read receipts", symbol: "eye", $receipts); Setting.toggle("Show when you’re typing", symbol: "ellipsis.bubble", $typing); Setting.toggle("Show when you’re online", symbol: "circle.fill", $online); Setting.toggle("Link previews", symbol: "link", $previews)
            }
            SettingGroup("Sessions", symbol: "macbook.and.iphone", value: "3") { Setting.page("Sessions", symbol: "macbook.and.iphone", value: "3") { Text("Sessions") } }
            SettingGroup("Gestures", symbol: "hand.draw", value: reply ? "Swipe to reply" : nil) {
                Setting.toggle("Swipe to reply", symbol: "arrowshape.turn.up.left", $reply)
                if reply { Setting.choice("Swipe", symbol: "arrow.left.and.right", $direction, ["Left", "Right"]) { $0 } }
                Setting.toggle("Double-tap to react", symbol: "heart", $react); Setting.toggle("Swipe anywhere to go back", symbol: "chevron.backward", $back)
            }
        }
        .appearance {
            Setting.choice("Messages", symbol: "bubble.left.and.bubble.right", $messages, ["Bubbles", "Rows"]) { $0 }
            Setting.page("Themes", symbol: "paintpalette", value: "Default") { Text("Themes") }
        }
        .notifications {
            Setting.choice("Groups", symbol: "person.3", $groups, ["All messages", "Mentions", "Nothing"], style: .menu) { $0 }; Setting.choice("Direct messages", symbol: "person", $dms, ["All messages", "Mentions", "Nothing"], style: .menu) { $0 }
            Setting.toggle("Mentions of me", symbol: "at", $mention); Setting.toggle("@room", symbol: "megaphone", $room); Setting.toggle("Invites", symbol: "envelope", $invites); Setting.toggle("Calls", symbol: "phone", $calls)
        }
        .person(SettingsPerson(name: "Jules", detail: "@jules:example.org", id: "@jules:example.org", page: { [] }))
    }
}

struct CoachSettings: View {
    @State private var weight: Double? = 72
    @State private var height: Double? = 175
    @State private var age: Double? = 32
    @State private var sex = "Male"
    @State private var hidden = false
    var body: some View {
        SettingsPage(sync: SyncStatus(.done(.now), inAccount: 18_400_000)) {
            SettingGroup("You", symbol: "figure", value: weight.map { "\($0.formatted()) kg" }) {
                Setting.number("Bodyweight", symbol: "scalemass", $weight, unit: "kg", in: 20...300, decimals: 1); Setting.number("Height", symbol: "ruler", $height, unit: "cm", in: 100...250)
                Setting.choice("Sex", symbol: "person", $sex, ["Male", "Female"]) { $0 }; Setting.number("Age", symbol: "calendar", $age, in: 8...120)
            }
            SettingGroup("Training", symbol: "figure.run", value: "114 days") {
                Setting.page("COROS", symbol: "applewatch", value: "Connected") { SettingGroup { Setting.status("Account", "mira@example.org"); Setting.action("Disconnect", red: true, asks: .init("Disconnect COROS?", "New runs stop coming in.", yes: "Disconnect")) {} } }
                Setting.page("Plan", symbol: "calendar.badge.clock", value: "To 17 April") { Text("Plan") }
                Setting.page("Personal bests", symbol: "trophy", value: "5") { Text("Bests") }; Setting.page("Lifts", symbol: "dumbbell", value: "14") { Text("Lifts") }
            }
        }
    }
}
