import SwiftUI

// Stage: every screen is two things. A stage in the app's or the content's own colour holds what is live, and a solid
// panel you pull up over it holds the rest. The main control sits on the seam between them.

private enum S {
    static let panel = Color.both(.white, Color(0x17171A)), raised = Color.both(Color(0xF0F0F3), Color(0x26262B))
    static let fg = Color.both(Color(0x141416), Color(0xF5F5F8)), muted = Color.both(Color(0x5C5C63), Color(0xB0B0B8)), subtle = Color.both(Color(0x707078), Color(0x90909A))
    static let chat = Color(0x3D46C9), mail = Color(0x0B3B8F), lime = Color(0xA9F23C), night = Color(0x10263F), cream = Color(0xF3E3C3), black = Color(0x111113)
    static let press = Color.both(Color(0x111113), .white), onPress = Color.both(Color(0xA9F23C), Color(0x111113))
    static let bar = Color.both(Color(0x10263F), Color(0xF3E3C3)), onBar = Color.both(.white, Color(0x10263F))
    static let lift = Animation.spring(duration: 0.55, bounce: 0.28)
}
private func x(_ size: CGFloat, _ weight: CGFloat = 700, width: CGFloat = 125) -> Font { face(.mona, size, weight, width: width, tabular: true) }
private func b(_ size: CGFloat, _ weight: CGFloat = 450) -> Font { face(.mona, size, weight, width: 100, tabular: true) }

private struct Panel<C: View>: View {
    var grabber = true
    @ViewBuilder let content: C
    var body: some View {
        VStack(spacing: 0) { Capsule().fill(S.fg.opacity(0.18)).frame(width: 36, height: 5).padding(.top, 8).padding(.bottom, 4).opacity(grabber ? 1 : 0); content }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(S.panel, in: .rect(topLeadingRadius: 36, topTrailingRadius: 36, style: .continuous)).ignoresSafeArea(edges: .bottom)
    }
}
private struct Seam: View {
    let symbol: String; var label: String?; let fill: Color, ink: Color
    var body: some View {
        HStack(spacing: 10) { Symbol(name: symbol, size: 22, weight: .bold); if let label { Text(label).font(x(18, 700, width: 112)) } }
            .foregroundStyle(ink).padding(.horizontal, label == nil ? 0 : 26).frame(minWidth: 68).frame(height: 68).background(fill, in: .capsule)
    }
}

struct StageChat: View {
    private let tiles = ["mira", "proofs", "general", "reading-group"]
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                HStack { Text("Chats").font(x(32)).foregroundStyle(.white); Spacer(); Symbol(name: "magnifyingglass", size: 20, weight: .bold).foregroundStyle(.white).frame(width: 44, height: 44) }
                LazyVGrid(columns: [GridItem(spacing: 10), GridItem(spacing: 10)], spacing: 10) {
                    ForEach(tiles, id: \.self) { t in
                        let c = chats.first { $0.name == t }!
                        VStack(alignment: .leading, spacing: 0) {
                            HStack { Photo(name: c.image).frame(width: 44, height: 44).clipShape(.circle); Spacer(); Text(c.mention ? "@" : "\(c.unread)").font(x(15)).foregroundStyle(S.chat).frame(minWidth: 28, minHeight: 28).background(.white, in: .capsule) }
                            Spacer(minLength: 8)
                            Text(c.name).font(b(16, 700)).foregroundStyle(.white).lineLimit(1)
                            Text(c.text).font(b(14)).foregroundStyle(.white.opacity(0.86)).lineLimit(2, reservesSpace: true).padding(.top, 2)
                        }.padding(14).frame(height: 146).background(.white.opacity(0.14), in: .rect(cornerRadius: 26, style: .continuous))
                    }
                }
            }.padding(.horizontal, 16).padding(.bottom, 46)
            Panel {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(chats.filter { !tiles.contains($0.name) }) { c in
                            HStack(spacing: 14) {
                                Photo(name: c.image).frame(width: 48, height: 48).clipShape(.circle)
                                VStack(alignment: .leading, spacing: 2) { Text(c.name).font(b(17, 700)).foregroundStyle(S.fg); Text(c.line).font(b(15)).foregroundStyle(S.muted).lineLimit(1) }
                                Spacer(minLength: 8); Text(c.when).font(b(13)).foregroundStyle(S.subtle)
                            }.padding(.horizontal, 20).frame(height: 68)
                        }
                    }.padding(.top, 20)
                }
            }.overlay(alignment: .topTrailing) { Seam(symbol: "square.and.pencil", fill: .white, ink: S.chat).shadow(color: .black.opacity(0.16), radius: 10, y: 3).offset(x: -20, y: -34) }
        }.background(S.chat)
    }
}

