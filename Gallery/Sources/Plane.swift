import SwiftUI

// Plane: one white surface. Space and type make the structure, everything you press sits in a dock under the thumb,
// and the row you are on grows in place.

private enum P {
    static let main = Color.both(.white, Color(0x0F0F11)), raised = Color.both(Color(0xF1F1F4), Color(0x232326))
    static let fg = Color.both(Color(0x1D1D1F), Color(0xF2F2F7)), muted = Color.both(Color(0x5A5A5F), Color(0xAEAEB2)), subtle = Color.both(Color(0x6E6E73), Color(0x8E8E93))
    static let ink = fg, onInk = Color.both(.white, Color(0x0F0F11))
    static let accent = Color.both(Color(0x5865F2), Color(0x7983F5))
    static let track = Color.both(Color(0x000000, 0.12), Color(0xFFFFFF, 0.18))
    static let grow = Animation.spring(duration: 0.45, bounce: 0.18)
}
private func o(_ size: CGFloat, _ weight: CGFloat = 400, tab: Bool = false) -> Font { face(.onest, size, weight, tabular: tab) }

private struct Head: View {
    let title: String
    var body: some View { Text(title).font(o(34, 600)).tracking(-0.8).foregroundStyle(P.fg).frame(maxWidth: .infinity, alignment: .leading) }
}
private struct Round: View {
    let symbol: String, label: String; var ink = false
    var body: some View {
        Button {} label: { Symbol(name: symbol, size: 19).foregroundStyle(ink ? P.onInk : P.fg).frame(width: 52, height: 52).background { if ink { Circle().fill(P.ink) } } }
            .buttonStyle(Quiet()).glassEffect(ink ? .identity : .regular.interactive(), in: .circle).accessibilityLabel(label)
    }
}
private struct Dock<C: View>: View {
    @ViewBuilder let content: C
    var body: some View { HStack(spacing: 8) { content }.padding(.horizontal, 16).padding(.bottom, 2).padding(.top, 8) }
}

struct PlaneChat: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                HStack { Head(title: "Chats"); Photo(name: "jules").frame(width: 40, height: 40).clipShape(.circle) }.padding(.horizontal, 20).padding(.top, 8)
                HStack(alignment: .top) {
                    ForEach(["tobi", "Oskar", "Nadia", "Val"], id: \.self) { n in
                        let c = chats.first { $0.name == n }!
                        VStack(spacing: 8) {
                            Photo(name: c.image).frame(width: 72, height: 72).clipShape(.circle)
                                .overlay(alignment: .bottomTrailing) { if c.online { Circle().fill(Color(0x1F9E47)).frame(width: 14, height: 14).padding(3).background(P.main, in: .circle) } }
                            Text(n).font(o(13, 500)).foregroundStyle(P.fg)
                        }.frame(maxWidth: .infinity)
                    }
                }.padding(.horizontal, 12).padding(.top, 20).padding(.bottom, 12)
                ForEach(chats.filter { !["tobi", "Oskar", "Nadia", "Val"].contains($0.name) }) { c in PlaneRow(chat: c) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Dock {
                HStack(spacing: 10) { Symbol(name: "magnifyingglass", size: 17); Text("Search").font(o(17)); Spacer() }
                    .foregroundStyle(P.muted).padding(.horizontal, 18).frame(height: 52).background(P.raised, in: .capsule)
                Round(symbol: "square.and.pencil", label: "New chat", ink: true)
            }.background { P.main.mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.35)], startPoint: .top, endPoint: .bottom)).padding(.top, -28).ignoresSafeArea() }
        }
        .background(P.main)
    }
}
private struct PlaneRow: View {
    let chat: Chat
    var body: some View {
        HStack(spacing: 14) {
            Photo(name: chat.image).frame(width: 52, height: 52).clipShape(.circle)
            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline) {
                    Text(chat.name).font(o(17, 600)).foregroundStyle(P.fg)
                    if chat.muted { Symbol(name: "bell.slash.fill", size: 12).foregroundStyle(P.subtle) }
                    Spacer()
                    Text(chat.when).font(o(13, 400, tab: true)).foregroundStyle(P.subtle)
                }
                HStack(spacing: 8) {
                    Text(chat.line).font(o(15, chat.unread > 0 ? 500 : 400)).foregroundStyle(chat.unread > 0 ? P.fg : P.muted).lineLimit(1)
                    Spacer(minLength: 0)
                    if chat.unread > 0 {
                        Text(chat.mention ? "@" : "\(chat.unread)").font(o(12, 600, tab: true)).foregroundStyle(chat.mention ? .white : P.fg)
                            .frame(minWidth: 20, minHeight: 20).background(chat.mention ? Color(0x5865F2) : P.raised, in: .capsule)
                    }
                }
            }
        }.padding(.horizontal, 20).frame(height: 72)
    }
}

