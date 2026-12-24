import SwiftUI

// Stream 1, Sleeve: the cover is the room on every screen, not only Now Playing. It runs to the edges of the glass and
// melts into its own colour, and one dock replaces today's two bars.

private enum R {
    static let deep = Color(0x2A1E16), glow = Color(0xF2A048)
    static let page = lit(0xFFFFFF, 0x000000), fg = lit(0x16130F, 0xFFFFFF), soft = lit(0x5E5750, 0xB9B2AB), faint = lit(0x7A726A, 0x918A83), fill = lit(0xF1EEEA, 0x211D1A)
}
private func o(_ s: CGFloat, _ w: CGFloat = 500, tab: Bool = false) -> Font { face(.onest, s, w, tabular: tab) }

private struct Room: View {
    var dim = 0.0
    var body: some View {
        ZStack {
            Fill(album: ferry, pixels: 96).blur(radius: 48, opaque: true).saturation(1.35).scaleEffect(1.25)
            LinearGradient(colors: [.black.opacity(0.12 + dim), .black.opacity(0.5 + dim)], startPoint: .top, endPoint: .bottom)
        }.ignoresSafeArea()
    }
}
/// The cover to the edges, its foot melting into whatever is under it.
private struct Bleed: View {
    let album: Album, height: CGFloat; var solid = 0.62
    var body: some View {
        Fill(album: album).frame(height: height).mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: solid), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
    }
}
/// Playing now and the three places, in one bar.
private struct OneDock: View {
    var place = "house.fill", dark = false
    var body: some View {
        HStack(spacing: 0) {
            HStack(spacing: 10) {
                Art(album: ferry, pixels: 160).frame(width: 44, height: 44).clipShape(.circle).padding(3)
                    .overlay { Circle().stroke(R.fg.opacity(0.15), lineWidth: 3) }.overlay { Circle().trim(from: 0, to: 0.44).stroke(R.fg, style: .init(lineWidth: 3, lineCap: .round)).rotationEffect(.degrees(-90)) }
                VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(15, 600), R.fg); Text("Paper Harbour").at(o(13), R.soft) }.lineLimit(1).fixedSize()
            }.padding(.leading, 7)
            Spacer(minLength: 8)
            Symbol(name: "pause.fill", size: 22).frame(width: 44)
            ForEach(["house.fill", "square.stack.fill", "magnifyingglass"], id: \.self) { s in Symbol(name: s, size: 19, weight: .semibold).foregroundStyle(s == place ? R.fg : R.faint).frame(width: 42, height: 60) }
        }.foregroundStyle(R.fg).padding(.trailing, 10).frame(height: 64).background(dark ? Color(0x3A2C20) : R.page, in: .capsule).overlay { Capsule().strokeBorder(R.fg.opacity(0.1), lineWidth: 1) }.shadow(color: .black.opacity(0.22), radius: 16, y: 6).padding(.horizontal, 12)
    }
}

struct SleeveHome: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    Bleed(album: ferry, height: 424, solid: 0.5)
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 2) { Text("Night Ferry").at(o(40, 700), R.fg).tracking(-1.2); Text("Paper Harbour").at(o(18), R.soft) }
                        Spacer()
                        Symbol(name: "pause.fill", size: 26).foregroundStyle(R.page).frame(width: 68, height: 68).background(R.fg, in: .circle)
                    }.padding(.horizontal, 20)
                }
                LazyVGrid(columns: Array(repeating: GridItem(spacing: 12, alignment: .top), count: 3), spacing: 18) {
                    ForEach(library[1...6]) { a in
                        VStack(alignment: .leading, spacing: 7) { Art(album: a, pixels: 400).clipShape(.rect(cornerRadius: 10, style: .continuous)); VStack(alignment: .leading, spacing: 0) { Text(a.title).at(o(14, 600), R.fg); Text(a.artist).at(o(13), R.soft) }.lineLimit(1) }
                    }
                }.padding(.horizontal, 20).padding(.top, 28)
                Spacer(minLength: 100)
            }
        }.ignoresSafeArea(edges: .top).background(R.page)
        .overlay(alignment: .topTrailing) { Symbol(name: "person.fill", size: 16).foregroundStyle(.white).frame(width: 40, height: 40).glassEffect(.clear.interactive(), in: .circle).padding(.trailing, 20).padding(.top, 4) }
        .safeAreaInset(edge: .bottom) { OneDock() }
    }
}

