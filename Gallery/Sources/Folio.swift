import SwiftUI

// Folio: a publication. What is new is set large and in full, the rest is an index. Pages turn sideways, the next one's
// title waits at the right edge, and there are no bars: actions are words at the foot of the page.

private enum F {
    static let main = Color.both(.white, .black), wash = Color.both(Color(0xF3F3F1), Color(0x171716))
    static let fg = Color.both(Color(0x0D0D0D), Color(0xF4F3F0)), muted = Color.both(Color(0x585856), Color(0xABAAA6)), subtle = Color.both(Color(0x6F6F6C), Color(0x8C8B87))
    static let line = Color.both(Color(0x0D0D0D), Color(0xF4F3F0)), hair = Color.both(Color(0xD9D9D6), Color(0x31312F)), ghost = Color.both(Color(0xB4B4B0), Color(0x5C5B58)), accent = Color.both(Color(0xC8321B), Color(0xFF6A4D))
    static let turn = Animation.timingCurve(0.3, 0, 0.1, 1, duration: 0.5)
}
private func n(_ size: CGFloat, _ weight: CGFloat = 400) -> Font { face(.news, size, weight, optical: min(72, max(6, size))) }
private func s(_ size: CGFloat, _ weight: CGFloat = 400) -> Font { face(.geist, size, weight, tabular: true) }

private struct Pages: View {
    let titles: [String]
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 22) {
            ForEach(Array(titles.enumerated()), id: \.offset) { i, t in Text(t).foregroundStyle(i == 0 ? F.fg : F.ghost) }
        }.font(n(46, 500)).tracking(-1.2).fixedSize().frame(width: 0, alignment: .leading).frame(maxWidth: .infinity, alignment: .leading)
    }
}
private struct Words: View {
    let left: String, right: String
    var body: some View {
        HStack { Text(left); Spacer(); Text(right) }.font(n(22, 500)).foregroundStyle(F.fg).padding(.horizontal, 24).frame(height: 52).background(F.main)
    }
}

struct FolioChat: View {
    var body: some View {
        let lead = chats.filter { $0.unread > 0 }
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Pages(titles: ["Chats", "Groups", "People"]).padding(.top, 4).padding(.bottom, 18)
                ForEach(lead) { c in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Photo(name: c.image).frame(width: 22, height: 22).clipShape(.circle)
                            Text(c.from.map { "\($0) in \(c.name)" } ?? c.name).font(s(14, 500)).foregroundStyle(F.fg)
                            Spacer()
                            if c.unread > 1 { Text("\(c.unread) new").font(s(14)).foregroundStyle(F.accent) } else if c.mention { Text("You").font(s(14)).foregroundStyle(F.accent) }
                            Text(c.time).font(s(14)).foregroundStyle(F.subtle)
                        }
                        Text(c.text.replacingOccurrences(of: "@Jules page", with: "Page")).font(n(c.name == "mira" ? 30 : 22, 400)).tracking(-0.3).lineSpacing(0).foregroundStyle(F.fg).fixedSize(horizontal: false, vertical: true)
                    }.padding(.bottom, 20)
                }
                F.line.frame(height: 1)
                ForEach(chats.filter { $0.unread == 0 }) { c in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(c.name).font(n(19, 500)).foregroundStyle(F.fg).frame(width: 96, alignment: .leading).lineLimit(1)
                        Text(c.line).font(s(14)).foregroundStyle(F.muted).lineLimit(1); Spacer(minLength: 0)
                        Text(c.when).font(s(13)).foregroundStyle(F.subtle)
                    }.frame(height: 44).overlay(alignment: .bottom) { F.hair.frame(height: 0.5) }
                }
            }.padding(.horizontal, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { Words(left: "Search", right: "Write") }
        .background(F.main)
    }
}

