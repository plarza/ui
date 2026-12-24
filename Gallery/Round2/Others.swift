import SwiftUI
import MapKit

// Part three: the other eight. Plane where it suits, each app's own character where that is better.

private enum P {
    static let main = lit(0xFFFFFF, 0x0F0F11), raised = lit(0xF1F1F4, 0x232326), fg = lit(0x1D1D1F, 0xF2F2F7), muted = lit(0x5A5A5F, 0xAEAEB2), subtle = lit(0x6E6E73, 0x8E8E93), line = lit(0xE6E6EA, 0x2A2A2E), accent = lit(0x5865F2, 0x7983F5), onInk = lit(0xFFFFFF, 0x0F0F11)
}
private func o(_ s: CGFloat, _ w: CGFloat = 400) -> Font { face(.onest, s, w, tabular: true) }
private struct Ring: View { let s: String; var ink = false, size: CGFloat = 52; var body: some View { Symbol(name: s, size: size * 0.37, weight: .semibold).foregroundStyle(ink ? P.onInk : P.fg).frame(width: size, height: size).background(ink ? P.fg : P.raised, in: .circle) } }
private struct Dock<C: View>: View { @ViewBuilder let c: C; var body: some View { HStack(spacing: 8) { c }.padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 2).background { P.main.ignoresSafeArea().mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.2)], startPoint: .top, endPoint: .bottom)).padding(.top, -16) } } }
private struct Hint: View { let t: String; var s = "magnifyingglass"; var body: some View { HStack(spacing: 10) { if !s.isEmpty { Symbol(name: s, size: 17) }; Text(t).font(o(17)); Spacer() }.foregroundStyle(P.muted).padding(.horizontal, 18).frame(height: 52).background(P.raised, in: .capsule) } }

// MARK: Chat

struct ChatList: View {
    private let rows: [(String, String, String, String, Int, Bool)] = [("quantum", "quantum", "kai: Mermin would like a word. He could do it", "13:31", 1, false), ("proofs", "proofs", "tobi: @Jules this is your “I’m a very hum…", "11:36", 0, false), ("general", "math", "kai: Lorenz attractor, σ=10, ρ=28, β=8/3", "10:05", 3, false), ("paradoxes", "paradoxes", "tobi: next week: the sleeping beauty", "09:58", 1, true), ("mira", "mira", "He’ll say a different Oskar ate them 😌", "09:05", 0, false), ("philosophy-of-mind", "mind", "fern: says the man whose whole personality", "08:34", 0, false), ("cosmology", "cosmology", "Oskar: One of the cheapest observations", "Yesterday", 0, false), ("tobi", "tobi", "You: Zeno called, he wants his argument back", "Yesterday", 0, false)]
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HStack(spacing: 8) { ForEach([("All", "", 0), ("Aurora", "cosmology", 0), ("Agora", "agora", 1), ("Rotunda", "manifold", 0)], id: \.0) { n, i, c in HStack(spacing: 7) { if !i.isEmpty { Photo(name: i).frame(width: 28, height: 28).clipShape(.rect(cornerRadius: 8)) }; Text(n).font(o(15, 600)); if c > 0 { Circle().fill(P.accent).frame(width: 8) } }.foregroundStyle(n == "All" ? P.onInk : P.fg).padding(.horizontal, i.isEmpty ? 14 : 8).padding(.trailing, i.isEmpty ? 0 : 3).frame(height: 40).background(n == "All" ? P.fg : P.raised, in: .capsule).fixedSize() } }.frame(maxWidth: .infinity, alignment: .leading).padding(.leading, 16).padding(.bottom, 12)
                HStack(spacing: 14) { Photo(name: "category").frame(width: 52, height: 52).clipShape(.circle); VStack(alignment: .leading, spacing: 2) { Text("category-theory-café").at(o(17, 600), P.fg); Text("Nadia invited you").at(o(15), P.muted) }; Spacer(); Text("Join").at(o(15, 600), P.onInk).padding(.horizontal, 18).frame(height: 36).background(P.fg, in: .capsule) }.padding(.horizontal, 16).frame(height: 76)
                ForEach(rows, id: \.0) { r in let new = r.4 > 0
                    HStack(spacing: 14) { Photo(name: r.1).frame(width: 52, height: 52).clipShape(.circle).overlay(alignment: .bottomTrailing) { if r.0 == "mira" || r.0 == "tobi" { Circle().fill(Color(0x1F9E47)).frame(width: 11, height: 11).padding(2.5).background(P.main, in: .circle) } }
                        VStack(alignment: .leading, spacing: 2) { HStack { Text(r.0).at(o(17, new ? 700 : 500), P.fg); Spacer(); Text(r.3).at(o(14), P.subtle) }; HStack(spacing: 8) { Text(r.2).at(o(15, new ? 500 : 400), new ? P.fg : P.muted).lineLimit(1); Spacer(minLength: 0); if new { Text(r.5 ? "@\(r.4)" : "\(r.4)").at(o(13, 700), r.5 ? .white : P.onInk).padding(.horizontal, 7).frame(minWidth: 22, minHeight: 22).background(r.5 ? Color(0x5865F2) : P.fg, in: .capsule) } } }
                    }.padding(.horizontal, 16).frame(height: 74) }
            }
        }.background(P.main).safeAreaInset(edge: .bottom, spacing: 0) { Dock { Hint(t: "Search"); Photo(name: "jules").frame(width: 52, height: 52).clipShape(.circle); Ring(s: "square.and.pencil", ink: true) } }
    }
}
struct ChatRoom: View {
    private func react(_ e: String, _ n: Int, on: Bool = false) -> some View { HStack(spacing: 5) { Text(e).font(.system(size: 16)); Text("\(n)").at(o(14, 600), on ? P.accent : P.muted) }.padding(.horizontal, 10).frame(height: 32).background(on ? P.accent.opacity(0.16) : P.raised, in: .capsule).overlay { Capsule().strokeBorder(P.main, lineWidth: 2.5) } }
    private func said(_ who: String, _ pic: String, @ViewBuilder _ c: () -> some View) -> some View { HStack(alignment: .top, spacing: 10) { Photo(name: pic).frame(width: 36, height: 36).clipShape(.circle); VStack(alignment: .leading, spacing: 5) { Text(who).at(o(15, 600), P.fg); c() }; Spacer(minLength: 24) } }
    private func bubble(_ t: String) -> some View { Text(t).at(o(17), P.fg).lineSpacing(3).padding(.horizontal, 14).padding(.vertical, 10).background(P.raised, in: .rect(cornerRadius: 20, style: .continuous)).fixedSize(horizontal: false, vertical: true) }
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) { Symbol(name: "chevron.left", size: 19, weight: .semibold).frame(width: 26, height: 44); Photo(name: "math").frame(width: 40, height: 40).clipShape(.circle); VStack(alignment: .leading, spacing: 0) { Text("general").at(o(18, 700), P.fg); Text("10 members").at(o(14), P.muted) }; Spacer(); Symbol(name: "phone", size: 19).frame(width: 40, height: 44); Symbol(name: "magnifyingglass", size: 19, weight: .semibold).frame(width: 40, height: 44) }.foregroundStyle(P.fg).padding(.horizontal, 14).frame(height: 56)
            VStack(alignment: .leading, spacing: 20) {
                said("Nadia", "nadia") { bubble("The boundary has Hausdorff dimension exactly 2. Shishikura, 1998. A curve that thinks it’s a surface.") }
                said("Oskar", "oskar") { VStack(alignment: .leading, spacing: 8) { HStack(spacing: 9) { Capsule().fill(P.accent).frame(width: 3, height: 36); VStack(alignment: .leading, spacing: 0) { Text("Nadia").at(o(14, 600), P.fg); Text("The boundary has Hausdorff dimension…").at(o(14), P.muted).lineLimit(1) } }; Text("and nobody knows if it’s locally connected. MLC is still open").at(o(17), P.fg).lineSpacing(3) }.padding(14).background(P.raised, in: .rect(cornerRadius: 20, style: .continuous)).fixedSize(horizontal: false, vertical: true) }
                Text("Today").at(o(14, 600), P.subtle).frame(maxWidth: .infinity)
                said("kai", "kai") { VStack(alignment: .leading, spacing: 0) { if let i = picture("lorenz", 1024) { Image(decorative: i, scale: 1).resizable().aspectRatio(1.5, contentMode: .fill).frame(width: 300, height: 196).clipped() }; Text("Lorenz attractor, σ=10, ρ=28, β=8/3. Same butterfly, from the physics side.").at(o(17), P.fg).lineSpacing(3).padding(14).fixedSize(horizontal: false, vertical: true) }.frame(width: 300).background(P.raised).clipShape(.rect(cornerRadius: 20, style: .continuous)); react("🦋", 3, on: true).padding(.top, -14).padding(.leading, 10) }
            }.padding(.horizontal, 14).padding(.bottom, 10).frame(maxHeight: .infinity, alignment: .bottom).clipped()
            HStack(spacing: 8) { Ring(s: "plus", size: 48); HStack { Text("Message general").at(o(17), P.muted); Spacer(); Symbol(name: "face.smiling", size: 20).foregroundStyle(P.muted) }.padding(.leading, 18).padding(.trailing, 14).frame(height: 48).background(P.raised, in: .capsule) }.padding(.horizontal, 14).padding(.vertical, 6)
        }.background(P.main)
    }
}

