import SwiftUI

private let pink = Color(red: 1, green: 0.216, blue: 0.373)
private func art(_ n: String) -> Image { Image(nsImage: NSImage(contentsOfFile: (ProcessInfo.processInfo.environment["ART"] ?? "") + "/covers/" + n + ".jpg") ?? NSImage()) }

@main struct BetterMac: App {
    var body: some Scene {
        Window("Stream", id: "main") { StreamMac().frame(width: 1240, height: 800).preferredColorScheme(UserDefaults.standard.string(forKey: "look") == "dark" ? .dark : .light).toolbar { ToolbarItem { Color.clear.frame(width: 1, height: 1) }.sharedBackgroundVisibility(.hidden) }.toolbarBackgroundVisibility(.hidden, for: .windowToolbar) }.windowToolbarStyle(.unified(showsTitle: false)).windowResizability(.contentSize)
    }
}

private struct Cover: View {
    let name: String, size: CGFloat
    var body: some View { art(name).resizable().scaledToFill().frame(width: size, height: size).clipShape(.rect(cornerRadius: size > 100 ? 12 : 8, style: .continuous)) }
}

/// Today's window, with the queue beside the page in a panel of the sidebar's own shape.
struct StreamMac: View {
    private let songs = [("Slipway", "3:12"), ("Marker Buoy", "4:20"), ("Low Tide", "4:05"), ("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10"), ("Home Port", "3:26")]
    private let gap: CGFloat = 8
    var body: some View {
        VStack(spacing: gap) {
            HStack(alignment: .top, spacing: 0) {
                sidebar.frame(width: 224)
                page.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).clipped()
                queue.frame(width: 300)
            }
            bar
        }
        .padding(gap).ignoresSafeArea()
        .background { ZStack(alignment: .top) { Color(nsColor: .windowBackgroundColor); art("night-ferry").resizable().scaledToFill().frame(height: 520).blur(radius: 90).opacity(0.4).mask(LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)) }.ignoresSafeArea() }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            item("house", "Home", on: true); item("magnifyingglass", "Search")
            Text("Library").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary).padding(.leading, 12).padding(.top, 14).padding(.bottom, 4)
            ForEach([("music.note.list", "Playlists"), ("dot.radiowaves.left.and.right", "Podcasts"), ("music.mic", "Artists"), ("square.stack", "Albums"), ("arrow.up.circle", "Uploads"), ("arrow.down.circle", "Downloaded"), ("clock", "History")], id: \.1) { item($0.0, $0.1) }
        }
        .padding(8).padding(.top, 36).glassEffect(.regular, in: .rect(cornerRadius: 20))
    }
    private func item(_ s: String, _ t: String, on: Bool = false) -> some View {
        HStack(spacing: 10) { Image(systemName: s).font(.system(size: 14)).foregroundStyle(on ? pink : Color.secondary).frame(width: 20); Text(t).font(.system(size: 13.5, weight: .medium)); Spacer() }
            .padding(.horizontal, 10).frame(height: 32).background(on ? Color.primary.opacity(0.07) : Color.clear, in: .rect(cornerRadius: 12))
    }

    private var page: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold)).frame(width: 34, height: 34).glassEffect(.regular, in: .circle).padding(.leading, 20)
            HStack(alignment: .bottom, spacing: 18) {
                Cover(name: "night-ferry", size: 148).shadow(color: .black.opacity(0.25), radius: 14, y: 8)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Night Ferry").font(.system(size: 21, weight: .bold)); Text("Paper Harbour").font(.system(size: 13.5)).foregroundStyle(.primary.opacity(0.75)); Text("2026 · 10 songs · 41 min").font(.system(size: 12)).foregroundStyle(.primary.opacity(0.65))
                    Text("FLAC 24/96").font(.system(size: 11, weight: .semibold)).padding(.horizontal, 9).padding(.vertical, 4).glassEffect(.regular, in: .capsule).padding(.top, 2)
                }
            }
            .padding(.leading, 20).padding(.top, 16)
            HStack(spacing: 20) {
                Image(systemName: "pause.fill").font(.system(size: 17)).foregroundStyle(.white).frame(width: 50, height: 50).background(pink, in: .circle)
                ForEach(["shuffle", "plus.circle", "arrow.down.circle", "pin"], id: \.self) { Image(systemName: $0).font(.system(size: 17)).frame(width: 20) }
                Spacer(); Image(systemName: "arrow.up.arrow.down").font(.system(size: 17))
            }
            .padding(.leading, 20).padding(.trailing, 24).padding(.vertical, 16)
            ForEach(Array(songs.enumerated()), id: \.offset) { i, s in
                let on = i == 2, over = i == 4
                HStack(spacing: 14) {
                    Group {
                        if on { HStack(alignment: .bottom, spacing: 2) { ForEach([7.0, 12, 9], id: \.self) { Capsule().frame(width: 2.5, height: $0) } }.foregroundStyle(pink) }
                        else if over { Image(systemName: "play.fill").font(.system(size: 11)) }
                        else { Text("\(i + 1)").foregroundStyle(.primary.opacity(0.55)) }
                    }
                    .frame(width: 20)
                    Text(s.0).font(.system(size: 13.5)).foregroundStyle(on ? pink : Color.primary); Spacer()
                    if over { Image(systemName: "text.line.first.and.arrowtriangle.forward").font(.system(size: 13)).foregroundStyle(.primary.opacity(0.7)); Image(systemName: "ellipsis").font(.system(size: 13)).foregroundStyle(.primary.opacity(0.7)).padding(.leading, 4) }
                    Text(s.1).foregroundStyle(.primary.opacity(0.55)).frame(width: 36, alignment: .trailing)
                }
                .font(.system(size: 13).monospacedDigit()).padding(.horizontal, 8).frame(height: 36).background(over ? Color.primary.opacity(0.06) : Color.clear, in: .rect(cornerRadius: 10)).padding(.leading, 12).padding(.trailing, 16)
            }
        }
    }

    private var queue: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack { Text("Queue").font(.system(size: 15, weight: .bold)); Spacer(); Image(systemName: "xmark").font(.system(size: 11, weight: .semibold)).foregroundStyle(.secondary) }.frame(height: 28)
            head("Added by you", "Clear"); row("open-mic", "Open Mic", "Low Company", "3:20")
            head("Continue from Night Ferry", nil)
            ForEach([("Salt Road", "3:48"), ("Lanterns", "5:02"), ("Engine Room", "2:57"), ("Harbour Light", "4:33"), ("Second Crossing", "3:41"), ("Fog Signal", "6:10"), ("Home Port", "3:26")], id: \.0) { row("night-ferry", $0.0, "Paper Harbour", $0.1) }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.top, 12).frame(maxHeight: .infinity, alignment: .top).glassEffect(.regular, in: .rect(cornerRadius: 20))
    }
    private func head(_ t: String, _ a: String?) -> some View { HStack { Text(t).font(.system(size: 12.5, weight: .semibold)); Spacer(); if let a { Text(a).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary) } }.padding(.top, 14).padding(.bottom, 6) }
    private func row(_ f: String, _ t: String, _ w: String, _ l: String) -> some View {
        HStack(spacing: 10) { Cover(name: f, size: 38); VStack(alignment: .leading, spacing: 1) { Text(t).font(.system(size: 13)); Text(w).font(.system(size: 12)).foregroundStyle(.primary.opacity(0.6)) }; Spacer(); Text(l).font(.system(size: 12).monospacedDigit()).foregroundStyle(.primary.opacity(0.55)); Image(systemName: "line.3.horizontal").font(.system(size: 12)).foregroundStyle(.primary.opacity(0.35)) }.frame(height: 48)
    }

    private var bar: some View {
        HStack(spacing: 0) {
            HStack(spacing: 12) { Cover(name: "night-ferry", size: 44); VStack(alignment: .leading, spacing: 2) { Text("Low Tide").font(.system(size: 13, weight: .semibold)); Text("Paper Harbour").font(.system(size: 12)).foregroundStyle(.primary.opacity(0.65)) }; lit("plus").padding(.leading, 8); Spacer(minLength: 0) }.frame(maxWidth: .infinity)
            VStack(spacing: 11) {
                HStack(spacing: 26) { lit("shuffle", on: true); Image(systemName: "backward.fill").font(.system(size: 17)); Image(systemName: "pause.fill").font(.system(size: 21)).frame(width: 20); Image(systemName: "forward.fill").font(.system(size: 17)); lit("repeat") }
                HStack(spacing: 10) { Text("1:53"); GeometryReader { g in ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.14)); Capsule().fill(.primary.opacity(0.75)).frame(width: g.size.width * 113 / 245) } }.frame(width: 300, height: 4); Text("-2:12") }.font(.system(size: 11).monospacedDigit()).foregroundStyle(.primary.opacity(0.65))
            }
            HStack(spacing: 20) { Spacer(minLength: 0); lit("quote.bubble"); lit("list.bullet", on: true); lit("airplay.audio"); Image(systemName: "speaker.wave.2.fill").font(.system(size: 13)).foregroundStyle(.primary.opacity(0.55)); ZStack(alignment: .leading) { Capsule().fill(.primary.opacity(0.14)); Capsule().fill(.primary.opacity(0.75)).frame(width: 63) }.frame(width: 90, height: 4) }.frame(maxWidth: .infinity)
        }
        .padding(.leading, 20).padding(.trailing, 28).frame(height: 72).glassEffect(.regular, in: .capsule)
    }
    private func lit(_ s: String, on: Bool = false) -> some View { Image(systemName: s).font(.system(size: 15, weight: on ? .semibold : .regular)).foregroundStyle(.primary.opacity(on ? 1 : 0.5)).frame(width: 20, height: 18).overlay(alignment: .bottom) { if on { Image(systemName: "circle.fill").font(.system(size: 4)).foregroundStyle(.primary).offset(y: 5) } } }
}
