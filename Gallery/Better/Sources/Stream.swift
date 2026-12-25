import SwiftUI

private let pink = Color(red: 1, green: 0.216, blue: 0.373)

private struct Cover: View {
    let name: String, size: CGFloat; var round = false
    var body: some View { art(name).resizable().scaledToFill().frame(width: size, height: size).clipShape(round ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: size > 200 ? 16 : size > 100 ? 12 : 8))) }
}

private struct Bars: View {
    var color = pink
    var body: some View { HStack(alignment: .bottom, spacing: 2) { ForEach([8.0, 14, 10], id: \.self) { RoundedRectangle(cornerRadius: 1.5).frame(width: 3, height: $0) } }.foregroundStyle(color) }
}

// MARK: Home

struct StreamHome: View {
    private let pins = [("violet-hour", "Violet Hour", false), ("small-hours", "Kestrel", true), ("glass-hours", "Glass Hours", false), ("still-life", "Still Life", false),
                        ("undergrowth", "Undergrowth", false), ("encore", "Vesna", true), ("field-notes", "Field Notes", false), ("night-ferry", "Night Ferry", false)]
    private let recents = [("night-ferry", "Night Ferry", "Album · Paper Harbour", true), ("open-mic", "Open Mic", "Low Company", false), ("barre", "Barre", "Petite Reine", false), ("cradle", "Cradle", "Ivo Lund", false), ("blue-bay", "Blue Bay", "Hana Mori", false), ("small-hours", "Small Hours", "Kestrel", false)]

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") {
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 16) {
                                ForEach(pins, id: \.1) { file, name, round in
                                    VStack(spacing: 6) {
                                        art(file).resizable().aspectRatio(1, contentMode: .fit).clipShape(round ? AnyShape(.circle) : AnyShape(.rect(cornerRadius: 10)))
                                            .overlay(alignment: .bottomTrailing) { if name == "Night Ferry" { Bars(color: .white).padding(7).background(pink, in: .circle).padding(4) } }
                                        Text(name).font(.caption.weight(.medium)).lineLimit(1).foregroundStyle(name == "Night Ferry" ? pink : .primary)
                                    }
                                }
                            }
                            Text("Recents").font(.title3.bold()).padding(.top, 24).padding(.bottom, 8)
                            ForEach(recents, id: \.1) { file, name, who, on in
                                HStack(spacing: 12) {
                                    Cover(name: file, size: 52)
                                    VStack(alignment: .leading, spacing: 2) { Text(name).foregroundStyle(on ? pink : .primary).fontWeight(on ? .semibold : .regular); Text(who).font(.subheadline).foregroundStyle(.secondary) }
                                    Spacer(minLength: 0)
                                    Image(systemName: on ? "pause.fill" : "play.fill").font(.body).foregroundStyle(on ? pink : .primary.opacity(0.7)).cell()
                                }
                                .padding(.vertical, 5)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                    .navigationTitle("Home").toolbarTitleDisplayMode(.inlineLarge)
                    .toolbar { Button("Profile", systemImage: "person.crop.circle") {}.tint(.primary) }
                }
            }
            Tab("Library", systemImage: "square.stack.fill") { Color.clear }
            Tab("Search", systemImage: "magnifyingglass") { Color.clear }
        }
        .tint(pink)
        .tabViewBottomAccessory { Mini() }
    }
}

private struct Mini: View {
    var body: some View {
        HStack(spacing: 0) {
            Cover(name: "night-ferry", size: 38)
            VStack(alignment: .leading, spacing: 0) { Text("Low Tide").font(.subheadline.weight(.semibold)); Text("Paper Harbour").font(.footnote).foregroundStyle(.secondary) }.padding(.leading, 10)
            Spacer(minLength: 0)
            Image(systemName: "pause.fill").font(.title3).cell()
            Image(systemName: "forward.fill").font(.title3).cell()
        }
        .padding(.leading, 12).padding(.trailing, 6)
        // Where the song is, without opening anything.
        .overlay(alignment: .bottomLeading) {
            GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.12)); Capsule().fill(pink).frame(width: g.size.width * 0.46) } }.frame(height: 2.5).padding(.horizontal, 24).offset(y: -1)
        }
    }
}

// MARK: Album