// MARK: Mail

private struct Mark: View { let n: String, c: UInt32; var size: CGFloat = 44; var body: some View { Text(n.split(separator: " ").compactMap(\.first).prefix(2).map(String.init).joined()).at(o(size * 0.36, 700), Color.both(Color(c), .white)).frame(width: size, height: size).background(Color.both(Color(c).opacity(0.14), Color(c)), in: .rect(cornerRadius: size * 0.3, style: .continuous)) } }
private struct Lab: View { let t: String; var body: some View { Text(t).at(o(13, 600), P.muted).padding(.horizontal, 8).frame(height: 22).background(P.raised, in: .rect(cornerRadius: 6)) } }
struct MailInbox: View {
    private let rows: [(String, String, String, String, Bool, Bool, String, UInt32)] = [("Priya Raman", "Brand refresh: round two", "Hi Alex, The second round is attached: the wordmark", "22:49", false, true, "Work", 0x178A72), ("Marcus Webb", "Lease for Harbour St, signed copy", "Signed on both pages. Keys on Monday", "22:13", true, false, "", 0x2A8F4F), ("Qantas", "Your trip to Tokyo: check in now", "Check-in is open until an hour before", "21:26", true, false, "Travel", 0xB04C8C), ("Lena Fischer", "Photos from the weekend", "Forty of them, sorry", "20:01", false, false, "", 0xCB4A3E), ("Sam Okafor", "Re: Launch checklist", "All green except the store text", "19:01", false, false, "Work", 0x2D86B5), ("Figma", "Priya Raman commented on Brand refresh", "“Tighter counter here?”", "18:01", false, false, "Work", 0x4A78C8), ("Nora Lindqvist", "Dinner on Saturday?", "Seven, at ours. Bring nothing", "16:01", false, true, "", 0x178A72)]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) { Text("Inbox").at(o(34, 700), P.fg).tracking(-0.8); Text("2").at(o(20, 600), P.muted); Spacer() }.padding(.top, 4)
                HStack(spacing: 22) { ForEach(["All", "Unread", "Starred", "Files", "Any time"], id: \.self) { Text($0).at(o(16, $0 == "All" ? 700 : 500), $0 == "All" ? P.fg : P.muted) } }.padding(.top, 8).padding(.bottom, 10)
                ForEach(rows, id: \.1) { r in
                    HStack(alignment: .top, spacing: 14) { Mark(n: r.0, c: r.7).overlay(alignment: .topLeading) { if r.4 { Circle().fill(P.accent).frame(width: 11, height: 11).padding(2.5).background(P.main, in: .circle).offset(x: -5, y: -5) } }
                        VStack(alignment: .leading, spacing: 2) { HStack(spacing: 6) { Text(r.0).at(o(17, r.4 ? 700 : 500), P.fg); if r.5 { Symbol(name: "star.fill", size: 13).foregroundStyle(Color(0xE8A317)) }; Spacer(); Text(r.3).at(o(14, r.4 ? 600 : 400), r.4 ? P.fg : P.subtle) }; Text(r.1).at(o(16, r.4 ? 600 : 400), P.fg).lineLimit(1); HStack(spacing: 8) { if !r.6.isEmpty { Lab(t: r.6) }; Text(r.2).at(o(15), P.muted).lineLimit(1) }.frame(height: 22) } }.padding(.vertical, 11) }
            }.padding(.horizontal, 18)
        }.background(P.main).safeAreaInset(edge: .bottom, spacing: 0) { Dock { Ring(s: "tray.full"); Hint(t: "Search"); Ring(s: "square.and.pencil", ink: true) } }
    }
}
struct MailRead: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Brand refresh: round two").at(o(28, 700), P.fg).tracking(-0.6).padding(.top, 10); Lab(t: "Work").padding(.top, 8)
                HStack(spacing: 14) { Mark(n: "Priya Raman", c: 0x178A72, size: 48); VStack(alignment: .leading, spacing: 1) { Text("Priya Raman").at(o(17, 600), P.fg); Text("to me").at(o(15), P.muted) }; Spacer(); Symbol(name: "star.fill", size: 17).foregroundStyle(Color(0xE8A317)); Text("22:49").at(o(14), P.subtle) }.padding(.top, 22)
                VStack(alignment: .leading, spacing: 17) { Text("Hi Alex,"); Text("The second round is attached: the wordmark with the tighter counter, and the three palettes we talked about on Thursday. I think the warm one holds up best at the small sizes."); Text("Could you look at the small sizes before Friday?"); Text("Priya") }.at(o(18), P.fg).lineSpacing(6).padding(.top, 22)
                VStack(alignment: .leading, spacing: 0) { Fill(album: album("Field Notes"), pixels: 900).frame(height: 176); HStack { VStack(alignment: .leading, spacing: 1) { Text("Brand refresh 2").at(o(16, 600), P.fg); Text("PDF, 12 pages, 4.2 MB").at(o(14), P.muted) }; Spacer(); Symbol(name: "arrow.down", size: 17, weight: .semibold).foregroundStyle(P.fg) }.padding(16) }.background(P.raised).clipShape(.rect(cornerRadius: 22, style: .continuous)).padding(.top, 24)
            }.padding(.horizontal, 20)
        }.background(P.main).safeAreaInset(edge: .bottom, spacing: 0) { Dock { Ring(s: "chevron.left"); Hint(t: "Reply to Priya", s: ""); Ring(s: "archivebox"); Ring(s: "ellipsis") } }
    }
}

