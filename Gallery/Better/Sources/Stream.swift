import SwiftUI

private let pink = Color(red: 1, green: 0.216, blue: 0.373)
/// One margin for titles, covers, rows and symbols.
private let edge: CGFloat = 20

/// `-long YES` checks a title that doesn't fit.
private let playing = UserDefaults.standard.bool(forKey: "long") ? "Low Tide (Live from the Lighthouse at Kestrel Point)" : "Low Tide"

private struct Cover: View {
    let name: String, size: CGFloat; var round = false
    var body: some View { art(name).resizable().scaledToFill().frame(width: size, height: size).clipShape(round ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: size > 200 ? 14 : size > 100 ? 12 : size > 40 ? 9 : 7, style: .continuous))) }
}

private struct Bars: View {
    var height: CGFloat = 13
    var body: some View { HStack(alignment: .bottom, spacing: 2) { ForEach([0.55, 1, 0.75], id: \.self) { Capsule().frame(width: 2.5, height: height * $0) } }.foregroundStyle(pink).frame(height: height, alignment: .bottom) }
}

/// A symbol in a row whose first and last line up with the margin: 44 points to touch, drawn from its own edge.
private struct Symbol: View {
    let name: String; var size: CGFloat = 20; var weight = Font.Weight.medium; var align = Alignment.center
    var body: some View { Image(systemName: name).font(.system(size: size, weight: weight)).frame(width: 44, height: 44, alignment: align).contentShape(.rect) }
}

/// The page fades to its own colour before the small player, so nothing is read through the glass.
struct Floor: ViewModifier {
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                VStack(spacing: 0) {
                    LinearGradient(colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)], startPoint: .top, endPoint: .bottom).frame(height: 32)
                    Color(.systemBackground).frame(height: 1).background(Color(.systemBackground), ignoresSafeAreaEdges: .bottom)
                }
                .allowsHitTesting(false)
            }
    }
}

private struct Shell<Page: View>: View {
    @ViewBuilder let page: Page
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") { page.modifier(Floor()) }
            Tab("Library", systemImage: "square.stack.fill") { Color.clear }
            Tab("Search", systemImage: "magnifyingglass") { Color.clear }
        }
        .tint(pink).tabViewBottomAccessory { Mini() }
    }
}

private struct Mini: View {
    var body: some View {
        HStack(spacing: 0) {
            Cover(name: "night-ferry", size: 32)
            VStack(alignment: .leading, spacing: 0) { Text(playing).font(.subheadline.weight(.semibold)); Text("Paper Harbour").font(.footnote).foregroundStyle(.primary.opacity(0.65)) }.lineLimit(1).dynamicTypeSize(...DynamicTypeSize.xLarge).padding(.leading, 12)
            Spacer(minLength: 8)
            Symbol(name: "pause.fill", size: 20); Symbol(name: "forward.fill", size: 20)
        }
        // Clear of the capsule's curve: the same space beside the cover as the last symbol has.
        .padding(.leading, 16).padding(.trailing, 8)
    }
}

// MARK: Home

struct StreamHome: View {
    @Environment(\.dynamicTypeSize) private var textSize
    private let pins = [("violet-hour", "Violet Hour", false), ("small-hours", "Kestrel", true), ("glass-hours", "Glass Hours", false), ("still-life", "Still Life", false),
                        ("undergrowth", "Undergrowth", false), ("encore", "Vesna", true), ("field-notes", "Field Notes", false), ("kilometre-zero", "Kilometre Zero", false)]
    private let recents = [("night-ferry", "Night Ferry", "Paper Harbour", true), ("open-mic", "Open Mic", "Low Company", false), ("barre", "Barre", "Petite Reine", false), ("cradle", "Cradle", "Ivo Lund", false), ("blue-bay", "Blue Bay", "Hana Mori", false), ("slack-water", "Slack Water", "Kestrel", false)]

