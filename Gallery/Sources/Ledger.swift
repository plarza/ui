import SwiftUI

// Ledger: an instrument. One line per thing, ruled columns, figures in mono, text tabs along the bottom edge.
// Nothing floats and nothing glides: what is selected inverts at once.

private enum L {
    static let main = Color.both(.white, Color(0x0B0C0E)), band = Color.both(Color(0xF4F5F7), Color(0x15171A))
    static let fg = Color.both(Color(0x111316), Color(0xECEEF1)), muted = Color.both(Color(0x565B64), Color(0xA3A9B3)), subtle = Color.both(Color(0x6B717B), Color(0x858C97))
    static let line = Color.both(Color(0xE3E5E9), Color(0x25282D)), ink = fg, onInk = Color.both(.white, Color(0x0B0C0E))
    static let accent = Color.both(Color(0x3B5BFD), Color(0x7C93FF)), good = Color.both(Color(0x17803A), Color(0x3FCF6E))
}
private func g(_ size: CGFloat, _ weight: CGFloat = 400) -> Font { face(.geist, size, weight, tabular: true) }
private func m(_ size: CGFloat, _ weight: CGFloat = 400) -> Font { face(.mono, size, weight) }
private struct Rule: View { var body: some View { L.line.frame(height: 1) } }

private struct TopBar<T: View>: View {
    let title: String; var back = false; @ViewBuilder let trailing: T
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                if back { Symbol(name: "chevron.left", size: 16, weight: .semibold) }
                Text(title).font(g(17, 600)).lineLimit(1)
                Spacer(minLength: 12)
                trailing
            }.foregroundStyle(L.fg).padding(.horizontal, 16).frame(height: 44)
            Rule()
        }.background(L.main)
    }
}
private struct Foot<C: View>: View {
    @ViewBuilder let content: C
    var body: some View { VStack(spacing: 0) { Rule(); HStack(spacing: 0) { content }.frame(height: 48) }.background(L.main) }
}
private struct FootTab: View {
    let title: String; var count: String?; var on = false
    var body: some View {
        HStack(spacing: 5) { Text(title).font(g(15, on ? 600 : 400)); if let count { Text(count).font(m(12)).foregroundStyle(L.subtle) } }
            .foregroundStyle(on ? L.fg : L.muted).padding(.horizontal, 12).frame(maxHeight: .infinity)
            .overlay(alignment: .top) { if on { L.fg.frame(height: 2).padding(.horizontal, 12).offset(y: -1) } }
    }
}

struct LedgerChat: View {
    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: "Chats") { Symbol(name: "magnifyingglass", size: 17).frame(width: 32); Symbol(name: "square.and.pencil", size: 17).frame(width: 32) }
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(days, id: \.self) { d in
                        HStack { Text(d).font(g(13, 500)); Spacer(); Text("\(chats.filter { $0.day == d }.count)").font(m(12)) }.foregroundStyle(L.subtle).padding(.horizontal, 16).frame(height: 28).background(L.band)
                        ForEach(chats.filter { $0.day == d }) { c in row(c); Rule().padding(.leading, 16) }
                    }
                }
            }
            Foot {
                FootTab(title: "All", count: "18", on: true); FootTab(title: "Unread", count: "4"); FootTab(title: "Mentions", count: "1"); FootTab(title: "Groups", count: "10"); Spacer(minLength: 0)
            }
        }.background(L.main)
    }
    private func row(_ c: Chat) -> some View {
        HStack(spacing: 10) {
            Photo(name: c.image).frame(width: 24, height: 24).clipShape(.rect(cornerRadius: c.group ? 6 : 12))
            Text(c.name).font(g(15, c.unread > 0 ? 600 : 500)).foregroundStyle(L.fg).lineLimit(1).frame(width: 106, alignment: .leading)
            Text(c.line).font(g(15)).foregroundStyle(c.unread > 0 ? L.fg : L.muted).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            if c.unread > 0 { Text(c.mention ? "@1" : "\(c.unread)").font(m(12, 600)).foregroundStyle(c.mention ? L.onInk : L.accent).padding(.horizontal, c.mention ? 5 : 0).frame(height: 18).background(c.mention ? L.accent : .clear, in: .rect(cornerRadius: 4)) }
            Text(c.time).font(m(12)).foregroundStyle(L.subtle).frame(width: 38, alignment: .trailing)
        }.padding(.horizontal, 16).frame(height: 40)
    }
}