struct StageMail: View {
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 18) {
                HStack { Symbol(name: "chevron.left", size: 20, weight: .bold).frame(width: 44, height: 44, alignment: .leading); Spacer(); Symbol(name: "archivebox.fill", size: 19).frame(width: 44, height: 44); Symbol(name: "ellipsis", size: 19, weight: .bold).frame(width: 44, height: 44, alignment: .trailing) }
                Text(Mail.subject).font(x(30)).lineSpacing(-5).fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) { Photo(name: "nadia").frame(width: 44, height: 44).clipShape(.circle); VStack(alignment: .leading, spacing: 2) { Text(Mail.from).font(b(16, 700)); Text("to \(Mail.to)").font(b(14)).opacity(0.86) }; Spacer(); Text(Mail.time).font(b(14)).opacity(0.86) }
            }.foregroundStyle(.white).padding(.horizontal, 20).padding(.bottom, 50)
            Panel {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        VStack(alignment: .leading, spacing: 15) { Text(Mail.greeting); ForEach(Mail.body, id: \.self) { Text($0) }; Text(Mail.first) }.font(b(17)).lineSpacing(5).foregroundStyle(S.fg)
                        HStack(spacing: 10) {
                            ForEach(Mail.files, id: \.0) { f in
                                VStack(alignment: .leading, spacing: 0) { PagePreview(kind: f.1).frame(width: 84, height: 92, alignment: .top).clipShape(.rect(cornerRadius: 6)).padding(.top, 14).frame(maxWidth: .infinity); VStack(alignment: .leading, spacing: 1) { Text(f.0).font(b(14, 700)).foregroundStyle(S.fg); Text("\(f.1) \(f.2)").font(b(13)).foregroundStyle(S.muted) }.padding(12) }.background(S.raised).clipShape(.rect(cornerRadius: 22, style: .continuous))
                            }
                        }.padding(.top, 20)
                    }.padding(.horizontal, 20).padding(.top, 32).padding(.bottom, 40)
                }
            }.overlay(alignment: .topTrailing) { Seam(symbol: "arrowshape.turn.up.left.fill", label: "Reply", fill: .white, ink: S.mail).shadow(color: .black.opacity(0.16), radius: 10, y: 3).offset(x: -20, y: -34) }
        }.background(S.mail)
    }
}

struct StageCoach: View {
    @Environment(Run.self) private var run
    private func done() { withAnimation(S.lift) { run.done() } }
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text("Flat bench").font(x(26)); Spacer(); Text(Workout.elapsed).font(b(17, 600)) }.frame(height: 44)
                Spacer()
                VStack(alignment: .leading, spacing: -14) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { Text("62.5").font(x(112, 800)).tracking(-6); Text("kg").font(x(24)) }
                    HStack(alignment: .firstTextBaseline, spacing: 8) { Text("× 8").font(x(112, 800)).tracking(-6); Text("reps").font(x(24)) }
                }.fixedSize()
                Spacer(); Spacer()
            }.foregroundStyle(S.black).padding(.horizontal, 20).frame(height: 450)
            Panel(grabber: false) {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        ForEach(0..<5, id: \.self) { i in
                            let now = i == run.set, was = i < run.set
                            VStack(spacing: 4) { if was { Symbol(name: "checkmark", size: 18, weight: .heavy) } else { Text("\(i + 1)").font(x(20)) } }
                                .foregroundStyle(now ? S.panel : was ? S.black : S.subtle).frame(maxWidth: .infinity).frame(height: 60)
                                .background(now ? S.fg : was ? S.lime : S.raised, in: .rect(cornerRadius: 20, style: .continuous)).scaleEffect(now ? 1.06 : 1)
                        }
                    }.padding(.top, 46)
                    VStack(spacing: 0) {
                        ForEach(Workout.lifts.dropFirst()) { l in
                            HStack { Text(l.name).font(b(17, 700)).foregroundStyle(S.fg); Spacer(); Text("\(l.sets) × \(l.reps)").font(b(16)).foregroundStyle(S.muted); Text("\(l.kg) kg").font(b(16)).foregroundStyle(S.muted).frame(width: 80, alignment: .trailing) }.frame(height: 50)
                        }
                    }.padding(.top, 16)
                }.padding(.horizontal, 20)
            }.overlay(alignment: .top) {
                HStack(spacing: 10) {
                    Text(run.restText).font(x(20)).foregroundStyle(S.onPress).contentTransition(.numericText()).padding(.horizontal, 24).frame(height: 68).background(S.press, in: .capsule)
                    Button(action: done) { HStack(spacing: 10) { Symbol(name: "checkmark", size: 22, weight: .bold); Text("Done").font(x(20)) }.foregroundStyle(S.onPress).frame(maxWidth: .infinity).frame(height: 68).background(S.press, in: .capsule) }.buttonStyle(Quiet())
                }.padding(.horizontal, 20).offset(y: -34)
            }
        }
        // The stage drains as the rest runs out.
        .background(alignment: .bottom) { GeometryReader { r in ZStack(alignment: .bottom) { Color(0xBDF56A); S.lime.frame(height: 300 + (r.size.height - 300) * run.rest / run.length) } }.ignoresSafeArea() }
        .onReceive(NotificationCenter.default.publisher(for: .pressDone)) { _ in done() }
    }
}