    var body: some View {
        Shell {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack { Text("Home").font(.largeTitle.bold()); Spacer(); Image(systemName: "person.fill").font(.system(size: 17, weight: .medium)).frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: .circle) }.frame(height: 52)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: textSize.isAccessibilitySize ? 2 : 4), spacing: 16) {
                        ForEach(pins, id: \.1) { file, name, round in
                            VStack(spacing: 6) {
                                art(file).resizable().aspectRatio(1, contentMode: .fit).clipShape(round ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: 10, style: .continuous)))
                                Text(name).font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.85).foregroundStyle(.primary.opacity(0.85))
                            }
                        }
                    }
                    .padding(.top, 8)
                    Text("Recents").font(.title3.bold()).padding(.top, 28).padding(.bottom, 8)
                    ForEach(recents, id: \.1) { file, name, who, on in
                        HStack(spacing: 14) {
                            Cover(name: file, size: 48)
                            VStack(alignment: .leading, spacing: 2) { HStack(spacing: 6) { if on { Bars() }; Text(name).foregroundStyle(on ? pink : .primary) }; Text(who).font(.subheadline).foregroundStyle(.primary.opacity(0.6)) }
                            Spacer(minLength: 0)
                            Symbol(name: on ? "pause.fill" : "play.fill", size: 17, align: .trailing).foregroundStyle(.primary.opacity(on ? 1 : 0.45))
                        }
                        .padding(.vertical, 4).frame(minHeight: 60)
                    }
                }
                .padding(.horizontal, edge)
            }
        }
    }
}

// MARK: Album

/// Swiped right, a song plays next. A pink capsule grows from the margin under the finger, clear of the row; past
/// the mark it fills, says what it will do, and the phone ticks. The row lifts onto its own rounded card as it moves.
struct SwipeNext<Row: View>: View {
    var at: CGFloat = 0, queued = false
    @ViewBuilder let row: Row
    static var commit: CGFloat { 112 }
    var body: some View {
        let on = at >= Self.commit
        ZStack(alignment: .leading) {
            if at > 24 {
                HStack(spacing: 6) { Image(systemName: queued ? "checkmark" : "text.line.first.and.arrowtriangle.forward").font(.system(size: 15, weight: .semibold)); if on { Text("Next").font(.subheadline.weight(.semibold)).fixedSize() } }
                    .foregroundStyle(on || queued ? .white : pink)
                    .frame(width: max(24, at - 16), height: 36).background(on || queued ? pink : pink.opacity(0.15), in: .capsule)
                    .opacity(min(1, (at - 24) / 24)).padding(.leading, edge)
            }
            row.padding(.horizontal, 8).frame(minHeight: 44)
                .background { if at > 0 { RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color(light: .white, dark: Color(white: 0.13))).shadow(color: .black.opacity(0.14), radius: 10, y: 3) } }
                .padding(.horizontal, edge - 8).offset(x: at)
        }
        .frame(minHeight: 44)
    }
}

private struct Song: View {
    let n: Int, title: String, length: String; var on = false
    var body: some View {
        HStack(spacing: 14) {
            Group { if on { Bars(height: 14) } else { Text("\(n)").font(.subheadline.monospacedDigit()).foregroundStyle(.primary.opacity(0.55)) } }.lineLimit(1).fixedSize().frame(minWidth: 20)
            Text(on ? playing : title).foregroundStyle(on ? pink : .primary).lineLimit(1)
            Spacer(minLength: 8)
            Text(length).font(.subheadline.monospacedDigit()).foregroundStyle(.primary.opacity(0.55))
        }
    }
}

