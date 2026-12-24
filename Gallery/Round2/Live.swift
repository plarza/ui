import SwiftUI

// Stream 3, Live: the sound is the interface. Every song is drawn as its own waveform, and the waveform is cut out of
// its cover, so you see how loud it gets, where the chorus is and which record it is at once. The words are always on.

private enum V {
    static let page = lit(0xFFFFFF, 0x000000), fg = lit(0x121110, 0xFFFFFF), soft = lit(0x5B5752, 0xBCB7B1), faint = lit(0x77726C, 0x8F8A84), fill = lit(0xF2F0ED, 0x1B1917), ghost = lit(0xC9C4BE, 0x4A4641)
}
private func o(_ s: CGFloat, _ w: CGFloat = 500, tab: Bool = false) -> Font { face(.onest, s, w, tabular: tab) }

/// A song's loudness with its cover showing through the bars. Past is full colour, to come is faded.
struct Cutout: View {
    let song: String, album: Album; var bars = 64, played = 1.0, rest = 0.3, fill = 0.66
    var body: some View {
        let v = wave(song, bars)
        ZStack {
            Fill(album: album).saturation(1.25).opacity(rest); Fill(album: album).saturation(1.25).mask(alignment: .leading) { GeometryReader { g in Rectangle().frame(width: g.size.width * played) } }
        }.mask { Bars(values: v, fill: fill) }
    }
}
private struct Foot: View {
    var on = "Home"
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) { VStack(alignment: .leading, spacing: 0) { Text("Low Tide").at(o(16, 700), V.fg); Text("Paper Harbour").at(o(13), V.soft) }.fixedSize(); Cutout(song: "Low Tide", album: ferry, bars: 44, played: 0.44).frame(height: 38); Symbol(name: "pause.fill", size: 26).foregroundStyle(V.fg).frame(width: 40) }.padding(.horizontal, 20).frame(height: 60)
            HStack { ForEach(["Home", "Library", "Search"], id: \.self) { Text($0).at(o(16, $0 == on ? 700 : 500), $0 == on ? V.fg : V.faint).frame(maxWidth: .infinity) } }.frame(height: 40)
        }.background { V.page.ignoresSafeArea() }.overlay(alignment: .top) { V.fg.opacity(0.1).frame(height: 0.75) }
    }
}