// MARK: aza

private struct AppMark: View { let n: String; var size: CGFloat = 48; var body: some View { Group { if let i = picture("icon-" + n.lowercased(), 256, ext: "png") { Image(decorative: i, scale: 1).resizable() } else { Text(String(n.first!)).at(o(size * 0.46, 700), .white).frame(width: size, height: size).background(Color(0x6FAE4A)) } }.frame(width: size, height: size).clipShape(.rect(cornerRadius: size * 0.24, style: .continuous)) } }
struct AzaHome: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 16) { Text("A").at(o(30, 700), P.onInk).frame(width: 72, height: 72).background(P.fg, in: .circle); VStack(alignment: .leading, spacing: 3) { Text("Alex").at(o(30, 700), P.fg).tracking(-0.6); Text("32bc 2682 588a d875").at(face(.mono, 17, 500), P.fg) }; Spacer() }.padding(.top, 14)
            Text("Apps").at(o(22, 700), P.fg).padding(.top, 34).padding(.bottom, 4)
            ForEach([("Coach", "iPhone and MacBook Pro"), ("Jarvis", "Name this device"), ("Stream", "iPhone")], id: \.0) { a in HStack(spacing: 16) { AppMark(n: a.0); VStack(alignment: .leading, spacing: 2) { Text(a.0).at(o(18, 600), P.fg); Text(a.1).at(o(15), P.muted) }; Spacer(); Symbol(name: "chevron.right", size: 14, weight: .semibold).foregroundStyle(P.subtle) }.frame(height: 72) }
            Text("Devices").at(o(22, 700), P.fg).padding(.top, 24).padding(.bottom, 4)
            HStack(spacing: 16) { Symbol(name: "iphone", size: 24).foregroundStyle(P.fg).frame(width: 48, height: 48).background(P.raised, in: .rect(cornerRadius: 12, style: .continuous)); VStack(alignment: .leading, spacing: 2) { Text("This iPhone").at(o(18, 600), P.fg); Text("Added 2 March").at(o(15), P.muted) }; Spacer(); Symbol(name: "chevron.right", size: 14, weight: .semibold).foregroundStyle(P.subtle) }.frame(height: 72)
            Spacer()
            HStack(spacing: 10) { Symbol(name: "qrcode.viewfinder", size: 22, weight: .semibold); Text("Scan a code").font(o(19, 600)) }.foregroundStyle(P.onInk).frame(maxWidth: .infinity).frame(height: 62).background(P.fg, in: .capsule)
        }.padding(.horizontal, 20).padding(.bottom, 4).background(P.main)
    }
}
struct AzaApp2: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Ring(s: "chevron.left", size: 44)
            HStack(spacing: 18) { AppMark(n: "Coach", size: 84); VStack(alignment: .leading, spacing: 3) { Text("Coach").at(o(32, 700), P.fg).tracking(-0.7); Text("coach.aza.network").at(o(16), P.muted) } }.padding(.top, 22)
            Text("Can").at(o(20, 700), P.fg).padding(.top, 34)
            ForEach([("person.crop.circle.badge.checkmark", "Know it’s you"), ("arrow.triangle.2.circlepath", "Sync your Coach data")], id: \.1) { s, t in HStack(spacing: 16) { Symbol(name: s, size: 20).foregroundStyle(P.fg).frame(width: 32); Text(t).at(o(18), P.fg) }.frame(height: 50) }
            Text("Signed in on").at(o(20, 700), P.fg).padding(.top, 24)
            ForEach([("iphone", "iPhone"), ("laptopcomputer", "MacBook Pro")], id: \.1) { s, t in HStack(spacing: 16) { Symbol(name: s, size: 21).foregroundStyle(P.fg).frame(width: 32); VStack(alignment: .leading, spacing: 1) { Text(t).at(o(18, 600), P.fg); Text("Approved today").at(o(15), P.muted) }; Spacer(); Text("Sign out").at(o(16, 600), P.fg).padding(.horizontal, 16).frame(height: 38).background(P.raised, in: .capsule) }.frame(height: 68) }
            Spacer()
            Text("Remove Coach").at(o(18, 600), lit(0xC8281D, 0xFF6B61)).frame(maxWidth: .infinity).frame(height: 58).background(P.raised, in: .capsule)
        }.padding(.horizontal, 20).padding(.bottom, 4).background(P.main)
    }
}