struct StreamAlbum: View {
    var swipe: CGFloat = 0
    private let songs = [("Slipway", "3:12"), ("Marker Buoy", "4:20"), ("Low Tide", "4:05"), ("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10"), ("Home Port", "3:26")]
    var body: some View {
        Shell {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack { Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: .circle); Spacer(); Image(systemName: "ellipsis").font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: .circle) }.padding(.horizontal, edge).frame(height: 52)
                    HStack(alignment: .bottom, spacing: 16) {
                        Cover(name: "night-ferry", size: 140).shadow(color: .black.opacity(0.28), radius: 14, y: 8)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Night Ferry").font(.title2.bold())
                            Text("Paper Harbour").font(.callout).foregroundStyle(.primary.opacity(0.75))
                            Text("2026 · 10 songs · 41 min").font(.caption).foregroundStyle(.primary.opacity(0.65))
                            Text("FLAC 24/96").font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3).glassEffect(.regular, in: .capsule).padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, edge).padding(.top, 8)
                    HStack(spacing: 0) {
                        Image(systemName: "pause.fill").font(.system(size: 20)).foregroundStyle(.white).frame(width: 52, height: 52).background(pink, in: .circle).padding(.trailing, 10)
                        ForEach(["shuffle", "plus.circle", "arrow.down.circle", "pin"], id: \.self) { Symbol(name: $0) }
                        Spacer(); Symbol(name: "arrow.up.arrow.down", align: .trailing)
                    }
                    .padding(.horizontal, edge).padding(.vertical, 14)
                    ForEach(Array(songs.enumerated()), id: \.offset) { i, s in SwipeNext(at: i == 4 ? swipe : 0) { Song(n: i + 1, title: s.0, length: s.1, on: i == 2) } }
                }
            }
            .background(alignment: .top) { art("night-ferry").resizable().scaledToFill().frame(height: 620).blur(radius: 80).opacity(0.45).mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)).ignoresSafeArea() }
        }
    }
}

/// The swipe, stage by stage.
struct StreamSwipe: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            stage("Resting", 0); stage("A short pull: not enough yet", 60); stage("Past the mark: let go and it plays next", 136); stage("Pulled further", 200); stage("Let go: queued, settling back", 52, queued: true)
            Spacer()
        }
        .padding(.top, 40)
    }
    private func stage(_ t: String, _ at: CGFloat, queued: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8) { Text(t).font(.footnote.weight(.medium)).foregroundStyle(.secondary).padding(.horizontal, edge); SwipeNext(at: at, queued: queued) { Song(n: 5, title: "Lanterns", length: "5:02") } }.padding(.bottom, 32)
    }
}

// MARK: Now playing