struct PlaneMail: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(Mail.subject).font(o(28, 600)).tracking(-0.6).foregroundStyle(P.fg).padding(.top, 12).padding(.bottom, 20)
                ForEach(Mail.earlier, id: \.0) { m in
                    HStack(spacing: 14) {
                        Photo(name: m.1).frame(width: 28, height: 28).clipShape(.circle).frame(width: 44)
                        Text(m.0).font(o(15, 500)).foregroundStyle(P.fg)
                        Text(m.2).font(o(15)).foregroundStyle(P.muted).lineLimit(1)
                        Spacer(minLength: 0)
                        Text(m.3).font(o(13, tab: true)).foregroundStyle(P.subtle).fixedSize()
                    }.frame(height: 44)
                }
                HStack(spacing: 14) {
                    Photo(name: "nadia").frame(width: 44, height: 44).clipShape(.circle)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Mail.from).font(o(17, 600)).foregroundStyle(P.fg)
                        Text("to \(Mail.to)").font(o(14)).foregroundStyle(P.muted)
                    }
                    Spacer()
                    Text(Mail.time).font(o(13, tab: true)).foregroundStyle(P.subtle)
                }.padding(.top, 12)
                VStack(alignment: .leading, spacing: 16) {
                    Text(Mail.greeting); ForEach(Mail.body, id: \.self) { Text($0) }; Text(Mail.first)
                }.font(o(17)).lineSpacing(5).foregroundStyle(P.fg).padding(.top, 20)
                HStack(spacing: 12) {
                    ForEach(Mail.files, id: \.0) { f in
                        HStack(spacing: 10) {
                            PagePreview(kind: f.1).frame(width: 36, height: 44).clipShape(.rect(cornerRadius: 5))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(f.0).font(o(14, 500)).foregroundStyle(P.fg).lineLimit(1)
                                Text("\(f.1) \(f.2)").font(o(12, tab: true)).foregroundStyle(P.muted)
                            }
                            Spacer(minLength: 0)
                        }.padding(10).background(P.raised, in: .rect(cornerRadius: 16, style: .continuous))
                    }
                }.padding(.top, 24)
            }.padding(.horizontal, 20)
        }
        .safeAreaBar(edge: .bottom) {
            Dock {
                Round(symbol: "chevron.left", label: "Back")
                HStack { Text("Reply to \(Mail.first)").font(o(17)); Spacer() }.foregroundStyle(P.muted).padding(.horizontal, 20).frame(height: 52).glassEffect(.regular.interactive(), in: .capsule)
                Round(symbol: "archivebox", label: "Archive")
                Round(symbol: "ellipsis", label: "More")
            }
        }
        .background(P.main)
    }
}