struct LiveHome: View {
    private let going: [(String, Album, Double, String)] = [("Red Sky", album("Small Hours"), 0.62, "1:49 left"), ("Violet Hour", album("Violet Hour"), 0.3, "2:42 left")]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text("Home").at(o(34, 700), V.fg).tracking(-0.9); Spacer(); Symbol(name: "person.fill", size: 16).foregroundStyle(V.fg).frame(width: 40, height: 40).background(V.fill, in: .circle) }.padding(.top, 4)
                Cutout(song: "Low Tide", album: ferry, bars: 46, played: 0.44).frame(height: 168).padding(.top, 14)
                HStack(alignment: .bottom) { VStack(alignment: .leading, spacing: 0) { Text("Low Tide").at(o(30, 700), V.fg).tracking(-0.7); Text("Paper Harbour").at(o(17), V.soft) }; Spacer(); Symbol(name: "pause.fill", size: 25).foregroundStyle(V.page).frame(width: 62, height: 62).background(V.fg, in: .circle) }.padding(.top, 12)
                ForEach(going, id: \.0) { g in HStack(spacing: 14) { Art(album: g.1, pixels: 200).frame(width: 54, height: 54).clipShape(.rect(cornerRadius: 8, style: .continuous)); VStack(alignment: .leading, spacing: 1) { Text(g.0).at(o(17, 600), V.fg); Text(g.3).at(o(14), V.soft) }.frame(width: 104, alignment: .leading); Cutout(song: g.0, album: g.1, bars: 40, played: g.2).frame(height: 44) }.padding(.top, 16) }
                Text("Pinned").at(o(20, 700), V.fg).padding(.top, 28).padding(.bottom, 12)
                LazyVGrid(columns: Array(repeating: GridItem(spacing: 10, alignment: .top), count: 4), spacing: 14) { ForEach(library[3...10]) { a in VStack(alignment: .leading, spacing: 5) { Art(album: a, pixels: 320).clipShape(.rect(cornerRadius: 8, style: .continuous)); Text(a.title).at(o(12, 600), V.fg).lineLimit(1) } } }
            }.padding(.horizontal, 20)
        }.background(V.page).safeAreaInset(edge: .bottom, spacing: 0) { Foot() }
    }
}
struct LiveAlbum: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .bottom, spacing: 16) {
                    Art(album: ferry, pixels: 640).frame(width: 148, height: 148).clipShape(.rect(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) { Text("Night Ferry").at(o(28, 700), V.fg).tracking(-0.7); Text("Paper Harbour").at(o(17), V.soft); Text("2026 · 41 min\nFLAC 24/96").at(o(14), V.faint).padding(.top, 4) }
                }.padding(.top, 52)
                HStack(spacing: 10) { HStack(spacing: 9) { Symbol(name: "pause.fill", size: 18); Text("Pause").font(o(17, 600)) }.foregroundStyle(V.page).frame(maxWidth: .infinity).frame(height: 50).background(V.fg, in: .capsule); ForEach(["shuffle", "pin", "arrow.down"], id: \.self) { Symbol(name: $0, size: 18, weight: .semibold).foregroundStyle(V.fg).frame(width: 50, height: 50).background(V.fill, in: .circle) } }.padding(.top, 16).padding(.bottom, 10)
                ForEach(Music.tracks) { t in
                    let now = t.id == 3, p = t.time.split(separator: ":").map { Double($0)! }, len = (p[0] * 60 + p[1]) / 370
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 0) { Text(t.title).at(o(16, now ? 700 : 600), V.fg).lineLimit(1).fixedSize(); Text(t.time).at(o(13, 500, tab: true), V.faint) }.frame(width: 134, alignment: .leading)
                        GeometryReader { g in Cutout(song: t.title, album: ferry, bars: Int(56 * len), played: now ? 0.44 : 1, rest: 0.28).frame(width: g.size.width * len) }.frame(height: 36).opacity(now ? 1 : 0.85)
                    }.frame(height: 52)
                }
            }.padding(.horizontal, 20)
        }.background(V.page)
        .overlay(alignment: .top) { HStack { Symbol(name: "chevron.left", size: 18, weight: .semibold); Spacer(); Symbol(name: "ellipsis", size: 18) }.foregroundStyle(V.fg).padding(.horizontal, 20).frame(height: 44).background(V.page) }
        .safeAreaInset(edge: .bottom, spacing: 0) { Foot(on: "Library") }
    }
}
private struct Keys: View { var body: some View { HStack { Symbol(name: "shuffle", size: 20, weight: .semibold).foregroundStyle(V.soft); Spacer(); Symbol(name: "backward.fill", size: 32); Spacer(); Symbol(name: "pause.fill", size: 50); Spacer(); Symbol(name: "forward.fill", size: 32); Spacer(); Symbol(name: "repeat", size: 20, weight: .semibold).foregroundStyle(V.soft) }.foregroundStyle(V.fg).frame(height: 60) } }
private struct Top: View {
    var body: some View { VStack(spacing: 0) { Capsule().fill(V.fg.opacity(0.25)).frame(width: 38, height: 5).padding(.top, 6); HStack(spacing: 14) { Art(album: ferry, pixels: 260).frame(width: 64, height: 64).clipShape(.rect(cornerRadius: 10, style: .continuous)); VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(24, 700), V.fg).tracking(-0.5); Text("Paper Harbour").at(o(16), V.soft) }; Spacer(); Symbol(name: "plus", size: 21, weight: .semibold).foregroundStyle(V.fg).frame(width: 48, height: 48).background(V.fill, in: .circle) }.padding(.top, 16) } }
}
private struct Extras: View { var on = ""; var body: some View { HStack { ForEach(["Lyrics", "Queue", "AirPlay"], id: \.self) { Text($0).at(o(16, 600), $0 == on ? V.page : V.fg).frame(maxWidth: .infinity).frame(height: 44).background($0 == on ? V.fg : V.fill, in: .capsule) } } } }
struct LivePlayer: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Top(); Spacer(minLength: 0)
            VStack(alignment: .leading, spacing: 10) { Text(verse[3]).at(o(24, 600), V.ghost); Text(verse[4]).at(o(42, 700), V.fg).tracking(-1.2); Text(verse[5]).at(o(24, 600), V.faint) }.fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Cutout(song: "Low Tide", album: ferry, bars: 44, played: 0.44, rest: 0.26).frame(height: 230).padding(.horizontal, -4)
                .overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(V.fg).frame(width: 3, height: g.size.height + 20).offset(x: g.size.width * 0.44, y: -10) } }
            HStack { Text("1:48"); Spacer(); Text("-2:17") }.at(o(14, 600, tab: true), V.soft).padding(.top, 14)
            Keys().padding(.top, 10); Extras().padding(.top, 18)
        }.padding(.horizontal, 24).padding(.bottom, 6).background(V.page)
    }
}
struct LiveLyrics: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Top()
            VStack(alignment: .leading, spacing: 18) { ForEach(Array(verse.enumerated().dropFirst(3).dropLast()), id: \.offset) { i, l in
                Group { if i == 4 { Text("Low tide, ").foregroundStyle(V.fg) + Text("low tide").foregroundStyle(V.ghost) } else { Text(l).foregroundStyle(i < 4 ? V.ghost : V.faint) } }.font(o(i == 4 ? 46 : 30, 700)).tracking(-1).fixedSize(horizontal: false, vertical: true) } }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 28).cut()
            Cutout(song: "Low Tide", album: ferry, bars: 60, played: 0.44, rest: 0.26).frame(height: 88); Keys().padding(.top, 10); Extras(on: "Lyrics").padding(.top, 14)
        }.padding(.horizontal, 24).padding(.bottom, 6).background(V.page)
    }
}
struct LiveQueue: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Top()
            HStack { Text("Next").at(o(20, 700), V.fg); Spacer(); Text("Clear").at(o(16, 600), V.soft) }.padding(.top, 24).padding(.bottom, 4)
            VStack(spacing: 0) { ForEach(Array(upNext.prefix(7).enumerated()), id: \.offset) { _, q in HStack(spacing: 12) { VStack(alignment: .leading, spacing: 0) { Text(q.0).at(o(17, 600), V.fg); Text(q.1.artist).at(o(14), V.soft) }.lineLimit(1).frame(width: 128, alignment: .leading); Cutout(song: q.0, album: q.1, bars: 40).frame(height: 44); Symbol(name: "line.3.horizontal", size: 16).foregroundStyle(V.faint) }.frame(height: 60) } }.cut().padding(.bottom, 18)
            Cutout(song: "Low Tide", album: ferry, bars: 60, played: 0.44, rest: 0.26).frame(height: 88); Keys().padding(.top, 10); Extras(on: "Queue").padding(.top, 14)
        }.padding(.horizontal, 24).padding(.bottom, 6).background(V.page)
    }
}
struct LiveMac: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 2) { ForEach(["Home", "Search", "Playlists", "Podcasts", "Artists", "Albums", "Uploads", "Downloaded", "History"], id: \.self) { p in Text(p).at(o(14, p == "Albums" ? 700 : 500), p == "Albums" ? V.fg : V.soft).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).frame(height: 32).background(p == "Albums" ? V.fill : .clear, in: .rect(cornerRadius: 9, style: .continuous)) }; Spacer() }.frame(width: 148).padding(.horizontal, 12).padding(.top, 52)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 20) { Art(album: ferry, pixels: 420).frame(width: 116, height: 116).clipShape(.rect(cornerRadius: 10, style: .continuous)); VStack(alignment: .leading, spacing: 1) { Text("Night Ferry").at(o(36, 700), V.fg).tracking(-1); Text("Paper Harbour").at(o(17, 600), V.fg); Text("2026 · 41 min · FLAC 24/96").at(o(14), V.soft) }; Spacer(); Text("Pause").at(o(14, 700), V.page).padding(.horizontal, 22).frame(height: 36).background(V.fg, in: .capsule); ForEach(["shuffle", "pin", "arrow.down"], id: \.self) { Symbol(name: $0, size: 15, weight: .semibold).foregroundStyle(V.fg).frame(width: 36, height: 36).background(V.fill, in: .circle) } }.padding(.bottom, 12)
                    ForEach(Music.tracks) { t in let now = t.id == 3, p = t.time.split(separator: ":").map { Double($0)! }, len = (p[0] * 60 + p[1]) / 370
                        HStack(spacing: 14) { Text("\(t.id)").at(o(14, 500, tab: true), V.faint).frame(width: 20, alignment: .leading); Text(t.title).at(o(16, now ? 700 : 500), V.fg).frame(width: 130, alignment: .leading); GeometryReader { g in Cutout(song: t.title, album: ferry, bars: Int(110 * len), played: now ? 0.44 : 1).frame(width: g.size.width * len) }.frame(height: 28); Text(t.time).at(o(14, 500, tab: true), V.faint) }.frame(height: 41) }
                    Spacer(minLength: 0)
                }.padding(.top, 36).padding(.leading, 20).padding(.trailing, 32)
                VStack(alignment: .leading, spacing: 14) { ForEach(Array(verse.enumerated()), id: \.offset) { i, l in Text(l).at(o(i == 4 ? 30 : 19, 700), i == 4 ? V.fg : i < 4 ? V.ghost : V.faint).tracking(-0.4).fixedSize(horizontal: false, vertical: true) }; Spacer(minLength: 0) }.padding(.top, 48).padding(.trailing, 24).frame(width: 256).clipped()
            }
            HStack(spacing: 20) { VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(17, 700), V.fg); Text("Paper Harbour").at(o(14), V.soft) }.fixedSize(); Symbol(name: "backward.fill", size: 18); Symbol(name: "pause.fill", size: 28); Symbol(name: "forward.fill", size: 18); Text("1:48").at(o(13, 600, tab: true), V.soft); Cutout(song: "Low Tide", album: ferry, bars: 128, played: 0.44).frame(height: 76); Text("-2:17").at(o(13, 600, tab: true), V.soft); Symbol(name: "list.bullet", size: 16); Symbol(name: "airplay.audio", size: 16) }.foregroundStyle(V.fg).padding(.horizontal, 24).frame(height: 104).overlay(alignment: .top) { V.fg.opacity(0.1).frame(height: 0.75) }
        }.background(V.page)
    }
}