struct LedgerMail: View {
    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: Mail.subject, back: true) { Text("3/3").font(m(13)).foregroundStyle(L.muted) }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Mail.earlier, id: \.0) { e in
                        HStack(spacing: 10) {
                            Text(e.0).font(g(15, 500)).foregroundStyle(L.fg).frame(width: 52, alignment: .leading)
                            Text(e.2).font(g(15)).foregroundStyle(L.muted).lineLimit(1); Spacer(minLength: 0); Text(e.3).font(m(12)).foregroundStyle(L.subtle).fixedSize()
                        }.padding(.horizontal, 16).frame(height: 40); Rule()
                    }
                    VStack(spacing: 6) { field("From", Mail.from, Mail.address); field("To", Mail.to, nil); field("Date", "Thu 24 Dec", Mail.time) }.padding(.horizontal, 16).padding(.vertical, 12).background(L.band)
                    Rule()
                    VStack(alignment: .leading, spacing: 13) { Text(Mail.greeting); ForEach(Mail.body, id: \.self) { Text($0) }; Text(Mail.first) }
                        .font(g(16)).lineSpacing(4).foregroundStyle(L.fg).padding(16)
                    Rule()
                    ForEach(Mail.files, id: \.0) { f in
                        HStack(spacing: 12) {
                            Text(f.1).font(m(12, 500)).foregroundStyle(L.muted).frame(width: 40, alignment: .leading)
                            Text(f.0).font(g(15, 500)).foregroundStyle(L.fg); Spacer(); Text(f.2).font(m(12)).foregroundStyle(L.subtle); Symbol(name: "arrow.down.to.line", size: 14).foregroundStyle(L.fg)
                        }.padding(.horizontal, 16).frame(height: 44); Rule()
                    }
                }
            }
            Foot {
                Text("Reply").font(g(15, 600)).foregroundStyle(L.onInk).frame(width: 104).frame(maxHeight: .infinity).background(L.ink)
                ForEach(["Archive", "Remind", "Label", "More"], id: \.self) { t in Text(t).font(g(15)).foregroundStyle(L.fg).frame(maxWidth: .infinity) }
            }
        }.background(L.main)
    }
    private func field(_ k: String, _ v: String, _ x: String?) -> some View {
        HStack(spacing: 8) { Text(k).foregroundStyle(L.subtle).frame(width: 40, alignment: .leading); Text(v).foregroundStyle(L.fg).fixedSize(); if let x { Text(x).font(m(12)).foregroundStyle(L.muted).lineLimit(1) }; Spacer(minLength: 0) }.font(g(14))
    }
}

struct LedgerCoach: View {
    @Environment(Run.self) private var run
    private let columns: [CGFloat] = [36, 86, 70, 56]
    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: "Push") { Text(Workout.elapsed).font(m(15, 500)) }
            HStack(spacing: 0) {
                stat("Sets", "\(run.set)/16").padding(.leading, 4); L.line.frame(width: 1); stat("Volume", "\(run.set * 500) kg"); L.line.frame(width: 1)
                VStack(alignment: .leading, spacing: 4) { Text("Est. 1RM").font(g(12)).foregroundStyle(L.subtle); HStack(spacing: 8) { Text("79").font(m(17, 500)).foregroundStyle(L.fg); Line(values: Workout.trend).stroke(L.good, style: .init(lineWidth: 1.5, lineJoin: .round)).frame(height: 16) } }.padding(.horizontal, 12).frame(maxWidth: .infinity, alignment: .leading)
            }.frame(height: 60)
            Rule()
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Workout.lifts.prefix(3)) { l in
                        let first = l.name == "Flat bench"
                        HStack(spacing: 0) {
                            Text(l.name).font(g(14, 600)).foregroundStyle(L.fg); Spacer()
                            if first { Text("Last").frame(width: columns[1], alignment: .trailing); Text("kg").frame(width: columns[2], alignment: .trailing); Text("Reps").frame(width: columns[3], alignment: .trailing); Color.clear.frame(width: 40, height: 1) }
                        }.font(g(12)).foregroundStyle(L.subtle).padding(.horizontal, 16).frame(height: 32).background(L.band)
                        ForEach(0..<l.sets, id: \.self) { i in row(l, i, now: first && i == run.set, done: first && i < run.set, last: first ? Workout.last[i] : "—"); Rule() }
                    }
                }
            }
            VStack(spacing: 0) {
                GeometryReader { r in L.line.overlay(alignment: .leading) { L.accent.frame(width: r.size.width * run.rest / run.length) } }.frame(height: 3)
                HStack(spacing: 0) {
                    HStack(spacing: 8) { Text("Rest").font(g(15)).foregroundStyle(L.muted); Text(run.restText).font(m(17, 500)).foregroundStyle(L.fg) }.frame(maxWidth: .infinity)
                    Text("Skip").font(g(15)).foregroundStyle(L.fg).frame(width: 72)
                    Button { run.done() } label: { Text("Done").font(g(16, 600)).foregroundStyle(L.onInk).frame(width: 128).frame(maxHeight: .infinity).background(L.ink) }.buttonStyle(Quiet())
                }.frame(height: 52)
            }.background(L.main)
        }.background(L.main)
        .onReceive(NotificationCenter.default.publisher(for: .pressDone)) { _ in run.done() }
    }
    private func stat(_ k: String, _ v: String) -> some View { VStack(alignment: .leading, spacing: 4) { Text(k).font(g(12)).foregroundStyle(L.subtle); Text(v).font(m(17, 500)).foregroundStyle(L.fg) }.padding(.horizontal, 12).frame(maxWidth: .infinity, alignment: .leading) }
    private func row(_ l: Lift, _ i: Int, now: Bool, done: Bool, last: String) -> some View {
        HStack(spacing: 0) {
            Text("\(i + 1)").foregroundStyle(now ? L.onInk : L.subtle).frame(width: columns[0], alignment: .leading); Spacer()
            Text(last).foregroundStyle(now ? L.onInk.opacity(0.7) : L.subtle).frame(width: columns[1], alignment: .trailing)
            Text(l.kg).fontWeight(.medium).frame(width: columns[2], alignment: .trailing)
            Text("\(l.reps)").frame(width: columns[3], alignment: .trailing)
            Group { if done { Symbol(name: "checkmark", size: 13, weight: .bold).foregroundStyle(L.good) } else { Color.clear } }.frame(width: 40, height: 20, alignment: .trailing)
        }.font(m(15)).foregroundStyle(now ? L.onInk : done ? L.fg : L.muted).padding(.horizontal, 16).frame(height: now ? 48 : 36).background(now ? L.ink : .clear)
    }
}

