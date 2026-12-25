import SwiftUI

private let accent = Color(red: 0.36, green: 0.36, blue: 0.96)
private struct Face: View {
    let file: String?, name: String, colour: Color; var size: CGFloat = 48; var square = false, online = false
    var body: some View {
        Group { if let file { art(file).resizable().scaledToFill() } else { Text(name.prefix(1).uppercased()).font(.system(size: size * 0.42, weight: .semibold)).foregroundStyle(colour).frame(maxWidth: .infinity, maxHeight: .infinity).background(colour.opacity(0.18)) } }
            .frame(width: size, height: size).clipShape(square ? AnyShape(.rect(cornerRadius: size * 0.28)) : AnyShape(.circle))
            .overlay(alignment: .bottomTrailing) { if online { Circle().fill(.green).stroke(Color(.systemBackground), lineWidth: 2).frame(width: 12, height: 12).offset(x: 1, y: 1) } }
    }
}

struct ChatList: View {
    @State private var search = ""
    var body: some View {
        NavigationStack {
            List {
                Group {
                    invite
                    head("Pinned"); row("violet-hour", "mira", .purple, "He’ll say a different Oskar ate them 😌", "09:05", online: true)
                    head("Chats")
                    row("glass-hours", "quantum", .blue, "Mermin would like a word. He coined it", "13:31", who: "kai", unread: 4, mention: true)
                    row("barre", "proofs", .teal, "kai, tobi are typing…", "13:29", unread: 2, typing: true)
                    row("open-mic", "general", .orange, "Photo", "10:05", who: "kai", photo: "field-notes")
                    row("undergrowth", "paradoxes", .green, "One box, then dinner", "09:58", mine: "checkmark")
                    row("cradle", "philosophy-of-mind", .pink, "says the man whose whole personality is a thought experiment", "08:34", who: "fern")
                    row(nil, "reading-group", .brown, "Draft: I’m two chapters behind, but", "Thu", draft: true)
                    row("blue-bay", "cosmology", .green, "One of the cheapest observations in physics", "Thu", who: "Oskar")
                }
                .listRowSeparator(.hidden).listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16))
            }
            .listStyle(.plain).environment(\.defaultMinListRowHeight, 1)
            .safeAreaBar(edge: .top) {
                HStack(alignment: .top, spacing: 0) {
                    ForEach([("All", nil, 0), ("Quanta", "still-life", 6), ("Agora", "kilometre-zero", 0), ("Manifold", "encore", 0), ("Family", nil, 1)] as [(String, String?, Int)], id: \.0) { n, f, c in
                        VStack(spacing: 4) {
                            Group { if n == "All" { Image(systemName: "bubble.left.and.bubble.right.fill").font(.system(size: 17)).foregroundStyle(Color(.systemBackground)).frame(width: 44, height: 44).background(.primary, in: .rect(cornerRadius: 13)) } else { Face(file: f, name: n, colour: .orange, size: 44, square: true) } }
                                .overlay(alignment: .topTrailing) { if c > 0 { Text("\(c)").font(.caption2.bold()).foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18).background(accent, in: .capsule).overlay(Capsule().stroke(Color(.systemBackground), lineWidth: 2)).offset(x: 6, y: -5) } }
                            Text(n).font(.caption2.weight(n == "All" ? .bold : .medium)).lineLimit(1).foregroundStyle(.primary.opacity(n == "All" ? 1 : 0.65))
                        }
                        .dynamicTypeSize(...DynamicTypeSize.xLarge).frame(width: 62)
                    }
                    Spacer(minLength: 0)
                    Face(file: "small-hours", name: "Jules", colour: .blue, size: 40, online: true).padding(.top, 2)
                }
                .padding(.leading, 6).padding(.trailing, 16).padding(.top, 4).padding(.bottom, 4)
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .modifier(Floor())
            .searchable(text: $search, prompt: "Search")
            .toolbar { DefaultToolbarItem(kind: .search, placement: .bottomBar); ToolbarSpacer(.fixed, placement: .bottomBar); ToolbarItem(placement: .bottomBar) { Button("New chat", systemImage: "square.and.pencil") {}.tint(.primary) } }
        }
    }
    private var invite: some View {
        HStack(spacing: 12) {
            Face(file: "night-ferry", name: "", colour: .brown, size: 40)
            VStack(alignment: .leading, spacing: 0) { Text("category-theory-café").font(.subheadline.weight(.semibold)).lineLimit(1); Text("Nadia invited you").font(.footnote).foregroundStyle(.primary.opacity(0.65)) }
            Spacer(minLength: 0); Image(systemName: "xmark").font(.footnote.bold()).frame(width: 36, height: 36).background(.primary.opacity(0.08), in: .circle); Text("Join").font(.subheadline.weight(.semibold)).foregroundStyle(.white).padding(.horizontal, 16).frame(height: 36).background(accent, in: .capsule)
        }
        .small().padding(10).background(accent.opacity(0.08), in: .rect(cornerRadius: 20)).padding(.vertical, 6)
    }
    private func head(_ t: String) -> some View { Text(t).font(.footnote.weight(.semibold)).foregroundStyle(.primary.opacity(0.6)).padding(.top, 10).padding(.bottom, 2) }
    private func row(_ file: String?, _ name: String, _ c: Color, _ text: String, _ time: String, who: String? = nil, unread: Int = 0, mention: Bool = false, online: Bool = false, typing: Bool = false, photo: String? = nil, mine: String? = nil, draft: Bool = false) -> some View {
        HStack(spacing: 12) {
            Face(file: file, name: name, colour: c, online: online)
            VStack(alignment: .leading, spacing: 2) {
                HStack { Text(name).font(.system(size: scaled(16), weight: unread > 0 ? .bold : .medium)); Spacer(); Text(time).font(.footnote.weight(.medium)).small().fixedSize().monospacedDigit().foregroundStyle(unread > 0 ? accent : .primary.opacity(0.55)) }
                HStack(spacing: 5) {
                    if let mine { Image(systemName: mine).font(.caption2.bold()).small().foregroundStyle(accent) }
                    if let photo { art(photo).resizable().scaledToFill().frame(width: 18, height: 18).clipShape(.rect(cornerRadius: 4)) }
                    Text("\(Text(who.map { $0 + ": " } ?? "").fontWeight(.medium))\(text)").lineLimit(1).foregroundStyle(typing ? AnyShapeStyle(accent) : draft ? AnyShapeStyle(.red) : AnyShapeStyle(.primary.opacity(unread > 0 ? 0.85 : 0.6)))
                    Spacer(minLength: 4)
                    if unread > 0 { Text(mention ? "@ \(unread)" : "\(unread)").small().fixedSize().font(.caption.bold()).foregroundStyle(mention ? .white : .primary).padding(.horizontal, mention ? 8 : 6).frame(minWidth: 20, minHeight: 20).background(mention ? accent : .primary.opacity(0.1), in: .capsule) }
                }
                .font(.system(size: scaled(14.5)))
            }
        }
        .lineLimit(1).padding(.vertical, 6).frame(minHeight: 64)
    }
}