// MARK: Anzi

private enum A { static let blue = Color(0x1F7AF5), page = lit(0xFFFFFF, 0x101216), fg = lit(0x15171C, 0xF5F6F8), soft = lit(0x555A64, 0xB3B8C2), theirs = lit(0xF1F3F6, 0x23272E) }
struct AnziLearn: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) { GeometryReader { g in Capsule().fill(A.theirs).overlay(alignment: .leading) { Capsule().fill(A.blue).frame(width: g.size.width * 0.3) } }.frame(height: 12); Symbol(name: "book", size: 20, weight: .semibold).frame(width: 40, height: 44); Symbol(name: "person.fill", size: 19).frame(width: 34, height: 44) }.foregroundStyle(A.fg).padding(.horizontal, 20)
            Text("Meeting someone").at(o(17, 600), A.soft).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 20)
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 0) {
                Portrait(person: .petri, pose: Pose(mouth: .init(open: 0.6), joy: 0.6)).frame(width: 212); Spacer(minLength: 0)
            }.padding(.leading, 12)
            VStack(alignment: .leading, spacing: 4) { HStack { Text("Moi!").at(o(46, 700), A.fg).tracking(-1); Spacer(); Symbol(name: "speaker.wave.2.fill", size: 24).foregroundStyle(.white).frame(width: 60, height: 60).background(A.blue, in: .circle) }; Text("Hi!").at(o(21), A.soft) }.padding(22).frame(maxWidth: .infinity, alignment: .leading).background(A.theirs, in: .rect(cornerRadius: 30, style: .continuous)).padding(.horizontal, 16)
            HStack { Spacer(); VStack(alignment: .trailing, spacing: 8) { Text("Say hi").at(o(20, 600), A.soft); VStack(alignment: .leading, spacing: 2) { HStack(spacing: 14) { Text("Moi!").at(o(34, 700), .white); Symbol(name: "speaker.wave.2.fill", size: 19).foregroundStyle(.white) }; Text("Hi!").at(o(18), .white.opacity(0.9)) }.padding(.horizontal, 22).padding(.vertical, 16).background(A.blue, in: .rect(cornerRadius: 28, style: .continuous)) } }.padding(.horizontal, 16).padding(.top, 24)
            HStack(spacing: 10) { Symbol(name: "arrow.left", size: 22, weight: .bold).foregroundStyle(A.fg).frame(width: 68, height: 68).background(A.theirs, in: .circle); Text("Your turn").at(o(22, 700), A.page).frame(maxWidth: .infinity).frame(height: 68).background(A.fg, in: .capsule) }.padding(.horizontal, 16).padding(.top, 30)
        }.padding(.bottom, 4).background(A.page)
    }
}
struct AnziStories: View {
    private let s: [(String, StoryActor, StoryActor, UInt32)] = [("Coffee after work", .ella, .roni, 0xFFD9A8), ("Do we need anything?", .oskari, .viivi, 0xBFE3D0), ("The other stop", .viivi, .oskari, 0xC9D8FF), ("Can you hear me?", .roni, .oskari, 0xFFC9C0), ("Running late", .viivi, .ella, 0xE3D2FF), ("Lunch is on me", .ella, .oskari, 0xFFE58F), ("How was your weekend?", .roni, .viivi, 0xBDE6F2), ("A spare key", .ella, .viivi, 0xF6CDE3)]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text("Stories").at(o(34, 700), A.fg).tracking(-0.8); Spacer(); Symbol(name: "xmark", size: 17, weight: .bold).foregroundStyle(A.fg).frame(width: 44, height: 44).background(A.theirs, in: .circle) }.padding(.bottom, 14)
                LazyVGrid(columns: [GridItem(spacing: 12), GridItem(spacing: 12)], spacing: 12) { ForEach(s, id: \.0) { t in
                    VStack(alignment: .leading, spacing: 0) { Text(t.0).at(o(19, 700), Color(0x201A2B)).tracking(-0.3).lineLimit(2, reservesSpace: true); Spacer(minLength: 0); HStack(spacing: -18) { Portrait(person: .emmi, actor: t.1); Portrait(person: .emmi, actor: t.2) }.frame(height: 88).frame(maxWidth: .infinity) }.padding([.top, .horizontal], 16).frame(height: 176).background(Color(t.3)).clipShape(.rect(cornerRadius: 28, style: .continuous)) } }
            }.padding(.horizontal, 16)
        }.background(A.page)
    }
}