struct FolioMail: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text("Inbox"); Spacer(); Text("\(Mail.date), \(Mail.time)") }.font(s(14)).foregroundStyle(F.muted).frame(height: 32)
                Text(Mail.subject).font(n(42, 500)).tracking(-1).lineSpacing(-4).foregroundStyle(F.fg).padding(.top, 8).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) { Photo(name: "nadia").frame(width: 22, height: 22).clipShape(.circle); Text(Mail.from).font(s(14, 500)).foregroundStyle(F.fg); Text("to \(Mail.to)").font(s(14)).foregroundStyle(F.muted) }.padding(.top, 14).padding(.bottom, 20)
                F.line.frame(height: 1)
                VStack(alignment: .leading, spacing: 14) { Text(Mail.greeting); ForEach(Mail.body, id: \.self) { Text($0) }; Text(Mail.first) }
                    .font(n(20)).lineSpacing(5).foregroundStyle(F.fg).padding(.top, 20)
                HStack(alignment: .top, spacing: 16) {
                    ForEach(Mail.files, id: \.0) { f in
                        VStack(alignment: .leading, spacing: 6) {
                            PagePreview(kind: f.1).frame(width: 92, height: 120).clipped().overlay { Rectangle().stroke(F.hair, lineWidth: 0.5) }
                            Text(f.0).font(s(13, 500)).foregroundStyle(F.fg); Text(f.2).font(s(13)).foregroundStyle(F.muted)
                        }
                    }
                }.padding(.top, 24)
            }.padding(.horizontal, 24).padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { Words(left: "Reply", right: "Archive") }
        .background(F.main)
    }
}

struct FolioCoach: View {
    @Environment(Run.self) private var run
    private func done() { withAnimation(F.turn) { run.done() } }
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Pages(titles: ["Flat bench", "EZ curl"]).padding(.top, 4)
            HStack { Text("Set \(run.set + 1) of 5").contentTransition(.identity); Spacer(); Text(Workout.elapsed) }.font(s(16)).foregroundStyle(F.muted).padding(.top, 8)
            Spacer()
            ZStack(alignment: .leading) {
                VStack(alignment: .leading, spacing: -34) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) { Text("62.5").font(n(158, 400)).tracking(-5); Text("kg").font(n(34)).foregroundStyle(F.muted) }
                    HStack(alignment: .firstTextBaseline, spacing: 10) { Text("8").font(n(158, 400)); Text("reps").font(n(34)).foregroundStyle(F.muted) }
                }.fixedSize().foregroundStyle(F.fg).id(run.set)
                    .transition(.asymmetric(insertion: .offset(x: 420), removal: .offset(x: -420)))
            }.frame(maxWidth: .infinity, alignment: .leading)
            Spacer()
            VStack(spacing: 0) {
                ForEach(0..<5, id: \.self) { i in
                    HStack { Text("\(i + 1)").frame(width: 24, alignment: .leading); Text("62.5 × 8"); Spacer(); Text(i < run.set ? "Done" : i == run.set ? "Now" : Workout.last[i] + " last") }
                        .font(s(15, i == run.set ? 600 : 400)).foregroundStyle(i == run.set ? F.fg : i < run.set ? F.muted : F.subtle).frame(height: 32).overlay(alignment: .top) { (i == 0 ? F.line : F.hair).frame(height: i == 0 ? 1 : 0.5) }
                }
            }
            HStack(alignment: .firstTextBaseline) {
                Text("Rest \(run.restText)").font(n(22, 500)).foregroundStyle(F.accent)
                Spacer()
                Button(action: done) { Text("Done").font(n(22, 500)).foregroundStyle(F.main).frame(width: 168, height: 56).background(F.fg) }.buttonStyle(Quiet())
            }.padding(.top, 20).padding(.bottom, 4)
        }.padding(.horizontal, 24).background(F.main)
        .onReceive(NotificationCenter.default.publisher(for: .pressDone)) { _ in done() }
    }
}

