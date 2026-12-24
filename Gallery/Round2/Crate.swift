import SwiftUI

// Stream 2, Crate: records as things you own. Home is a crate you flip through, the player is the pile with the next
// sleeves showing, lyrics are on the back of the sleeve, and the Mac is a wall with the record you opened laid out in it.

private enum C {
    static let page = lit(0xF3F1ED, 0x121110), card = lit(0xFFFFFF, 0x1E1C1A), fg = lit(0x181614, 0xF6F3EF), soft = lit(0x5F5A54, 0xB4AEA7), faint = lit(0x757069, 0x8F8982), line = lit(0xDDD8D0, 0x2E2B28)
    static let back = Color(0x33251A), cream = Color(0xF7E9D2), fire = Color(0xE9812B)
}
private func o(_ s: CGFloat, _ w: CGFloat = 500, tab: Bool = false) -> Font { face(.onest, s, w, tabular: tab) }
private struct Sleeve: View {
    let album: Album, side: CGFloat; var r: CGFloat = 4
    var body: some View { Art(album: album, pixels: side > 200 ? 1024 : 420).frame(width: side, height: side).clipShape(.rect(cornerRadius: r)).overlay { RoundedRectangle(cornerRadius: r).strokeBorder(.white.opacity(0.14), lineWidth: 0.75) } }
}
private struct Tabs: View {
    var on = "Crate"
    var body: some View {
        HStack(spacing: 14) {
            Sleeve(album: ferry, side: 44); VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(15, 600), C.fg); Text("Paper Harbour").at(o(13), C.soft) }
            Spacer(); Symbol(name: "pause.fill", size: 24); Symbol(name: "forward.fill", size: 20)
            Rectangle().fill(C.line).frame(width: 1, height: 28); Symbol(name: "square.grid.2x2.fill", size: 19).foregroundStyle(C.soft); Symbol(name: "magnifyingglass", size: 19, weight: .semibold).foregroundStyle(C.soft)
        }.foregroundStyle(C.fg).padding(.horizontal, 16).padding(.top, 10).padding(.bottom, 4).background { C.card.ignoresSafeArea().shadow(color: .black.opacity(0.08), radius: 8, y: -2) }
    }
}