struct SleeveAlbum: View {
    var body: some View {
        ZStack(alignment: .top) {
            Room(dim: 0.12)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Bleed(album: ferry, height: 430, solid: 0.6)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Night Ferry").at(o(38, 700), .white).tracking(-1.1)
                        HStack(spacing: 6) { Text("Paper Harbour").foregroundStyle(.white); Text("2026 · 41 min · 24/96").foregroundStyle(.white.opacity(0.72)) }.font(o(16, 500)).padding(.top, 2)
                        HStack(spacing: 10) {
                            HStack(spacing: 9) { Symbol(name: "pause.fill", size: 19); Text("Pause").font(o(18, 600)) }.foregroundStyle(R.deep).frame(maxWidth: .infinity).frame(height: 54).background(.white, in: .capsule)
                            ForEach(["shuffle", "pin.fill", "arrow.down", "ellipsis"], id: \.self) { s in Symbol(name: s, size: 19, weight: .semibold).foregroundStyle(.white).frame(width: 54, height: 54).background(.white.opacity(0.18), in: .circle) }
                        }.padding(.top, 18).padding(.bottom, 14)
                        ForEach(Music.tracks) { t in
                            let now = t.id == 3
                            HStack(spacing: 14) {
                                Group { if now { Playing(color: R.glow) } else { Text("\(t.id)").at(o(15, 500, tab: true), .white.opacity(0.62)) } }.frame(width: 22, alignment: .leading)
                                Text(t.title).at(o(18, now ? 700 : 500), now ? R.glow : .white); Spacer(); Text(t.time).at(o(15, 500, tab: true), .white.opacity(0.62))
                            }.frame(height: 47)
                        }
                    }.padding(.horizontal, 20).padding(.top, -128)
                    Spacer(minLength: 90)
                }
            }.ignoresSafeArea(edges: .top)
        }
        .overlay(alignment: .topLeading) { Symbol(name: "chevron.left", size: 18, weight: .semibold).foregroundStyle(.white).frame(width: 44, height: 44).glassEffect(.clear.interactive(), in: .circle).padding(.leading, 16).padding(.top, 2) }
        .safeAreaInset(edge: .bottom) { OneDock(place: "square.stack.fill", dark: true).environment(\.colorScheme, .dark) }
    }
}
struct Playing: View {
    let color: Color; var h: CGFloat = 15
    var body: some View { HStack(alignment: .bottom, spacing: 2.5) { ForEach([0.55, 1, 0.72], id: \.self) { Capsule().fill(color).frame(width: 3.5, height: h * $0) } } }
}

private struct Controls: View {
    var body: some View {
        HStack {
            Symbol(name: "shuffle", size: 20, weight: .semibold).opacity(0.75); Spacer(); Symbol(name: "backward.fill", size: 32); Spacer()
            Symbol(name: "pause.fill", size: 50); Spacer(); Symbol(name: "forward.fill", size: 32); Spacer(); Symbol(name: "repeat", size: 20, weight: .semibold).opacity(0.75)
        }.foregroundStyle(.white).frame(height: 64)
    }
}
private struct Extras: View {
    var on = ""
    var body: some View {
        HStack(spacing: 10) {
            ForEach([("quote.bubble.fill", "Lyrics"), ("list.bullet", "Queue"), ("airplay.audio", "AirPlay"), ("waveform", "Visualizer")], id: \.1) { s, n in
                VStack(spacing: 4) { Symbol(name: s, size: 19, weight: .semibold); Text(n).font(o(12, 600)) }.foregroundStyle(n == on ? R.deep : .white).frame(maxWidth: .infinity).frame(height: 56).background(n == on ? .white : .white.opacity(0.16), in: .rect(cornerRadius: 18, style: .continuous))
            }
        }
    }
}
private struct WaveScrub: View {
    var body: some View {
        VStack(spacing: 6) {
            let v = wave("Low Tide", 80)
            ZStack { Bars(values: v).fill(.white.opacity(0.32)); Bars(values: v).fill(.white).mask(alignment: .leading) { GeometryReader { g in Rectangle().frame(width: g.size.width * 0.44) } } }.frame(height: 40)
            HStack { Text("1:48"); Spacer(); Text("-2:17") }.at(o(13, 600, tab: true), .white.opacity(0.8))
        }
    }
}
private struct Grab: View { var body: some View { Capsule().fill(.white.opacity(0.5)).frame(width: 38, height: 5).padding(.top, 6) } }