// MARK: Read

private let boards: [(String, String, UInt32)] = [("The Long Lantern", "Salt Orchard", 0x8E3F45), ("The Hidden Lantern", "Silver Signal", 0x35564F), ("The Seventh Lantern", "Distant Lantern", 0x2F4A73), ("The Green Lantern", "Hollow Harbour", 0x5D6B2E), ("The Distant Lantern", "Seventh Orchard", 0x9A6A2B), ("The Broken Lantern", "Winter Signal", 0x5B3D6E), ("The Quiet Lantern", "Paper Station", 0x23323A)]
private struct Board: View { let b: (String, String, UInt32); var big = false; var body: some View { VStack(alignment: .leading, spacing: 4) { Text(b.0).at(face(.news, big ? 25 : 17, 600, optical: 24), .white).lineSpacing(-2); Spacer(); Text(b.1).at(o(big ? 13 : 11, 500), .white.opacity(0.85)) }.padding(big ? 14 : 10).padding(.leading, 5).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).background(Color(b.2)).overlay(alignment: .leading) { LinearGradient(colors: [.black.opacity(0.28), .black.opacity(0.05)], startPoint: .leading, endPoint: .trailing).frame(width: 7) }.clipShape(.rect(cornerRadii: .init(topLeading: 3, bottomLeading: 3, bottomTrailing: 8, topTrailing: 8))).aspectRatio(0.67, contentMode: .fit).shadow(color: .black.opacity(0.22), radius: 5, y: 3) } }
struct ReadLibrary: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Library").at(o(34, 700), P.fg).tracking(-0.8).padding(.top, 4)
                HStack(spacing: 20) { Board(b: boards[0], big: true).frame(height: 204); VStack(alignment: .leading, spacing: 0) { Text("The Long Lantern").at(face(.news, 27, 600, optical: 28), P.fg); Text("Salt Orchard").at(o(16), P.muted).padding(.top, 3); Spacer(); Text("Chapter 1, page 16").at(o(16, 600), P.fg); GeometryReader { g in Capsule().fill(P.line).overlay(alignment: .leading) { Capsule().fill(P.fg).frame(width: g.size.width * 0.06) } }.frame(height: 5).padding(.vertical, 9); Text("Continue").at(o(16, 700), P.onInk).frame(maxWidth: .infinity).frame(height: 46).background(P.fg, in: .capsule) } }.frame(height: 204).padding(.top, 16)
                HStack(spacing: 22) { ForEach(["All", "Reading", "Finished"], id: \.self) { Text($0).at(o(17, $0 == "All" ? 700 : 500), $0 == "All" ? P.fg : P.muted) }; Spacer(); Text("64 books").at(o(15), P.muted) }.padding(.top, 30).padding(.bottom, 14)
                LazyVGrid(columns: Array(repeating: GridItem(spacing: 16, alignment: .top), count: 3), spacing: 22) { ForEach(boards.dropFirst(), id: \.0) { b in Board(b: b) } }
            }.padding(.horizontal, 20)
        }.background(P.main).safeAreaInset(edge: .bottom, spacing: 0) { Dock { Hint(t: "Titles, authors and words"); Ring(s: "arrow.up.arrow.down"); Ring(s: "plus", ink: true) } }
    }
}
#if os(iOS)
/// The page set as Read sets it: justified and hyphenated.
private struct Setting: UIViewRepresentable {
    let text: String, ink: UIColor
    func makeUIView(context: Context) -> UILabel { let l = UILabel(); l.numberOfLines = 0; l.lineBreakMode = .byClipping; l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal); l.setContentCompressionResistancePriority(.defaultLow, for: .vertical); return l }
    func updateUIView(_ l: UILabel, context: Context) {
        let p = NSMutableParagraphStyle(); p.alignment = .justified; p.hyphenationFactor = 1; p.lineSpacing = 7; p.firstLineHeadIndent = 24
        l.attributedText = NSAttributedString(string: text, attributes: [.font: UIFont(descriptor: UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body).withDesign(.serif)!, size: 19), .foregroundColor: ink, .paragraphStyle: p])
    }
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? { CGSize(width: proposal.width ?? 350, height: proposal.height ?? 500) }
}
private let prose = "ledger. Window amber mirror ledger market weather mirror market ferry. Salt signal morning morning market granite garden window amber ferry. Salt orchard mirror salt mirror salt granite willow harbour.\nEmber river ledger candle amber keeper window hollow station. Lantern weather salt river signal thistle letter ledger garden granite willow signal weather window bridge. Thistle weather ledger cedar keeper river harbour amber ferry station hollow granite cedar. Ledger mirror market thistle garden market morning hollow letter. Station harbour garden candle weather willow signal orchard station ferry keeper orchard letter. Amber lantern letter amber amber weather river market bridge orchard.\nHarbour weather orchard station window window morning weather winter window orchard ledger harbour willow. Copper lantern cedar granite orchard bridge amber road market amber market willow morning amber."
struct ReadPage: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let page = lit(0xFBFAF7, 0x000000)
        VStack(spacing: 0) {
            HStack(spacing: 4) { Symbol(name: "chevron.left", size: 19, weight: .semibold).frame(width: 44, height: 44); VStack(alignment: .leading, spacing: 0) { Text("The Long Lantern").at(o(16, 600), P.fg); Text("Chapter 1").at(o(14), P.muted) }; Spacer(); ForEach(["list.bullet", "magnifyingglass", "textformat.size", "bookmark"], id: \.self) { Symbol(name: $0, size: 19).frame(width: 44, height: 44) } }.foregroundStyle(P.fg).padding(.horizontal, 10).padding(.bottom, 8)
            Setting(text: prose, ink: scheme == .dark ? UIColor(white: 0.86, alpha: 1) : UIColor(white: 0.1, alpha: 1)).frame(maxHeight: .infinity).padding(.horizontal, 24).clipped()
            VStack(spacing: 10) {
                HStack(spacing: 3) { ForEach(0..<26, id: \.self) { i in Capsule().fill(i == 0 ? P.fg : P.fg.opacity(0.2)).frame(height: i == 0 ? 10 : 6) } }.frame(height: 26)
                HStack { Text("Page 16 of 26").at(o(15, 600), P.fg); Spacer(); Text("10 left in chapter").at(o(15), P.muted); Spacer(); Text("2%").at(o(15), P.muted) }
            }.padding(.horizontal, 24).padding(.top, 14).padding(.bottom, 6)
        }.background(page)
    }
}