struct CrateHome: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text("Crate").at(o(34, 700), C.fg).tracking(-0.9); Spacer(); Symbol(name: "person.fill", size: 16).foregroundStyle(C.fg).frame(width: 40, height: 40).background(C.card, in: .circle) }.padding(.horizontal, 20).padding(.top, 4)
            ZStack(alignment: .top) {
                let pile = Array(library[1...6].reversed()) + [ferry]
                ForEach(Array(pile.enumerated()), id: \.offset) { i, a in
                    let depth = Double(pile.count - 1 - i)
                    Sleeve(album: a, side: 330).overlay { Color.black.opacity(depth * 0.055) }.shadow(color: .black.opacity(0.32), radius: 7, y: -3).scaleEffect(1 - depth * 0.028, anchor: .top).offset(y: Double(i) * 32)
                }
            }.frame(maxWidth: .infinity).frame(height: 330 + 6 * 32, alignment: .top).padding(.top, 14)
            HStack { VStack(alignment: .leading, spacing: 1) { Text("Night Ferry").at(o(26, 700), C.fg).tracking(-0.6); Text("Paper Harbour, 2026").at(o(16), C.soft) }; Spacer(); Symbol(name: "pause.fill", size: 25).foregroundStyle(C.page).frame(width: 64, height: 64).background(C.fg, in: .circle) }.padding(.horizontal, 36).padding(.top, 18)
            Spacer(minLength: 0)
        }.frame(maxWidth: .infinity, maxHeight: .infinity).background(C.page).safeAreaInset(edge: .bottom, spacing: 0) { Tabs() }
    }
}
private struct Disc: View {
    let side: CGFloat
    var body: some View {
        ZStack {
            Circle().fill(lit(0x141312, 0x2A2724)); ForEach(0..<9) { i in Circle().stroke(.white.opacity(i % 3 == 0 ? 0.13 : 0.06), lineWidth: 1).padding(side * (0.03 + Double(i) * 0.03)) }
            Art(album: ferry, pixels: 420).frame(width: side * 0.36, height: side * 0.36).clipShape(.circle); Circle().fill(C.page).frame(width: 9, height: 9)
        }.frame(width: side, height: side)
    }
}
struct CrateAlbum: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .leading) { Disc(side: 262).offset(x: 122); Sleeve(album: ferry, side: 276).shadow(color: .black.opacity(0.35), radius: 14, x: 5, y: 6) }.padding(.top, 52).padding(.leading, 20)
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) { Text("Night Ferry").at(o(34, 700), C.fg).tracking(-0.9); Text("Paper Harbour").at(o(18), C.soft); Text("2026 · 41 min · FLAC 24/96").at(o(14), C.faint).padding(.top, 2) }
                    Spacer(); Symbol(name: "pause.fill", size: 26).foregroundStyle(C.page).frame(width: 68, height: 68).background(C.fg, in: .circle)
                }.padding(.horizontal, 20).padding(.top, 20)
                VStack(spacing: 0) {
                    ForEach(Music.tracks) { t in
                        let now = t.id == 3
                        HStack(spacing: 12) { Text("\(t.id)").at(o(15, 500, tab: true), now ? C.fire : C.faint).frame(width: 24, alignment: .leading); Text(t.title).at(o(18, now ? 700 : 500), C.fg); if now { Playing(color: C.fire) }; Spacer(); Text(t.time).at(o(15, 500, tab: true), C.faint) }.frame(height: 44).overlay(alignment: .bottom) { C.line.frame(height: 0.75) }
                    }
                }.padding(.horizontal, 20).padding(.top, 12)
            }
        }.background(C.page)
        .overlay(alignment: .top) { HStack { Symbol(name: "chevron.left", size: 18, weight: .semibold); Spacer(); Symbol(name: "shuffle", size: 18); Symbol(name: "pin", size: 18).padding(.leading, 18); Symbol(name: "arrow.down.circle", size: 19).padding(.leading, 18); Symbol(name: "ellipsis", size: 18).padding(.leading, 18) }.foregroundStyle(C.fg).padding(.horizontal, 20).frame(height: 44).background(C.page) }
        .safeAreaInset(edge: .bottom, spacing: 0) { Tabs() }
    }
}
private struct Bar: View {
    var body: some View { VStack(spacing: 8) { GeometryReader { g in Capsule().fill(C.fg.opacity(0.16)).overlay(alignment: .leading) { Capsule().fill(C.fg).frame(width: g.size.width * 0.44) } }.frame(height: 7); HStack { Text("1:48"); Spacer(); Text("-2:17") }.at(o(13, 600, tab: true), C.soft) } }
}
private struct Keys: View {
    var body: some View { HStack { Symbol(name: "shuffle", size: 20, weight: .semibold).foregroundStyle(C.soft); Spacer(); Symbol(name: "backward.fill", size: 32); Spacer(); Symbol(name: "pause.fill", size: 34).foregroundStyle(C.page).frame(width: 84, height: 84).background(C.fg, in: .circle); Spacer(); Symbol(name: "forward.fill", size: 32); Spacer(); Symbol(name: "repeat", size: 20, weight: .semibold).foregroundStyle(C.soft) }.foregroundStyle(C.fg) }
}
struct CratePlayer: View {
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(C.fg.opacity(0.25)).frame(width: 38, height: 5).padding(.top, 6)
            ZStack {
                Sleeve(album: album("Small Hours"), side: 256).offset(x: 236); Sleeve(album: album("Violet Hour"), side: 276).shadow(color: .black.opacity(0.3), radius: 10).offset(x: 188); Sleeve(album: album("Blue Bay"), side: 276).offset(x: -188)
                Sleeve(album: ferry, side: 312).shadow(color: .black.opacity(0.42), radius: 22, y: 12)
            }.frame(width: 362, height: 330).padding(.top, 26)
            VStack(spacing: 2) { Text("Low Tide").at(o(32, 700), C.fg).tracking(-0.8); Text("Paper Harbour").at(o(18), C.soft) }.padding(.top, 20)
            Bar().padding(.top, 22).padding(.horizontal, 28); Keys().padding(.top, 18).padding(.horizontal, 28)
            Spacer()
            HStack(spacing: 8) { ForEach(Array(upNext.dropFirst(2).prefix(4).enumerated()), id: \.offset) { _, q in Sleeve(album: q.1, side: 52, r: 4) }; Spacer(minLength: 0); Symbol(name: "quote.bubble", size: 21).frame(width: 40, height: 52); Symbol(name: "airplay.audio", size: 21).frame(width: 40, height: 52) }.foregroundStyle(C.fg).padding(.horizontal, 20)
        }.frame(maxWidth: .infinity).padding(.bottom, 8).background(C.page)
    }
}
struct CrateLyrics: View {
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(C.fg.opacity(0.25)).frame(width: 38, height: 5).padding(.top, 6)
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text("Low Tide"); Spacer(); Text("Paper Harbour") }.at(o(14, 600), C.cream.opacity(0.75)); C.cream.opacity(0.3).frame(height: 1).padding(.vertical, 12)
                VStack(alignment: .leading, spacing: 13) { ForEach(Array(verse.dropLast().enumerated()), id: \.offset) { i, l in Text(l).at(o(i == 4 ? 31 : 21, i == 4 ? 700 : 500), i == 4 ? Color(0xFFB45C) : C.cream.opacity(i < 4 ? 0.5 : 0.8)).tracking(-0.3).fixedSize(horizontal: false, vertical: true) } }
                Spacer(minLength: 0)
                HStack { Text("Night Ferry"); Spacer(); Text("3 of 10") }.at(o(13), C.cream.opacity(0.6))
            }.padding(22).frame(width: 362, height: 500).background { ZStack { C.back; Fill(album: ferry, pixels: 96).blur(radius: 40, opaque: true).opacity(0.3) } }.clipShape(.rect(cornerRadius: 5)).shadow(color: .black.opacity(0.35), radius: 18, y: 10).padding(.top, 22)
            Bar().padding(.top, 28).padding(.horizontal, 28); Keys().padding(.top, 8).padding(.horizontal, 28); Spacer(minLength: 0)
        }.frame(maxWidth: .infinity).background(C.page)
    }
}
struct CrateQueue: View {
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(C.fg.opacity(0.25)).frame(width: 38, height: 5).padding(.top, 6)
            HStack(spacing: 16) { Sleeve(album: ferry, side: 96).shadow(color: .black.opacity(0.3), radius: 8, y: 4); VStack(alignment: .leading, spacing: 2) { Text("Low Tide").at(o(24, 700), C.fg); Text("Paper Harbour").at(o(16), C.soft) }; Spacer(); Symbol(name: "pause.fill", size: 24).foregroundStyle(C.page).frame(width: 60, height: 60).background(C.fg, in: .circle) }.padding(.horizontal, 20).padding(.top, 22)
            HStack { Text("Next").at(o(20, 700), C.fg); Spacer(); Text("Clear").at(o(16, 600), C.soft) }.padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 8)
            VStack(spacing: 10) { ForEach(Array(upNext.enumerated()), id: \.offset) { _, q in HStack(spacing: 16) { Sleeve(album: q.1, side: 68).shadow(color: .black.opacity(0.2), radius: 4, y: 2); VStack(alignment: .leading, spacing: 2) { Text(q.0).at(o(18, 600), C.fg); Text(q.1.artist).at(o(15), C.soft) }; Spacer(); Text(q.2).at(o(14, 500, tab: true), C.faint); Symbol(name: "line.3.horizontal", size: 16).foregroundStyle(C.faint) }.padding(.horizontal, 20) } }.cut()
        }.frame(maxWidth: .infinity).background(C.page).ignoresSafeArea(edges: .bottom)
    }
}