struct PlaneCoach: View {
    @Environment(Run.self) private var run
    private func done() { withAnimation(P.grow) { run.done() } }
    var body: some View {
        let lift = Workout.lifts[0]
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) { Head(title: lift.name); Text(Workout.elapsed).font(o(17, 400, tab: true)).foregroundStyle(P.muted) }.padding(.top, 8).padding(.bottom, 16)
                ForEach(0..<lift.sets, id: \.self) { i in
                    let now = i == run.set
                    VStack(alignment: .leading, spacing: 0) {
                        if now {
                            VStack(alignment: .leading, spacing: 20) {
                                HStack { Text("Set \(i + 1)").font(o(15, 500)); Spacer(); Text("Last \(Workout.last[i])").font(o(15, tab: true)) }.foregroundStyle(P.muted)
                                Figure(value: lift.kg, unit: "kg")
                                Figure(value: "\(lift.reps)", unit: "reps")
                            }.padding(20).background(P.raised, in: .rect(cornerRadius: 28, style: .continuous)).padding(.horizontal, -8).padding(.vertical, 8).transition(.opacity)
                        } else {
                            HStack {
                                Text("\(i + 1)").foregroundStyle(P.subtle).frame(width: 28, alignment: .leading)
                                Text("\(lift.kg) kg × \(lift.reps)").foregroundStyle(i < run.set ? P.fg : P.subtle)
                                Spacer()
                                if i < run.set { Symbol(name: "checkmark", size: 15, weight: .semibold).foregroundStyle(P.fg) }
                            }.font(o(17, 500, tab: true)).padding(.horizontal, 12).frame(height: 48).transition(.opacity)
                        }
                    }
                }
                Text("Next").font(o(20, 600)).foregroundStyle(P.fg).padding(.top, 24).padding(.bottom, 4)
                ForEach(Workout.lifts.dropFirst()) { l in
                    HStack { Text(l.name).foregroundStyle(P.fg); Spacer(); Text("\(l.sets) × \(l.reps)").foregroundStyle(P.muted); Text("\(l.kg) kg").foregroundStyle(P.muted).frame(width: 76, alignment: .trailing) }.font(o(16, 400, tab: true)).frame(height: 44)
                }
            }.padding(.horizontal, 20)
        }
        .safeAreaBar(edge: .bottom) {
            Dock {
                HStack(spacing: 10) { Text("Rest").foregroundStyle(P.muted); Text(run.restText).foregroundStyle(P.fg).contentTransition(.numericText()) }.font(o(17, 500, tab: true)).padding(.horizontal, 20).frame(height: 56).glassEffect(.regular.interactive(), in: .capsule)
                Button(action: done) { Text("Done").font(o(17, 600)).foregroundStyle(P.onInk).frame(maxWidth: .infinity).frame(height: 56).background(P.ink, in: .capsule) }.buttonStyle(Quiet())
            }
        }
        .background(P.main)
        .onReceive(NotificationCenter.default.publisher(for: .pressDone)) { _ in done() }
    }
    struct Figure: View {
        let value: String, unit: String
        var body: some View {
            HStack(spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) { Text(value).font(o(60, 600, tab: true)).tracking(-2).foregroundStyle(P.fg); Text(unit).font(o(20, 500)).foregroundStyle(P.muted) }
                Spacer()
                ForEach(["minus", "plus"], id: \.self) { s in Button {} label: { Symbol(name: s, size: 18).foregroundStyle(P.fg).frame(width: 48, height: 48).background(P.main, in: .circle) }.buttonStyle(Quiet()) }
            }.frame(height: 60)
        }
    }
}

struct PlaneStream: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Cover().clipShape(.rect(cornerRadius: 24, style: .continuous)).padding(.top, 16)
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Music.tracks[2].title).font(o(28, 600)).tracking(-0.6).foregroundStyle(P.fg)
                    Text(Music.artist).font(o(17)).foregroundStyle(P.muted)
                }
                Spacer()
                Symbol(name: "plus", size: 20).foregroundStyle(P.fg).frame(width: 44, height: 44)
            }.padding(.top, 28)
            VStack(spacing: 10) {
                GeometryReader { g in Capsule().fill(P.track).overlay(alignment: .leading) { Capsule().fill(P.fg).frame(width: g.size.width * Music.progress) } }.frame(height: 6)
                HStack { Text(Music.atText); Spacer(); Text(Music.quality); Spacer(); Text("-" + Music.leftText) }.font(o(13, 400, tab: true)).foregroundStyle(P.muted)
            }.padding(.top, 28)
            HStack {
                Symbol(name: "shuffle", size: 20).foregroundStyle(P.muted); Spacer()
                Symbol(name: "backward.fill", size: 28); Spacer()
                Symbol(name: "pause.fill", size: 30).foregroundStyle(P.onInk).frame(width: 76, height: 76).background(P.ink, in: .circle); Spacer()
                Symbol(name: "forward.fill", size: 28); Spacer()
                Symbol(name: "repeat", size: 20).foregroundStyle(P.muted)
            }.foregroundStyle(P.fg).padding(.top, 44)
            Spacer()
        }
        .padding(.horizontal, 24)
        .safeAreaInset(edge: .bottom) {
            Dock {
                Round(symbol: "chevron.down", label: "Close")
                HStack(spacing: 12) { Text("Next").foregroundStyle(P.muted); Text("Salt Road").foregroundStyle(P.fg); Spacer() }.font(o(16, 500)).padding(.horizontal, 20).frame(height: 52).glassEffect(.regular.interactive(), in: .capsule)
                Round(symbol: "quote.bubble", label: "Lyrics")
                Round(symbol: "airplay.audio", label: "AirPlay")
            }
        }
        .background(P.main)
    }
}