struct LedgerStream: View {
    var body: some View {
        VStack(spacing: 0) {
            TopBar(title: "Playing") { Symbol(name: "airplay.audio", size: 17).frame(width: 32); Symbol(name: "chevron.down", size: 16, weight: .semibold).frame(width: 32) }
            HStack(alignment: .top, spacing: 16) {
                Cover().frame(width: 128, height: 128)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Low Tide").font(g(22, 600)).foregroundStyle(L.fg); Text(Music.artist).font(g(15)).foregroundStyle(L.fg); Text(Music.album).font(g(15)).foregroundStyle(L.muted)
                    Spacer()
                    VStack(alignment: .leading, spacing: 3) { Text("FLAC  24-bit  96 kHz"); Text("-9.2 LUFS  Track 3/10") }.font(m(12)).foregroundStyle(L.subtle)
                }.frame(height: 128)
                Spacer(minLength: 0)
            }.padding(16)
            VStack(spacing: 6) {
                Wave(progress: Music.progress, played: L.fg, rest: L.fg.opacity(0.25)).frame(height: 56)
                HStack { Text(Music.atText); Spacer(); Text("-" + Music.leftText) }.font(m(12)).foregroundStyle(L.muted)
            }.padding(.horizontal, 16).padding(.bottom, 14)
            Rule()
            HStack { Text("Next").font(g(13, 500)); Spacer(); Text("7").font(m(12)) }.foregroundStyle(L.subtle).padding(.horizontal, 16).frame(height: 28).background(L.band)
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(Array(Music.queue.enumerated()), id: \.offset) { i, q in
                        HStack(spacing: 12) {
                            Text("\(i + 1)").font(m(12)).foregroundStyle(L.subtle).frame(width: 14, alignment: .leading)
                            Cover(index: q.2).frame(width: 28, height: 28)
                            Text(q.0).font(g(15, 500)).foregroundStyle(L.fg).lineLimit(1); Text(q.1).font(g(15)).foregroundStyle(L.muted).lineLimit(1); Spacer(minLength: 0)
                            Text(["3:48", "5:02", "2:44", "3:30", "4:16", "3:09", "5:21"][i]).font(m(12)).foregroundStyle(L.subtle)
                        }.padding(.horizontal, 16).frame(height: 44); Rule()
                    }
                }
            }
            Foot {
                ForEach(["shuffle", "backward.fill", "pause.fill", "forward.fill", "repeat"], id: \.self) { s in
                    let play = s == "pause.fill"
                    Symbol(name: s, size: play ? 22 : 19).foregroundStyle(play ? L.onInk : s == "shuffle" || s == "repeat" ? L.muted : L.fg).frame(maxWidth: .infinity, maxHeight: .infinity).background(play ? L.ink : .clear)
                }
            }
        }.background(L.main)
    }
}