struct StreamAlbum: View {
    private let songs = [("Slipway", "3:12"), ("Marker Buoy", "4:20"), ("Low Tide", "4:05"), ("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10"), ("Home Port", "3:26")]
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house.fill") {
                NavigationStack {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            HStack(alignment: .bottom, spacing: 16) {
                                Cover(name: "night-ferry", size: 148).shadow(color: .black.opacity(0.3), radius: 14, y: 8)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Night Ferry").font(.title2.bold())
                                    HStack(spacing: 4) { Text("Paper Harbour"); Image(systemName: "chevron.right").font(.caption2.bold()).opacity(0.6) }.font(.callout.weight(.medium))
                                    Text("2026 · 10 songs · 41 min").font(.footnote).foregroundStyle(.primary.opacity(0.7))
                                    Text("FLAC 24/96").font(.caption2.weight(.semibold)).padding(.horizontal, 8).padding(.vertical, 3).background(.primary.opacity(0.1), in: .capsule).padding(.top, 2)
                                }
                            }
                            .padding(.horizontal, 20)
                            HStack(spacing: 0) {
                                Image(systemName: "pause.fill").font(.title3).foregroundStyle(.white).frame(width: 52, height: 52).background(pink, in: .circle).padding(.trailing, 8)
                                ForEach(["shuffle", "checkmark.circle.fill", "arrow.down.circle", "pin"], id: \.self) { Image(systemName: $0).font(.title3).foregroundStyle($0 == "checkmark.circle.fill" ? pink : .primary).cell() }
                                Spacer()
                                Image(systemName: "arrow.up.arrow.down").font(.title3).cell()
                            }
                            .padding(.leading, 20).padding(.trailing, 10).padding(.vertical, 14)
                            ForEach(Array(songs.enumerated()), id: \.offset) { i, s in
                                let on = i == 2, swiped = i == 4
                                ZStack(alignment: .leading) {
                                    if swiped { HStack(spacing: 8) { Image(systemName: "text.line.first.and.arrowtriangle.forward"); Text("Next") }.font(.subheadline.weight(.semibold)).foregroundStyle(.white).padding(.leading, 20).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).background(pink) }
                                    HStack(spacing: 12) {
                                        Group { if on { Bars() } else { Text("\(i + 1)").font(.subheadline.monospacedDigit()).foregroundStyle(.primary.opacity(0.6)) } }.frame(width: 22)
                                        Text(s.0).foregroundStyle(on ? pink : .primary).fontWeight(on ? .semibold : .regular)
                                        Spacer()
                                        Text(on ? "-2:16" : s.1).font(.subheadline.monospacedDigit()).foregroundStyle(on ? pink : .primary.opacity(0.6))
                                    }
                                    .padding(.horizontal, 20).frame(height: 44)
                                    .background(on ? AnyShapeStyle(pink.opacity(0.1)) : swiped ? AnyShapeStyle(Color(.systemBackground)) : AnyShapeStyle(.clear))
                                    .offset(x: swiped ? 112 : 0)
                                }
                                .clipped()
                            }
                        }
                        .padding(.top, 4)
                    }
                    .background(alignment: .top) { art("night-ferry").resizable().scaledToFill().frame(height: 380).blur(radius: 60).opacity(0.4).mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)).ignoresSafeArea() }
                    .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Back", systemImage: "chevron.backward") {} }; ToolbarItem(placement: .topBarTrailing) { Button("More", systemImage: "ellipsis") {} } }
                    .tint(.primary)
                }
            }
            Tab("Library", systemImage: "square.stack.fill") { Color.clear }
            Tab("Search", systemImage: "magnifyingglass") { Color.clear }
        }
        .tint(pink).tabViewBottomAccessory { Mini() }
    }
}

// MARK: Now playing