// MARK: Timeline

private func c2(_ a: Double, _ b: Double) -> CLLocationCoordinate2D { .init(latitude: a, longitude: b) }
private let home = c2(-33.8935, 151.2478), cafe = c2(-33.8850, 151.2300), work = c2(-33.8640, 151.2070), market = c2(-33.8790, 151.2045), gym = c2(-33.8868, 151.2100)
private enum T { static let panel = lit(0xFFFFFF, 0x17181C), fg = lit(0x141519, 0xF6F7F9), soft = lit(0x565A63, 0xB2B6BF), line = lit(0xE4E6EA, 0x2C2E34), orange = Color(0xFB9331), brown = Color(0xA9826B), violet = Color(0x6A5CF6), green = Color(0x2FB864), teal = Color(0x16B1C2), pink = Color(0xF7375F), yellow = Color(0xF6BC14) }
private struct Pin: View { let s: String, c: Color; var size: CGFloat = 36; var body: some View { Symbol(name: s, size: size * 0.44, weight: .semibold).foregroundStyle(.white).frame(width: size, height: size).background(c, in: .circle) } }
private struct DayMap: View {
    var trip = false
    var body: some View {
        Map(initialPosition: .region(.init(center: c2(trip ? -33.8895 : -33.8995, 151.2265), span: .init(latitudeDelta: trip ? 0.046 : 0.071, longitudeDelta: 0.05))), interactionModes: []) {
            if !trip { MapPolyline(coordinates: [home, c2(-33.8915, 151.2410), c2(-33.8880, 151.2360), cafe]).stroke(T.green, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round)); MapPolyline(coordinates: [work, c2(-33.8700, 151.2060), market]).stroke(T.teal, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round)); MapPolyline(coordinates: [market, c2(-33.8830, 151.2080), gym]).stroke(T.green, style: .init(lineWidth: 5, lineCap: .round, lineJoin: .round)) }
            MapPolyline(coordinates: [cafe, c2(-33.8800, 151.2305), c2(-33.8762, 151.2262), c2(-33.8738, 151.2150), c2(-33.8725, 151.2090), c2(-33.8690, 151.2080), work]).stroke(T.violet, style: .init(lineWidth: trip ? 7 : 5, lineCap: .round, lineJoin: .round))
            ForEach(trip ? [("cup.and.saucer.fill", T.brown, cafe), ("briefcase.fill", T.violet, work)] : [("house.fill", T.orange, home), ("cup.and.saucer.fill", T.brown, cafe), ("briefcase.fill", T.violet, work), ("cart.fill", T.yellow, market), ("dumbbell.fill", T.pink, gym)], id: \.0) { s, c, at in Annotation("", coordinate: at, anchor: .center) { Pin(s: s, c: c, size: 32).overlay { Circle().stroke(.white, lineWidth: 2.5) } } }
        }.mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll)).mapControlVisibility(.hidden)
    }
}
private struct Sheet<C: View>: View { let h: CGFloat; @ViewBuilder let c: C; var body: some View { VStack(alignment: .leading, spacing: 0) { Capsule().fill(T.line).frame(width: 38, height: 5).frame(maxWidth: .infinity).padding(.top, 8); c }.padding(.horizontal, 20).frame(height: h, alignment: .top).clipped().background(T.panel, in: .rect(topLeadingRadius: 34, topTrailingRadius: 34, style: .continuous)).ignoresSafeArea(edges: .bottom) } }
struct TimelineDay: View {
    private let rows: [(String, String, String, Color, String, CGFloat, String, String, Color)] = [("00:00", "house.fill", "Home", T.orange, "8h 32m", 62, "figure.walk", "Walk 31 min, 2.6 km", T.green), ("09:02", "cup.and.saucer.fill", "Bluebird Café", T.brown, "50 min", 40, "car.fill", "Drive 10 min, 5.3 km", T.violet), ("10:02", "briefcase.fill", "Work", T.violet, "7h 17m", 58, "bicycle", "Cycle 11 min, 3.3 km", T.teal), ("17:30", "dumbbell.fill", "Fitness First", T.pink, "1h 4m", 42, "", "", T.green)]
    var body: some View {
        ZStack(alignment: .bottom) {
            DayMap().ignoresSafeArea()
            Sheet(h: 500) {
                HStack { VStack(alignment: .leading, spacing: 0) { Text("Wednesday").at(o(30, 700), T.fg).tracking(-0.7); Text("2 December, 12 km, 9,412 steps").at(o(16), T.soft) }; Spacer(); ForEach(["play.fill", "calendar"], id: \.self) { Symbol(name: $0, size: 18, weight: .semibold).foregroundStyle(T.fg).frame(width: 46, height: 46).background(T.line, in: .circle) } }.padding(.top, 8)
                HStack(spacing: 2) { ForEach(Array([(T.orange, 8.53), (T.green, 0.52), (T.brown, 0.83), (T.violet, 7.45), (T.teal, 0.2), (T.pink, 1.07), (T.green, 0.3), (T.yellow, 1.0), (T.line, 4.1)].enumerated()), id: \.offset) { _, s in s.0.frame(width: 346 * s.1 / 24) } }.frame(height: 14).clipShape(.capsule).padding(.top, 16)
                HStack { ForEach(["0", "6", "12", "18", "24"], id: \.self) { Text($0).at(o(13), T.soft); if $0 != "24" { Spacer() } } }.padding(.top, 5).padding(.bottom, 10)
                ForEach(rows, id: \.2) { r in
                    HStack(alignment: .top, spacing: 14) { Text(r.0).at(o(15), T.soft).frame(width: 44, alignment: .leading).padding(.top, 8)
                        VStack(spacing: 0) { Pin(s: r.1, c: r.3, size: 38); if !r.6.isEmpty { Rectangle().fill(r.8).frame(width: 5, height: 40) } }
                        VStack(alignment: .leading, spacing: 0) { HStack { Text(r.2).at(o(19, 600), T.fg); Spacer(); Text(r.4).at(o(17, 700), T.fg) }.frame(height: 38); if !r.6.isEmpty { HStack(spacing: 8) { Symbol(name: r.6, size: 14, weight: .semibold); Text(r.7).font(o(16)) }.foregroundStyle(T.soft).frame(height: 40) } } } }
            }
        }.overlay(alignment: .topTrailing) { Symbol(name: "person.fill", size: 17).foregroundStyle(T.fg).frame(width: 46, height: 46).background(T.panel, in: .circle).padding(.trailing, 16).padding(.top, 4) }
        .overlay(alignment: .topLeading) { HStack(spacing: 0) { ForEach(["location.fill", "flame.fill", "globe"], id: \.self) { Symbol(name: $0, size: 17, weight: .semibold).foregroundStyle(T.fg).frame(width: 46, height: 46) } }.background(T.panel, in: .capsule).padding(.leading, 16).padding(.top, 4) }
    }
}
struct TimelineTrip: View {
    private let v: [Double] = (0..<90).map { i in let x = Double(i) / 89; return min(1, x * 9) * min(1, (1 - x) * 9) * (46 + 10 * sin(x * 21) + 6 * sin(x * 47)) * (x > 0.42 && x < 0.5 ? 0.3 : 1) }
    var body: some View {
        ZStack(alignment: .bottom) {
            DayMap(trip: true).ignoresSafeArea()
            Sheet(h: 470) {
                HStack(spacing: 14) { Pin(s: "car.fill", c: T.violet, size: 52); VStack(alignment: .leading, spacing: 0) { Text("Drive").at(o(28, 700), T.fg).tracking(-0.6); Text("Bluebird Café to Work").at(o(16), T.soft) }; Spacer(); Symbol(name: "xmark", size: 17, weight: .bold).foregroundStyle(T.fg).frame(width: 46, height: 46).background(T.line, in: .circle) }.padding(.top, 10)
                HStack { ForEach([("10", "min"), ("5.4", "km"), ("33", "km/h")], id: \.1) { n, u in HStack(alignment: .firstTextBaseline, spacing: 4) { Text(n).at(o(38, 700), T.fg).tracking(-1); Text(u).at(o(17, 600), T.soft) }; if u != "km/h" { Spacer() } } }.padding(.top, 18)
                HStack { Text("Speed").at(o(18, 700), T.fg); Spacer(); Text("36 km/h fastest").at(o(15), T.soft) }.padding(.top, 20)
                Curve(v: v, lo: 0, hi: 62, area: true).fill(LinearGradient(colors: [T.violet.opacity(0.45), T.violet.opacity(0.04)], startPoint: .top, endPoint: .bottom)).overlay { Curve(v: v, lo: 0, hi: 62).stroke(T.violet, style: .init(lineWidth: 3.5, lineCap: .round, lineJoin: .round)) }.frame(height: 104).padding(.horizontal, -20).padding(.top, 8)
                HStack { Text("12:34"); Spacer(); Text("12:39"); Spacer(); Text("12:44") }.at(o(14), T.soft).padding(.top, 6)
                HStack { Text("Height").at(o(18, 700), T.fg); Spacer(); Text("77 m up, 84 m down").at(o(15), T.soft) }.padding(.top, 18)
            }
        }
    }
}
#endif