struct SleevePlayer: View {
    var body: some View {
        ZStack(alignment: .top) {
            Room()
            Bleed(album: ferry, height: 560, solid: 0.66).ignoresSafeArea(edges: .top)
            VStack(spacing: 0) {
                Grab(); Spacer()
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) { Text("Low Tide").at(o(34, 700), .white).tracking(-0.9); Text("Paper Harbour").at(o(19), .white.opacity(0.85)) }
                    Spacer(); Symbol(name: "plus", size: 22, weight: .semibold).foregroundStyle(.white).frame(width: 52, height: 52).background(.white.opacity(0.18), in: .circle)
                }
                WaveScrub().padding(.top, 16); Controls().padding(.top, 12); Extras().padding(.top, 20)
            }.padding(.horizontal, 24).padding(.bottom, 6)
        }
    }
}
private struct Small: View {
    var body: some View {
        HStack(spacing: 14) {
            Art(album: ferry, pixels: 240).frame(width: 60, height: 60).clipShape(.rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(18, 700), .white); Text("Paper Harbour").at(o(15), .white.opacity(0.8)) }
            Spacer(); Symbol(name: "backward.fill", size: 22).frame(width: 36); Symbol(name: "pause.fill", size: 30).frame(width: 40); Symbol(name: "forward.fill", size: 22).frame(width: 36)
        }.foregroundStyle(.white)
    }
}
struct SleeveLyrics: View {
    var body: some View {
        ZStack(alignment: .top) {
            Room(dim: 0.1)
            VStack(alignment: .leading, spacing: 0) {
                Grab().frame(maxWidth: .infinity); Small().padding(.top, 16)
                VStack(alignment: .leading, spacing: 20) {
                    ForEach(Array(verse.enumerated().dropFirst(2)), id: \.offset) { i, l in Text(l).at(o(33, 700), .white.opacity(i == 4 ? 1 : i < 4 ? 0.36 : 0.56)).tracking(-0.7).fixedSize(horizontal: false, vertical: true) }
                }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 26).cut()
                    .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.05), .init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                WaveScrub(); Extras(on: "Lyrics").padding(.top, 12)
            }.padding(.horizontal, 24).padding(.bottom, 6)
        }
    }
}
struct SleeveQueue: View {
    var body: some View {
        ZStack(alignment: .top) {
            Room(dim: 0.1)
            VStack(alignment: .leading, spacing: 0) {
                Grab().frame(maxWidth: .infinity); Small().padding(.top, 16)
                HStack { Text("Next").at(o(22, 700), .white); Spacer(); Text("Clear").at(o(16, 600), .white.opacity(0.85)) }.padding(.top, 24).padding(.bottom, 6)
                VStack(spacing: 0) {
                    ForEach(Array(upNext.enumerated()), id: \.offset) { _, q in
                        HStack(spacing: 14) {
                            Art(album: q.1, pixels: 180).frame(width: 50, height: 50).clipShape(.rect(cornerRadius: 8, style: .continuous))
                            VStack(alignment: .leading, spacing: 1) { Text(q.0).at(o(17, 600), .white); Text(q.1.artist).at(o(14), .white.opacity(0.75)) }
                            Spacer(); Symbol(name: "line.3.horizontal", size: 17).foregroundStyle(.white.opacity(0.6)).frame(width: 32, height: 44)
                        }.frame(height: 62)
                    }
                }.cut().mask(LinearGradient(stops: [.init(color: .black, location: 0.86), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                WaveScrub(); Extras(on: "Queue").padding(.top, 12)
            }.padding(.horizontal, 24).padding(.bottom, 6)
        }
    }
}

struct SleeveMac: View {
    var body: some View {
        ZStack {
            Room(dim: 0.12)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 2) {
                        ForEach(["Home", "Search", "Playlists", "Podcasts", "Artists", "Albums", "Uploads", "Downloaded", "History"], id: \.self) { p in
                            Text(p).at(o(14, p == "Albums" ? 700 : 500), .white.opacity(p == "Albums" ? 1 : 0.78)).frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).frame(height: 32).background(.white.opacity(p == "Albums" ? 0.16 : 0), in: .rect(cornerRadius: 9, style: .continuous))
                        }; Spacer()
                    }.frame(width: 156).padding(.horizontal, 12).padding(.top, 52)
                    VStack(alignment: .leading, spacing: 0) {
                        Art(album: ferry).frame(width: 372, height: 372).clipShape(.rect(cornerRadius: 14, style: .continuous)).shadow(color: .black.opacity(0.35), radius: 28, y: 14)
                        Text("Night Ferry").at(o(38, 700), .white).tracking(-1.1).padding(.top, 20); Text("Paper Harbour").at(o(18, 600), .white).padding(.top, 2); Text("2026 · 41 min · FLAC 24/96").at(o(14), .white.opacity(0.75)).padding(.top, 3)
                        HStack(spacing: 8) { Text("Pause").at(o(15, 700), R.deep).padding(.horizontal, 26).frame(height: 38).background(.white, in: .capsule); ForEach(["shuffle", "pin.fill", "arrow.down"], id: \.self) { Symbol(name: $0, size: 15, weight: .semibold).foregroundStyle(.white).frame(width: 38, height: 38).background(.white.opacity(0.18), in: .circle) } }.padding(.top, 16); Spacer()
                    }.padding(.top, 44).padding(.leading, 20)
                    VStack(spacing: 0) {
                        ForEach(Music.tracks) { t in
                            let now = t.id == 3
                            HStack(spacing: 14) { Group { if now { Playing(color: R.glow, h: 13) } else { Text("\(t.id)").at(o(14, 500, tab: true), .white.opacity(0.6)) } }.frame(width: 20, alignment: .leading); Text(t.title).at(o(16, now ? 700 : 500), now ? R.glow : .white); Spacer(); Text(t.time).at(o(14, 500, tab: true), .white.opacity(0.6)) }.frame(height: 44)
                        }; Spacer()
                    }.padding(.top, 44).padding(.leading, 40).padding(.trailing, 28).frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 16) { ForEach(Array(verse.enumerated()), id: \.offset) { i, l in Text(l).at(o(21, 700), .white.opacity(i == 4 ? 1 : 0.42)).tracking(-0.3).fixedSize(horizontal: false, vertical: true) }; Spacer(minLength: 0) }.padding(22).frame(width: 268).frame(maxHeight: .infinity, alignment: .top).background(.black.opacity(0.2), in: .rect(cornerRadius: 18, style: .continuous)).clipped().padding(.top, 44).padding(.trailing, 20)
                }
                HStack(spacing: 18) {
                    Art(album: ferry, pixels: 160).frame(width: 46, height: 46).clipShape(.rect(cornerRadius: 8, style: .continuous)); VStack(alignment: .leading, spacing: 1) { Text("Low Tide").at(o(15, 700), .white); Text("Paper Harbour").at(o(13), .white.opacity(0.78)) }.fixedSize()
                    Symbol(name: "backward.fill", size: 18).padding(.leading, 16); Symbol(name: "pause.fill", size: 26); Symbol(name: "forward.fill", size: 18)
                    Text("1:48").at(o(12, 600, tab: true), .white.opacity(0.8)).padding(.leading, 12)
                    ZStack { let v = wave("Low Tide", 150); Bars(values: v).fill(.white.opacity(0.3)); Bars(values: v).fill(.white).mask(alignment: .leading) { GeometryReader { g in Rectangle().frame(width: g.size.width * 0.44) } } }.frame(height: 32)
                    Text("-2:17").at(o(12, 600, tab: true), .white.opacity(0.8)); Symbol(name: "quote.bubble.fill", size: 16); Symbol(name: "list.bullet", size: 16); Symbol(name: "airplay.audio", size: 16); Symbol(name: "speaker.wave.2.fill", size: 14)
                }.foregroundStyle(.white).padding(.horizontal, 20).frame(height: 76).background(.black.opacity(0.22))
            }
        }
    }
}