struct FolioStream: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Pages(titles: ["Low Tide", "Salt Road"]).padding(.top, 4)
            HStack(alignment: .top, spacing: 16) {
                Cover().frame(width: 132, height: 132)
                VStack(alignment: .leading, spacing: 3) { Text(Music.artist).font(n(20, 500)).foregroundStyle(F.fg); Text(Music.album).font(n(20)).foregroundStyle(F.muted); Spacer(); Text("3 of 10").font(s(14)).foregroundStyle(F.muted); Text(Music.quality).font(s(14)).foregroundStyle(F.muted) }.frame(height: 132)
            }.padding(.top, 18)
            Spacer(minLength: 16)
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(Music.lyrics.enumerated()), id: \.offset) { i, l in Text(l).font(n(30, i == 2 ? 500 : 400)).tracking(-0.4).foregroundStyle(i == 2 ? F.fg : i < 2 ? F.ghost : F.subtle).fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 16)
            GeometryReader { r in F.hair.frame(height: 1).frame(maxHeight: .infinity).overlay(alignment: .leading) { F.fg.frame(width: r.size.width * Music.progress, height: 3) } }.frame(height: 12)
            HStack { Text(Music.atText); Spacer(); Text("-" + Music.leftText) }.font(s(14)).foregroundStyle(F.muted).padding(.top, 4)
            HStack { Text("Queue"); Spacer(); Symbol(name: "backward.fill", size: 22).frame(width: 44); Symbol(name: "pause.fill", size: 30).frame(width: 60); Symbol(name: "forward.fill", size: 22).frame(width: 44); Spacer(); Text("Close") }.font(n(22, 500)).foregroundStyle(F.fg).frame(height: 64)
        }.padding(.horizontal, 24).background(F.main)
    }
}

struct FolioMac: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 28) {
                ForEach(["Home", "Albums", "Artists", "Playlists", "History"], id: \.self) { p in Text(p).foregroundStyle(p == "Albums" ? F.fg : F.subtle) }
                Spacer(); Text("Search").foregroundStyle(F.subtle)
            }.font(n(18, 500)).padding(.leading, 104).padding(.trailing, 40).frame(height: 56)
            HStack(alignment: .top, spacing: 56) {
                VStack(alignment: .leading, spacing: 0) {
                    Cover().frame(width: 400, height: 400)
                    HStack { Text(Music.year); Spacer(); Text("41 min"); Spacer(); Text(Music.quality) }.font(s(13)).foregroundStyle(F.muted).padding(.top, 12)
                }.frame(width: 400)
                VStack(alignment: .leading, spacing: 0) {
                    Text(Music.album).font(n(76, 500)).tracking(-2.6).foregroundStyle(F.fg).padding(.top, -16)
                    HStack(alignment: .firstTextBaseline) { Text(Music.artist).foregroundStyle(F.muted); Spacer(); Text("Shuffle").foregroundStyle(F.fg); Text("Play").foregroundStyle(F.fg).padding(.leading, 20) }.font(n(22, 500)).padding(.bottom, 16)
                    F.line.frame(height: 1)
                    ForEach(Music.tracks) { t in
                        let now = t.id == Music.playing
                        HStack(alignment: .firstTextBaseline) { Text("\(t.id)").font(s(13)).foregroundStyle(now ? F.accent : F.subtle).frame(width: 32, alignment: .leading); Text(t.title).font(n(20, now ? 600 : 400)).foregroundStyle(now ? F.accent : F.fg); Spacer(); Text(t.time).font(s(13)).foregroundStyle(F.subtle) }
                            .frame(height: 41).overlay(alignment: .bottom) { F.hair.frame(height: 0.5) }
                    }
                }
            }.padding(.horizontal, 40).padding(.top, 20)
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                GeometryReader { r in F.hair.overlay(alignment: .leading) { F.fg.frame(width: r.size.width * Music.progress) } }.frame(height: 2)
                HStack(spacing: 24) { Text("Low Tide").font(n(20, 500)); Text(Music.lyrics[3]).font(n(18)).foregroundStyle(F.muted); Spacer(); Text("\(Music.atText)").font(s(13)).foregroundStyle(F.muted); Symbol(name: "backward.fill", size: 15); Symbol(name: "pause.fill", size: 20); Symbol(name: "forward.fill", size: 15); Text("Queue").font(n(18, 500)) }.foregroundStyle(F.fg).padding(.horizontal, 40).frame(height: 60)
            }
        }.background(F.main)
    }
}