struct StreamPlayer: View {
    enum Mode { case cover, lyrics, queue }
    let mode: Mode
    private let side: CGFloat = 28

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(.white.opacity(0.35)).frame(width: 36, height: 5).padding(.top, 8)
            if mode == .cover {
                Spacer(minLength: 0)
                GeometryReader { g in Cover(name: "night-ferry", size: g.size.width).shadow(color: .black.opacity(0.4), radius: 28, y: 16) }.aspectRatio(1, contentMode: .fit)
                Spacer(minLength: 0)
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) { Text(playing).font(.title2.bold()).lineLimit(1); Text("Paper Harbour").font(.title3).foregroundStyle(.white.opacity(0.8)); quality.padding(.top, 4) }
                    Spacer(); add
                }
            } else {
                HStack(spacing: 14) {
                    Cover(name: "night-ferry", size: 60)
                    VStack(alignment: .leading, spacing: 1) { Text(playing).font(.headline).lineLimit(1); Text("Paper Harbour").font(.subheadline).foregroundStyle(.white.opacity(0.8)) }
                    Spacer(); add
                }
                .padding(.top, 16)
                Color.clear.overlay(alignment: .top) { Group { if mode == .lyrics { lyrics } else { queue } }.fixedSize(horizontal: false, vertical: true) }.clipped()
                    .mask { VStack(spacing: 0) { LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 16); Color.black; LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 48); Color.clear.frame(height: 16) } }
            }
            // The same block in the same place, whatever is above it.
            controls.padding(.top, mode == .cover ? 24 : 0)
        }
        .foregroundStyle(.white).padding(.horizontal, side)
        .background { art("night-ferry").resizable().scaledToFill().scaleEffect(1.6).blur(radius: 70).overlay { LinearGradient(colors: [.black.opacity(0.2), .black.opacity(0.35), .black.opacity(0.72)], startPoint: .top, endPoint: .bottom) }.ignoresSafeArea() }
        .environment(\.colorScheme, .dark)
    }

    private var quality: some View { Text("FLAC 24/96").font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3).glassEffect(.regular, in: .capsule) }
    private var add: some View { Image(systemName: "plus").font(.system(size: 18, weight: .semibold)).frame(width: 44, height: 44).glassEffect(.regular.interactive(), in: .circle) }

    private var controls: some View {
        VStack(spacing: 0) {
            GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.22)); Capsule().fill(.white.opacity(0.9)).frame(width: g.size.width * 113 / 245) } }.frame(height: 7)
            HStack { Text("1:53"); Spacer(); Text("-2:12") }.font(.caption.monospacedDigit()).dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(.white.opacity(0.75)).padding(.top, 8)
            // Five columns, shared by both rows. The outer symbols start at the margin.
            HStack(spacing: 0) {
                lit("shuffle", on: true, align: .leading); Spacer(minLength: 0)
                Image(systemName: "backward.fill").font(.system(size: 30)).frame(width: 64, height: 64); Spacer(minLength: 0)
                Image(systemName: "pause.fill").font(.system(size: 46)).frame(width: 64, height: 64); Spacer(minLength: 0)
                Image(systemName: "forward.fill").font(.system(size: 30)).frame(width: 64, height: 64); Spacer(minLength: 0)
                lit("repeat", on: false, align: .trailing)
            }
            .padding(.top, 14)
            HStack(spacing: 0) {
                lit(mode == .lyrics ? "quote.bubble.fill" : "quote.bubble", on: mode == .lyrics, align: .leading); Spacer(minLength: 0)
                lit("waveform", on: true); Spacer(minLength: 0); lit("airplay.audio", on: false); Spacer(minLength: 0); lit("ellipsis", on: false); Spacer(minLength: 0)
                lit("list.bullet", on: mode == .queue, align: .trailing)
            }
            .padding(.top, 14).padding(.bottom, 12)
        }
    }

    /// On is the symbol lit, with a dot under it; off is the same symbol dimmed.
    private func lit(_ name: String, on: Bool, align: Alignment = .center) -> some View {
        Image(systemName: name).font(.system(size: 21, weight: on ? .semibold : .medium)).foregroundStyle(.white.opacity(on ? 1 : 0.55))
            // Every symbol in a box of one height, so the dots of a row share a line.
            .frame(height: 26).overlay(alignment: .bottom) { if on { Circle().fill(.white).frame(width: 4, height: 4).offset(y: 8) } }
            .frame(width: 64, height: 44, alignment: align)
    }

    private var lyrics: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(Array(["to the place where it was", "Low tide, low tide", "all the boats on their sides", "waiting for the moon to change its mind", "Low tide, low tide", "I can walk to where you are", "if I leave by the stairs"].enumerated()), id: \.offset) { i, t in
                Text(t).font(.system(size: 30, weight: .bold)).tracking(-0.4).foregroundStyle(.white.opacity(i == 1 ? 1 : i == 0 ? 0.35 : 0.5)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 24)
    }

    private var queue: some View {
        VStack(alignment: .leading, spacing: 0) {
            head("Added by you", "Clear"); row("open-mic", "Open Mic", "Low Company", "3:20")
            head("Continue from Night Ferry", nil)
            ForEach([("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10")], id: \.0) { row("night-ferry", $0.0, "Paper Harbour", $0.1) }
        }
    }
    private func head(_ t: String, _ action: String?) -> some View { HStack { Text(t).font(.headline); Spacer(); if let action { Text(action).font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.8)) } }.lineLimit(1).frame(minHeight: 24).padding(.top, 20).padding(.bottom, 6) }
    private func row(_ file: String, _ t: String, _ who: String, _ len: String) -> some View {
        HStack(spacing: 14) {
            Cover(name: file, size: 46)
            VStack(alignment: .leading, spacing: 1) { Text(t); Text(who).font(.subheadline).foregroundStyle(.white.opacity(0.65)) }
            Spacer(); Text(len).font(.subheadline.monospacedDigit()).foregroundStyle(.white.opacity(0.65)); Image(systemName: "line.3.horizontal").font(.system(size: 17, weight: .medium)).foregroundStyle(.white.opacity(0.4)).padding(.leading, 2)
        }
        .lineLimit(1).padding(.vertical, 4).frame(minHeight: 58)
    }
}

private extension Color {
    init(light: Color, dark: Color) { self.init(uiColor: UIColor { UIColor($0.userInterfaceStyle == .dark ? dark : light) }) }
}