struct LedgerMac: View {
    private let w: [CGFloat] = [36, 210, 150, 110, 56]
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Music.places, id: \.self) { p in side(p, on: p == "Albums", count: ["Playlists": "4", "Albums": "212", "Artists": "96", "Downloaded": "1,840"][p]) }
                    Text("Playlists").font(g(12, 500)).foregroundStyle(L.subtle).padding(.horizontal, 16).frame(height: 28).padding(.top, 10)
                    ForEach(Array(zip(Music.playlists, ["64", "31", "48", "22"])), id: \.0) { side($0, on: false, count: $1) }
                    Spacer()
                }.padding(.top, 44).frame(width: 188).background(L.band)
                L.line.frame(width: 1)
                VStack(spacing: 0) {
                    HStack(spacing: 10) { Text(Music.album).font(g(15, 600)).foregroundStyle(L.fg); Text(Music.artist).font(g(15)).foregroundStyle(L.muted); Spacer(); Text("Shuffle").font(g(13, 500)).foregroundStyle(L.fg); Text("Play").font(g(13, 600)).foregroundStyle(L.onInk).padding(.horizontal, 14).frame(height: 26).background(L.ink, in: .rect(cornerRadius: 5)) }.padding(.horizontal, 16).frame(height: 44)
                    Rule()
                    cells(["#", "Title", "Artist", "Format", "Time"], font: g(12), color: L.subtle).frame(height: 28).background(L.band); Rule()
                    ForEach(Music.tracks) { t in
                        let now = t.id == Music.playing
                        cells(["\(t.id)", t.title, Music.artist, "24/96", t.time], font: g(14, now ? 600 : 400), color: now ? L.onInk : L.fg).frame(height: 32).background(now ? L.ink : .clear); Rule()
                    }
                    HStack(spacing: 10) { Text("Slack Water").font(g(13, 600)).foregroundStyle(L.fg); Text("2023").font(m(12)).foregroundStyle(L.subtle); Spacer(); Text("8 of 8").font(m(12)).foregroundStyle(L.subtle) }.padding(.horizontal, 16).frame(height: 32).background(L.band); Rule()
                    ForEach(Array([("Ebb", "2:51"), ("Pontoon", "3:44"), ("Rope and Tar", "4:08"), ("Pilot Boat", "3:19"), ("Neap", "5:30"), ("Gulls at Five", "2:38"), ("Breakwater", "4:47"), ("Slack Water", "6:22")].enumerated()), id: \.offset) { i, t in
                        cells(["\(i + 1)", t.0, Music.artist, "16/44", t.1], font: g(14), color: L.fg).frame(height: 32); Rule()
                    }
                    Spacer(minLength: 0)
                }.clipped()
                L.line.frame(width: 1)
                VStack(alignment: .leading, spacing: 0) {
                    Cover().frame(width: 252, height: 252)
                    VStack(spacing: 0) { ForEach([("Released", "2026"), ("Label", "Lantern Row"), ("Length", "41:14"), ("Format", "FLAC 24/96"), ("Size", "842 MB"), ("Loudness", "-9.2 LUFS"), ("Plays", "37")], id: \.0) { k, v in HStack { Text(k).font(g(13)).foregroundStyle(L.subtle); Spacer(); Text(v).font(m(12)).foregroundStyle(L.fg) }.padding(.horizontal, 14).frame(height: 30); Rule() } }
                    Spacer()
                }.frame(width: 252)
            }
            Rule()
            HStack(spacing: 18) {
                Symbol(name: "backward.fill", size: 14); Symbol(name: "pause.fill", size: 18); Symbol(name: "forward.fill", size: 14)
                HStack(spacing: 8) { Text("Low Tide").font(g(14, 600)); Text(Music.artist).font(g(14)).foregroundStyle(L.muted) }.fixedSize().padding(.leading, 6)
                Text(Music.atText).font(m(12)).foregroundStyle(L.muted)
                Wave(progress: Music.progress, played: L.fg, rest: L.fg.opacity(0.25)).frame(height: 30)
                Text("-" + Music.leftText).font(m(12)).foregroundStyle(L.muted)
                Symbol(name: "shuffle", size: 13).foregroundStyle(L.muted); Symbol(name: "repeat", size: 13).foregroundStyle(L.muted); Symbol(name: "airplay.audio", size: 14)
            }.foregroundStyle(L.fg).padding(.horizontal, 20).frame(height: 52)
        }.background(L.main)
    }
    private func side(_ t: String, on: Bool, count: String?) -> some View {
        HStack { Text(t).font(g(14, on ? 600 : 400)).foregroundStyle(L.fg); Spacer(); if let count { Text(count).font(m(11)).foregroundStyle(L.subtle) } }.padding(.horizontal, 16).frame(height: 28).background(on ? L.line : .clear)
    }
    private func cells(_ t: [String], font: Font, color: Color) -> some View {
        HStack(spacing: 0) {
            Text(t[0]).frame(width: 40, alignment: .leading); Text(t[1]).frame(maxWidth: .infinity, alignment: .leading); Text(t[2]).frame(width: 150, alignment: .leading); Text(t[3]).frame(width: 80, alignment: .leading); Text(t[4]).frame(width: 56, alignment: .trailing)
        }.font(font).foregroundStyle(color).lineLimit(1).padding(.horizontal, 16)
    }
}