struct StreamPlayer: View {
    enum Mode { case cover, lyrics, queue }
    let mode: Mode
    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(.white.opacity(0.4)).frame(width: 36, height: 5).padding(.top, 8)
            if mode == .cover {
                Spacer(minLength: 16)
                Cover(name: "night-ferry", size: 338).shadow(color: .black.opacity(0.4), radius: 28, y: 16)
                Spacer(minLength: 16)
                HStack {
                    VStack(alignment: .leading, spacing: 2) { Text("Low Tide").font(.title2.bold()); Text("Paper Harbour").font(.title3).opacity(0.8) }
                    Spacer()
                    round("plus"); round("ellipsis").padding(.leading, 8)
                }
                line.padding(.top, 20); transport(1).padding(.top, 8); modes.padding(.top, 20)
                HStack(spacing: 8) { Text("Next").opacity(0.7); Text("Salt Road").fontWeight(.semibold); Text("3:48").opacity(0.7).monospacedDigit() }.font(.footnote).padding(.top, 12)
            } else {
                HStack(spacing: 12) {
                    Cover(name: "night-ferry", size: 52)
                    VStack(alignment: .leading, spacing: 2) { Text("Low Tide").font(.headline); Text("Paper Harbour").font(.subheadline).opacity(0.8) }
                    Spacer()
                    round("plus"); round("ellipsis")
                }
                .padding(.top, 12)
                Group { if mode == .lyrics { lyrics } else { queue } }.frame(maxHeight: .infinity, alignment: .top).clipped()
                line; HStack(spacing: 0) { Spacer(); transport(0.8); Spacer() }.padding(.top, 2); modes.padding(.top, 4)
            }
        }
        .foregroundStyle(.white).padding(.horizontal, 28).padding(.bottom, 4)
        .background { art("night-ferry").resizable().scaledToFill().scaleEffect(1.6).blur(radius: 70).overlay(.black.opacity(0.35)).ignoresSafeArea() }
        .environment(\.colorScheme, .dark)
    }

    private func round(_ s: String) -> some View { Image(systemName: s).font(.body.weight(.semibold)).frame(width: 40, height: 40).glassEffect(.regular.interactive(), in: .circle) }

    private var line: some View {
        VStack(spacing: 6) {
            GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.white.opacity(0.25)); Capsule().fill(.white).frame(width: g.size.width * 0.46) } }.frame(height: 7)
            HStack { Text("1:53").frame(maxWidth: .infinity, alignment: .leading); Text("FLAC 24/96").fontWeight(.semibold); Text("-2:12").frame(maxWidth: .infinity, alignment: .trailing) }.font(.caption.monospacedDigit()).opacity(0.85)
        }
    }

    private func transport(_ k: CGFloat) -> some View {
        HStack(spacing: 0) {
            Image(systemName: "shuffle").font(.system(size: 20)).foregroundStyle(.black).frame(width: 40, height: 40).background(.white.opacity(0.9), in: .circle)
            Spacer(); Image(systemName: "backward.fill").font(.system(size: 30 * k)); Spacer()
            Image(systemName: "pause.fill").font(.system(size: 46 * k)).frame(height: 76 * k); Spacer()
            Image(systemName: "forward.fill").font(.system(size: 30 * k)); Spacer()
            Image(systemName: "repeat").font(.system(size: 20)).frame(width: 40, height: 40)
        }
    }

    private var modes: some View {
        HStack(spacing: 0) {
            ForEach(["quote.bubble", "airplayaudio", "waveform", "list.bullet"], id: \.self) { s in
                let on = (s == "quote.bubble" && mode == .lyrics) || (s == "list.bullet" && mode == .queue) || s == "waveform"
                Image(systemName: s).font(.title3).foregroundStyle(on ? .black : .white).frame(width: 44, height: 44).background { if on { Circle().fill(.white.opacity(0.9)) } }.frame(maxWidth: .infinity)
            }
        }
    }

    private var lyrics: some View {
        VStack(alignment: .leading, spacing: 22) {
            ForEach(Array(["to the place where it was", "Low tide, low tide", "all the boats on their sides", "waiting for the moon to change its mind", "Low tide, low tide", "I can walk to where you are", "if I leave by the stairs"].enumerated()), id: \.offset) { i, t in
                Text(t).font(.system(size: 30, weight: .bold)).tracking(-0.4).opacity(i == 1 ? 1 : i == 0 ? 0.4 : max(0.45, 0.7 - Double(i - 2) * 0.06)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 20)
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.9), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
    }

    private var queue: some View {
        VStack(alignment: .leading, spacing: 0) {
            head("Added by you", "1 song", "Clear"); row("open-mic", "Open Mic", "Low Company", "3:20")
            head("From Night Ferry", "7 songs · 30 min", nil)
            ForEach([("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10")], id: \.0) { row("night-ferry", $0.0, "Paper Harbour", $0.1) }
        }
        .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.92), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
    }
    private func head(_ t: String, _ n: String, _ action: String?) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) { Text(t).font(.headline); Text(n).font(.footnote).opacity(0.75); Spacer(); if let action { Text(action).font(.subheadline.weight(.semibold)) } }.padding(.top, 18).padding(.bottom, 4)
    }
    private func row(_ file: String, _ t: String, _ who: String, _ len: String) -> some View {
        HStack(spacing: 12) {
            Cover(name: file, size: 44)
            VStack(alignment: .leading, spacing: 1) { Text(t); Text(who).font(.subheadline).opacity(0.75) }
            Spacer(); Text(len).font(.subheadline.monospacedDigit()).opacity(0.75); Image(systemName: "line.3.horizontal").opacity(0.6).frame(width: 32, height: 44)
        }
        .frame(height: 54)
    }
}