struct CrateMac: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 24) { ForEach(["Crate", "Albums", "Artists", "Playlists", "Podcasts", "Uploads", "Downloaded", "History"], id: \.self) { Text($0).at(o(14, $0 == "Albums" ? 700 : 500), $0 == "Albums" ? C.fg : C.soft) }; Spacer(); HStack { Symbol(name: "magnifyingglass", size: 13); Text("Search").font(o(14)); Spacer() }.foregroundStyle(C.soft).padding(.horizontal, 12).frame(width: 190, height: 30).background(C.card, in: .rect(cornerRadius: 8)) }.padding(.leading, 96).padding(.trailing, 20).frame(height: 52)
            VStack(spacing: 0) {
                shelf(["Violet Hour", "Night Ferry", "Glass Hours", "Still Life", "Undergrowth", "Encore"])
                HStack(alignment: .top, spacing: 36) {
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(alignment: .firstTextBaseline, spacing: 12) { Text("Night Ferry").at(o(30, 700), .white).tracking(-0.8); Text("Paper Harbour, 2026, FLAC 24/96").at(o(15), C.cream.opacity(0.85)); Spacer(); ForEach(["pause.fill", "shuffle", "pin", "arrow.down.circle"], id: \.self) { Symbol(name: $0, size: 17).foregroundStyle(.white).padding(.leading, 10) } }.padding(.bottom, 12)
                        HStack(alignment: .top, spacing: 44) { ForEach([0..<5, 5..<10], id: \.self) { r in VStack(spacing: 0) { ForEach(Music.tracks[r]) { t in let now = t.id == 3; HStack(spacing: 10) { Text("\(t.id)").at(o(14, 500, tab: true), C.cream.opacity(0.65)).frame(width: 22, alignment: .leading); Text(t.title).at(o(16, now ? 700 : 500), now ? Color(0xFFB45C) : .white); if now { Playing(color: Color(0xFFB45C), h: 12) }; Spacer(); Text(t.time).at(o(14, 500, tab: true), C.cream.opacity(0.65)) }.frame(height: 34) } } } }
                    }.padding(.top, 24).padding(.leading, 32)
                    Fill(album: ferry).frame(width: 264, height: 264).mask(LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .init(x: 0.4, y: 0.5)))
                }.frame(height: 264).background { ZStack { C.back; Fill(album: ferry, pixels: 96).blur(radius: 60, opaque: true).opacity(0.35) }.clipped() }.overlay(alignment: .topLeading) { Path { p in p.move(to: .init(x: 0, y: 14)); p.addLine(to: .init(x: 15, y: 0)); p.addLine(to: .init(x: 30, y: 14)) }.fill(Color(0x57432C)).frame(width: 30, height: 14).offset(x: 288, y: -13.5) }.padding(.top, 20)
                shelf(["Field Notes", "Kilometre Zero", "Blue Bay", "Small Hours", "Cradle", "Open Mic"]).padding(.top, 20)
            }.frame(maxHeight: .infinity, alignment: .top).clipped()
            HStack(spacing: 18) {
                Sleeve(album: ferry, side: 44); VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(15, 700), C.fg); Text("Paper Harbour").at(o(13), C.soft) }.fixedSize()
                Spacer(); Symbol(name: "shuffle", size: 14).foregroundStyle(C.soft); Symbol(name: "backward.fill", size: 18); Symbol(name: "pause.fill", size: 26); Symbol(name: "forward.fill", size: 18); Symbol(name: "repeat", size: 14).foregroundStyle(C.soft); Spacer()
                Text("1:48").at(o(12, 600, tab: true), C.soft); Capsule().fill(C.fg.opacity(0.16)).frame(width: 240, height: 5).overlay(alignment: .leading) { Capsule().fill(C.fg).frame(width: 106) }; Text("-2:17").at(o(12, 600, tab: true), C.soft); Symbol(name: "quote.bubble", size: 16); Symbol(name: "list.bullet", size: 16); Symbol(name: "airplay.audio", size: 16)
            }.foregroundStyle(C.fg).padding(.horizontal, 20).frame(height: 68).background(C.card)
        }.background(C.page)
    }
    private func shelf(_ names: [String]) -> some View {
        HStack(spacing: 0) { ForEach(names, id: \.self) { n in let a = album(n); if n != names[0] { Spacer(minLength: 0) }; VStack(alignment: .leading, spacing: 6) { Art(album: a, pixels: 420).frame(width: 158, height: 158).clipShape(.rect(cornerRadius: 4)); VStack(alignment: .leading, spacing: 0) { Text(a.title).at(o(14, 600), C.fg); Text(a.artist).at(o(13), C.soft) }.lineLimit(1) }.frame(width: 158) } }.padding(.horizontal, 32).fixedSize(horizontal: false, vertical: true)
    }
}