struct StageStream: View {
    var body: some View {
        VStack(spacing: -44) {
            Color.clear.aspectRatio(1, contentMode: .fit).overlay { Cover() }.layoutPriority(1)
            Panel(grabber: false) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Low Tide").font(x(30)).foregroundStyle(S.fg).padding(.top, 42)
                    Text(Music.artist).font(b(17)).foregroundStyle(S.muted).padding(.top, 2)
                    GeometryReader { r in ZStack(alignment: .leading) { S.raised; S.bar.frame(width: r.size.width * Music.progress); HStack { Text(Music.atText).foregroundStyle(S.onBar); Spacer(); Text("-" + Music.leftText).foregroundStyle(S.muted) }.font(b(14, 600)).padding(.horizontal, 16) } }.frame(height: 44).clipShape(.capsule).padding(.top, 20)
                    VStack(spacing: 0) {
                        ForEach(Array(Music.queue.prefix(3).enumerated()), id: \.offset) { _, q in
                            HStack(spacing: 14) { Cover(index: q.2).frame(width: 44, height: 44).clipShape(.rect(cornerRadius: 12, style: .continuous)); VStack(alignment: .leading, spacing: 1) { Text(q.0).font(b(16, 700)).foregroundStyle(S.fg); Text(q.1).font(b(14)).foregroundStyle(S.muted) }; Spacer(); Symbol(name: "line.3.horizontal", size: 15).foregroundStyle(S.subtle) }.frame(height: 60)
                        }
                    }.padding(.top, 16)
                }.padding(.horizontal, 20)
            }.overlay(alignment: .top) {
                HStack(spacing: 10) {
                    Seam(symbol: "backward.fill", fill: S.cream, ink: S.night); Seam(symbol: "pause.fill", fill: Color(0xE4572E), ink: .white).scaleEffect(1.18).padding(.horizontal, 8); Seam(symbol: "forward.fill", fill: S.cream, ink: S.night)
                }.offset(y: -34)
            }
        }.background(S.night)
    }
}

struct StageMac: View {
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Spacer()
                Text("Low Tide").font(x(34)).foregroundStyle(.white); Text(Music.artist).font(b(17)).foregroundStyle(.white.opacity(0.86)).padding(.top, 2)
                HStack(spacing: 12) { Text(Music.atText); Capsule().fill(.white.opacity(0.22)).frame(height: 8).overlay(alignment: .leading) { Capsule().fill(S.cream).frame(width: 290 * Music.progress) }; Text("-" + Music.leftText) }.font(b(13, 600)).foregroundStyle(.white).padding(.top, 18)
            }.padding(.leading, 28).padding(.trailing, 44).padding(.bottom, 28).frame(width: 460)
            .background(alignment: .top) { VStack(spacing: 0) { Cover().frame(width: 500, height: 500).padding(.top, 20); Color(0x0A1A2E) }.frame(width: 500) }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) { ForEach(["Home", "Albums", "Artists", "Playlists"], id: \.self) { p in Text(p).font(b(14, 700)).foregroundStyle(p == "Albums" ? S.panel : S.muted).padding(.horizontal, 14).frame(height: 34).background(p == "Albums" ? S.fg : .clear, in: .capsule) }; Spacer(); Symbol(name: "magnifyingglass", size: 16, weight: .bold).foregroundStyle(S.fg) }.padding(.top, 18)
                Text(Music.album).font(x(38)).foregroundStyle(S.fg).padding(.top, 26); Text("\(Music.year), 10 songs, 41 min").font(b(15)).foregroundStyle(S.muted).padding(.top, 3).padding(.bottom, 16)
                ForEach(Music.tracks) { t in
                    let now = t.id == Music.playing
                    HStack(spacing: 14) { Text("\(t.id)").font(x(14)).foregroundStyle(now ? .white : S.subtle).frame(width: 26, alignment: .leading); Text(t.title).font(b(16, 700)).foregroundStyle(now ? .white : S.fg); Spacer(); Text(t.time).font(b(14)).foregroundStyle(now ? .white : S.muted) }
                        .padding(.horizontal, 16).frame(height: 47).background(now ? Color(0xC9431C) : .clear, in: .rect(cornerRadius: 16, style: .continuous)).padding(.horizontal, -16)
                }
                Spacer(minLength: 0)
            }.padding(.leading, 64).padding(.trailing, 40).frame(maxWidth: .infinity, maxHeight: .infinity).background(S.panel, in: .rect(cornerRadius: 28, style: .continuous)).padding(.vertical, 10).padding(.trailing, 10)
            .overlay(alignment: .leading) { VStack(spacing: 10) { Seam(symbol: "backward.fill", fill: S.cream, ink: S.night); Seam(symbol: "pause.fill", fill: Color(0xE4572E), ink: .white); Seam(symbol: "forward.fill", fill: S.cream, ink: S.night) }.scaleEffect(0.85).offset(x: -34) }
        }.background(S.night)
    }
}