struct ChatRoom: View {
    @Environment(\.colorScheme) private var scheme
    var menu = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 4) {
                    theirs("undergrowth", "kai", "You take two boxes, then you decide twice, once as each of the simulations.", first: true, last: false); theirs("undergrowth", nil, "Which one of those times you’re the simulation is the whole problem", first: false, last: true, replies: 4, time: "09:12")
                    mine("Honest answer: causal and evidential decision theory come apart exactly here, and neither is obviously wrong.", "09:40", quote: nil)
                    divider
                    theirs("violet-hour", "mira", "coward’s answer 😄", first: true, last: true, quote: ("You", "Honest answer: causal and evidential…"), react: ["😄 2"], time: "09:41")
                    mine("Fine. One box. I’d rather be rich than right.", "09:43 · Seen by 6", quote: nil, react: ["🤝 1", "📦 3"])
                    theirs("cradle", "tobi", "next week: the sleeping beauty problem. come with a number between ⅓ and ½ and be ready to defend it @Jules", first: true, last: true, me: true, time: "09:58")
                    HStack(spacing: 8) { Face(file: "violet-hour", name: "", colour: .purple, size: 20).frame(width: 30); Text("mira is typing").font(.caption.weight(.medium)).foregroundStyle(.primary.opacity(0.6)); Spacer() }.padding(.top, 8).padding(.bottom, 12)
                }
                .padding(.horizontal, 16).blur(radius: menu ? 6 : 0)
            }
            .defaultScrollAnchor(.bottom)
            .toolbarBackground(Color(.systemBackground), for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { HStack(spacing: 4) { Image(systemName: "chevron.backward").fontWeight(.semibold); Text("6").font(.subheadline.weight(.semibold)).foregroundStyle(accent) }.fixedSize().padding(.leading, 8).padding(.trailing, 4) }
                ToolbarItem(placement: .topBarLeading) { HStack(spacing: 8) { Face(file: "undergrowth", name: "", colour: .green, size: 32); VStack(alignment: .leading, spacing: 0) { Text("paradoxes").font(.subheadline.weight(.semibold)); Text("3 of 10 here now").font(.caption).foregroundStyle(.primary.opacity(0.65)) } }.fixedSize().padding(.trailing, 10) }
                ToolbarItem(placement: .topBarTrailing) { Button("Search", systemImage: "magnifyingglass") {} }
            }
            .tint(.primary)
            .safeAreaBar(edge: .bottom) {
                HStack(spacing: 8) {
                    Image(systemName: "plus").font(.system(size: 20, weight: .medium)).frame(width: 44, height: 44).glassEffect(.regular, in: .circle)
                    HStack { Text("Message paradoxes").lineLimit(1).small().foregroundStyle(.primary.opacity(0.5)); Spacer(); Image(systemName: "face.smiling").font(.system(size: 20)).foregroundStyle((scheme == .dark ? Color.white : .black).opacity(0.7))
                            // The system swaps this symbol for a filled one in dark: drawn as in light, it is one symbol.
                            .environment(\.colorScheme, .light) }.padding(.horizontal, 14).frame(height: 44).glassEffect(.regular, in: .capsule)
                    Image(systemName: "mic.fill").font(.system(size: 17, weight: .medium)).frame(width: 44, height: 44).glassEffect(.regular, in: .circle)
                }
                .padding(.horizontal, 16).padding(.bottom, 4)
            }
            .overlay(alignment: .top) { LinearGradient(colors: [Color(.systemBackground), Color(.systemBackground).opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 16).allowsHitTesting(false) }
            .overlay { if menu { Color(.systemBackground).opacity(0.55).ignoresSafeArea(); held } }
        }
    }
    private var divider: some View { HStack(spacing: 8) { Rectangle().fill(accent.opacity(0.5)).frame(height: 1); Text("New").font(.caption.bold()).foregroundStyle(accent); Rectangle().fill(accent.opacity(0.5)).frame(height: 1) }.padding(.vertical, 8) }
    private func bubble(_ t: String, mine: Bool, quote: (String, String)?, me: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let quote { HStack(spacing: 8) { Capsule().fill(accent).frame(width: 3); VStack(alignment: .leading, spacing: 1) { Text(quote.0).font(.caption.bold()).foregroundStyle(accent); Text(quote.1).font(.footnote).foregroundStyle(.primary.opacity(0.7)).lineLimit(1) } }.fixedSize(horizontal: false, vertical: true) }
            Text(LocalizedStringKey(t.replacingOccurrences(of: "@Jules", with: "**@Jules**"))).font(.system(size: scaled(16.5)))
        }
        .foregroundStyle(mine ? Color(.systemBackground) : .primary).padding(.horizontal, 13).padding(.vertical, 9)
        .background(mine ? AnyShapeStyle(.primary) : me ? AnyShapeStyle(accent.opacity(scheme == .dark ? 0.4 : 0.16)) : AnyShapeStyle(Color(.secondarySystemBackground)), in: .rect(cornerRadius: 19))
    }
    private func pills(_ r: [String]) -> some View { HStack(spacing: 4) { ForEach(r, id: \.self) { Text($0).font(.footnote.weight(.medium)).small().padding(.horizontal, 9).frame(height: 28).background(Color(.systemBackground), in: .capsule).overlay(Capsule().stroke(.primary.opacity(0.12))) } }.offset(y: -6).padding(.bottom, -4) }
    private func theirs(_ f: String, _ who: String?, _ t: String, first: Bool, last: Bool, quote: (String, String)? = nil, react: [String] = [], replies: Int = 0, me: Bool = false, time: String? = nil) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            Group { if last { Face(file: f, name: "", colour: .blue, size: 30) } else { Color.clear.frame(width: 30, height: 30) } }.padding(.bottom, (react.isEmpty && replies == 0 ? 0 : 26) + (time == nil ? 0 : 17))
            VStack(alignment: .leading, spacing: 3) {
                if let who { Text(who).font(.caption.weight(.semibold)).foregroundStyle(who == "mira" ? .purple : who == "tobi" ? .pink : .teal).padding(.leading, 13) }
                bubble(t, mine: false, quote: quote, me: me)
                if !react.isEmpty { pills(react).padding(.leading, 8) }
                if replies > 0 { HStack(spacing: 6) { HStack(spacing: -6) { ForEach(["violet-hour", "cradle"], id: \.self) { Face(file: $0, name: "", colour: .blue, size: 20) } }; Text("\(replies) replies").font(.footnote.weight(.semibold)).foregroundStyle(accent); Text("fern, 2 min").font(.footnote).foregroundStyle(.primary.opacity(0.6)); Image(systemName: "chevron.right").font(.caption2.bold()).foregroundStyle(.primary.opacity(0.4)) }.lineLimit(1).small().padding(.leading, 8).frame(minHeight: 26) }
                if let time { Text(time).font(.caption2.weight(.medium)).small().monospacedDigit().foregroundStyle(.primary.opacity(0.6)).padding(.leading, 13) }
            }
            Spacer(minLength: 44)
        }
        .padding(.top, first ? 8 : 0)
    }
    private func mine(_ t: String, _ time: String?, quote: (String, String)?, react: [String] = []) -> some View {
        VStack(alignment: .trailing, spacing: 3) { bubble(t, mine: true, quote: quote); if !react.isEmpty { pills(react).padding(.trailing, 8) }; if let time { Text(time).font(.caption2.weight(.medium)).small().monospacedDigit().foregroundStyle(.primary.opacity(0.6)).padding(.trailing, 6) } }.padding(.leading, 60).frame(maxWidth: .infinity, alignment: .trailing).padding(.top, 8)
    }
    private var solid: Color { Color(.secondarySystemGroupedBackground).opacity(0.92) }
    /// A message held: it stays put, faces above, what to do below.
    private var held: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 2) { ForEach(["👍", "😄", "🤝", "📦", "❤️", "😮"], id: \.self) { Text($0).font(.system(size: 28)).frame(width: 46, height: 48) }; Image(systemName: "plus").font(.body.weight(.semibold)).frame(width: 40, height: 40).background(.primary.opacity(0.08), in: .circle) }.padding(.horizontal, 8).padding(.vertical, 4).glassEffect(.regular.tint(solid), in: .capsule).overlay(Capsule().strokeBorder(.primary.opacity(0.1), lineWidth: 0.5)).shadow(color: .black.opacity(0.12), radius: 12, y: 4)
            bubble("next week: the sleeping beauty problem. come with a number between ⅓ and ½ and be ready to defend it @Jules", mine: false, quote: nil, me: true).background(Color(.systemBackground), in: .rect(cornerRadius: 19)).frame(maxWidth: 300, alignment: .leading)
            VStack(spacing: 0) {
                HStack(spacing: 0) { ForEach([("arrowshape.turn.up.left", "Reply"), ("bubble.left.and.text.bubble.right", "Thread"), ("doc.on.doc", "Copy")], id: \.1) { s, n in VStack(spacing: 5) { Image(systemName: s).font(.title3).frame(height: 24); Text(n).font(.caption.weight(.medium)) }.frame(maxWidth: .infinity).frame(height: 62) } }
                Divider().padding(.horizontal, 14)
                ForEach([("arrowshape.turn.up.right", "Forward"), ("pin", "Pin"), ("link", "Copy link"), ("ellipsis", "More")], id: \.1) { s, n in HStack(spacing: 14) { Image(systemName: s).frame(width: 24); Text(n); Spacer() }.padding(.horizontal, 18).frame(height: 44) }
            }
            .padding(.vertical, 6).frame(width: 250).glassEffect(.regular.tint(solid), in: .rect(cornerRadius: 26))
        }
        .padding(.leading, 16).padding(.top, 60).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}