// MARK: Browser, Spotlight (Mac)

private let tabs: [(String, UInt32, String)] = [("aza", 0x111111, "a"), ("aza · GitHub", 0x24292F, "g"), ("Forgejo", 0xD8592B, "F"), ("Socratic dialogue", 0x6B6F76, "W"), ("What is Entropy?", 0x5A6B7A, "J"), ("Kolmogorov complexity", 0x6B6F76, "W"), ("Hacker News", 0xF0652F, "Y"), ("Evolutionary Psychology", 0x3B3F46, "L")]
private struct Side: View {
    let on: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack { Symbol(name: "magnifyingglass", size: 13, weight: .semibold); Text(on == "New Tab" ? "Search or enter address" : "en.wikipedia.org").at(o(14, 500), on == "New Tab" ? P.muted : P.fg); Spacer() }.foregroundStyle(P.muted).padding(.horizontal, 12).frame(height: 36).background(P.main, in: .rect(cornerRadius: 10, style: .continuous)).overlay { RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(P.fg.opacity(0.1), lineWidth: 1) }.padding(.bottom, 10)
            ForEach(tabs, id: \.0) { t in row(t.0, Text(t.2).at(o(11, 700), .white).frame(width: 20, height: 20).background(Color(t.1), in: .rect(cornerRadius: 5)), on: t.0 == on) }
            row("New Tab", Symbol(name: "plus", size: 13, weight: .semibold).foregroundStyle(P.fg).frame(width: 20, height: 20), on: on == "New Tab"); Spacer()
        }.padding(.horizontal, 12).padding(.top, 52).frame(width: 264)
    }
    private func row(_ t: String, _ i: some View, on: Bool) -> some View { HStack(spacing: 11) { i; Text(t).at(o(14, on ? 600 : 500), P.fg).lineLimit(1); Spacer(); if on && t != "New Tab" { Symbol(name: "xmark", size: 11, weight: .semibold).foregroundStyle(P.muted) } }.padding(.horizontal, 10).frame(height: 36).background(on ? P.fg.opacity(0.11) : .clear, in: .rect(cornerRadius: 10, style: .continuous)) }
}
private struct Sky: View { var body: some View { Color.clear.overlay { if let i = picture("morning", 1600) { Image(decorative: i, scale: 1).resizable().scaledToFill() } }.clipped() } }
struct BrowserStart: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View { ZStack(alignment: .leading) { Sky().overlay { if scheme == .dark { Color(0x05070F).opacity(0.62) } }; Side(on: "New Tab").frame(maxHeight: .infinity).background(P.main.opacity(scheme == .dark ? 0.72 : 0.74)) } }
}
struct BrowserPage: View {
    private let text = ["Socratic dialogue is a genre of prose in which a question is turned over until the person answering sees what they had assumed. Someone claims to know what courage is, is asked for an example, and finds the example does not hold.", "The questioner offers no doctrine. The method works on whatever the other person says, which is why the conversations end more often in a better question than in an answer.", "Later writers kept the form for teaching. Two voices on a page let a reader disagree with one of them and still be reading the argument."]
    var body: some View {
        HStack(spacing: 0) {
            Side(on: "Socratic dialogue").frame(maxHeight: .infinity).background(lit(0xF4F4F6, 0x0F0F11))
            VStack(alignment: .leading, spacing: 0) { Text("Socratic dialogue").at(face(.news, 40, 500, optical: 48), lit(0x141414, 0xF0F0F0)); lit(0xD8D8DC, 0x333338).frame(height: 1).padding(.vertical, 14); HStack(alignment: .top, spacing: 36) { VStack(alignment: .leading, spacing: 18) { ForEach(text, id: \.self) { Text($0) } }.at(face(.news, 19, 400, optical: 18), lit(0x202020, 0xDADADA)).lineSpacing(6); VStack(alignment: .leading, spacing: 8) { Fill(album: album("Open Mic"), pixels: 700).frame(width: 230, height: 210).clipShape(.rect(cornerRadius: 4)); Text("A conversation at a bar, 1895").at(o(13), P.muted) }.frame(width: 230) }; Spacer() }.padding(.horizontal, 60).padding(.top, 46).frame(maxWidth: .infinity, alignment: .leading).background(lit(0xFFFFFF, 0x1A1A1D)).clipShape(.rect(cornerRadius: 12, style: .continuous)).padding(.vertical, 8).padding(.trailing, 8)
        }.background(lit(0xF4F4F6, 0x0F0F11))
    }
}
struct SpotlightCards: View {
    @Environment(\.colorScheme) private var scheme
    private func card(_ q: String, @ViewBuilder _ a: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) { Symbol(name: "magnifyingglass", size: 20, weight: .semibold).foregroundStyle(P.muted); Text(q).at(o(22, 500), P.fg); Spacer() }.padding(.horizontal, 22).frame(height: 62)
            a().padding(.horizontal, 22).padding(.top, 8).frame(height: 138, alignment: .topLeading).frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) { ForEach([("return", "Copy"), ("globe", "Web"), ("doc", "Files")], id: \.1) { s, t in HStack(spacing: 8) { Symbol(name: s, size: 13, weight: .semibold); Text(t).font(o(14, 600)) }.foregroundStyle(t == "Copy" ? P.fg : P.muted).frame(maxWidth: .infinity) } }.frame(height: 46).overlay(alignment: .top) { P.line.frame(height: 1) }
        }.frame(width: 520).background(lit(0xFFFFFF, 0x1A1A1D), in: .rect(cornerRadius: 26, style: .continuous)).overlay { RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(P.fg.opacity(0.1), lineWidth: 1) }.shadow(color: .black.opacity(0.28), radius: 28, y: 14)
    }
    var body: some View {
        ZStack { Sky().overlay { if scheme == .dark { Color(0x05070F).opacity(0.6) } }
            VStack(spacing: 32) {
                HStack(spacing: 32) {
                    card("100 usd in yen * 10") { VStack(alignment: .leading, spacing: 0) { Text("¥161,400").at(o(68, 700), P.fg).tracking(-2.4); Text("1 US dollar is 161.4 yen").at(o(17), P.muted) } }
                    card("3pm london in tokyo") { VStack(alignment: .leading, spacing: 0) { HStack(alignment: .firstTextBaseline, spacing: 14) { Text("00:00").at(o(68, 700), P.fg).tracking(-2.4); Text("Tuesday").at(o(26, 600), P.fg) }; Text("2 hours behind you").at(o(17), P.muted) } }
                }
                HStack(spacing: 32) {
                    card("define serendipity") { VStack(alignment: .leading, spacing: 6) { HStack(alignment: .firstTextBaseline, spacing: 12) { Text("serendipity").at(face(.news, 36, 600, optical: 40), P.fg); Text("noun, ˌsɛr(ə)nˈdɪpɪti").at(o(16), P.muted) }; Text("The occurrence of events by chance in a happy or beneficial way").at(o(18), P.fg).lineSpacing(3) } }
                    card("#ff5733") { HStack(spacing: 20) { RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(0xFF5733)).frame(width: 116, height: 112); VStack(alignment: .leading, spacing: 5) { Text("#FF5733").at(o(34, 700), P.fg); Text("rgb 255 87 51").at(o(17), P.muted); Text("hsl 11 100% 60%").at(o(17), P.muted) } } }
                }
            }
        }
    }
}