struct PlaneMac: View {
    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Music.places, id: \.self) { n in
                    HStack { Text(n).font(o(14, n == "Albums" ? 600 : 500)); Spacer() }
                        .foregroundStyle(n == "Albums" ? P.fg : P.muted).padding(.horizontal, 12).frame(height: 34).background(n == "Albums" ? P.raised : .clear, in: .rect(cornerRadius: 10, style: .continuous))
                }
                Text("Playlists").font(o(13, 600)).foregroundStyle(P.fg).padding(.horizontal, 12).padding(.top, 22).padding(.bottom, 6)
                ForEach(Music.playlists, id: \.self) { Text($0).font(o(14, 500)).foregroundStyle(P.muted).padding(.horizontal, 12).frame(height: 32) }
                Spacer()
            }.frame(width: 208).padding(.horizontal, 12).padding(.top, 56)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .bottom, spacing: 28) {
                        Cover().frame(width: 192, height: 192).clipShape(.rect(cornerRadius: 18, style: .continuous))
                        VStack(alignment: .leading, spacing: 6) {
                            Text(Music.album).font(o(40, 600)).tracking(-1).foregroundStyle(P.fg)
                            Text(Music.artist).font(o(17, 500)).foregroundStyle(P.fg)
                            Text("\(Music.year) · 10 songs · 41 min · \(Music.quality)").font(o(14, tab: true)).foregroundStyle(P.muted)
                            HStack(spacing: 8) {
                                HStack(spacing: 8) { Symbol(name: "play.fill", size: 13); Text("Play").font(o(14, 600)) }.foregroundStyle(P.onInk).padding(.horizontal, 20).frame(height: 38).background(P.ink, in: .capsule)
                                Text("Shuffle").font(o(14, 600)).foregroundStyle(P.fg).padding(.horizontal, 18).frame(height: 38).background(P.raised, in: .capsule)
                            }.padding(.top, 14)
                        }
                    }.padding(.bottom, 28)
                    ForEach(Music.tracks) { t in
                        let now = t.id == Music.playing
                        HStack(spacing: 16) {
                            Group { if now { Symbol(name: "speaker.wave.2.fill", size: 12) } else { Text("\(t.id)").font(o(14, tab: true)) } }.foregroundStyle(now ? P.fg : P.subtle).frame(width: 24)
                            Text(t.title).font(o(15, now ? 600 : 400)).foregroundStyle(P.fg); Spacer()
                            Text(t.time).font(o(14, tab: true)).foregroundStyle(P.subtle)
                        }.padding(.horizontal, 12).frame(height: 36).background(now ? P.raised : .clear, in: .rect(cornerRadius: 10, style: .continuous)).padding(.horizontal, -12)
                    }
                }.padding(.horizontal, 40).padding(.top, 56)
            }
            .safeAreaBar(edge: .bottom) {
                HStack(spacing: 20) {
                    Cover().frame(width: 40, height: 40).clipShape(.rect(cornerRadius: 8, style: .continuous))
                    VStack(alignment: .leading, spacing: 1) { Text("Low Tide").font(o(14, 600)).foregroundStyle(P.fg); Text(Music.artist).font(o(12)).foregroundStyle(P.muted) }.fixedSize()
                    Spacer()
                    Symbol(name: "backward.fill", size: 16); Symbol(name: "pause.fill", size: 22); Symbol(name: "forward.fill", size: 16)
                    Spacer()
                    Text(Music.atText).font(o(12, tab: true)).foregroundStyle(P.muted)
                    Capsule().fill(P.track).frame(width: 200, height: 4).overlay(alignment: .leading) { Capsule().fill(P.fg).frame(width: 200 * Music.progress) }
                    Text("-" + Music.leftText).font(o(12, tab: true)).foregroundStyle(P.muted)
                    Symbol(name: "list.bullet", size: 15)
                }.foregroundStyle(P.fg).padding(.leading, 12).padding(.trailing, 24).frame(height: 60).glassEffect(.regular, in: .capsule).padding(.horizontal, 28).padding(.bottom, 16)
            }
        }.background(P.main)
    }
}
