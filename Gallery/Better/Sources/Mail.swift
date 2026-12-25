import SwiftUI

private let blue = Color(red: 0.23, green: 0.36, blue: 0.99)
private struct Person { let name: String, colour: Color; var initials: String { String(name.split(separator: " ").prefix(2).compactMap(\.first)) } }
private let priya = Person(name: "Priya Raman", colour: .teal), marcus = Person(name: "Marcus Webb", colour: .green), qantas = Person(name: "Qantas", colour: .pink), bank = Person(name: "Harbour Bank", colour: .indigo), lena = Person(name: "Lena Fischer", colour: .red), sam = Person(name: "Sam Okafor", colour: .cyan)

private struct Tile: View {
    let p: Person; var size: CGFloat = 40
    var body: some View { Text(p.initials).font(.system(size: size * 0.36, weight: .semibold, design: .rounded)).foregroundStyle(p.colour.mix(with: .primary, by: 0.35)).frame(width: size, height: size).background(p.colour.opacity(0.16), in: .rect(cornerRadius: size * 0.26)) }
}
private struct File: View {
    let kind: String, name: String, size: String
    var body: some View {
        HStack(spacing: 7) {
            Text(kind).font(.system(size: 9, weight: .heavy, design: .rounded)).foregroundStyle(.white).frame(width: 26, height: 20).background(kind == "PDF" ? Color.red : .purple, in: .rect(cornerRadius: 5))
            Text(name).font(.footnote.weight(.medium)).lineLimit(1).fixedSize()
        }
        .padding(.leading, 6).padding(.trailing, 10).frame(height: 32).background(.primary.opacity(0.055), in: .rect(cornerRadius: 10))
    }
}

struct MailInbox: View {
    @State private var search = ""
    var body: some View {
        NavigationStack {
            List {
                Section { row(bank, "Harbour Bank", "Your sign-in code", "482 913 is your code. It ends in ten minutes.", "11:58", unread: true, code: "482 913")
                    row(priya, "Priya Raman", "Brand refresh: round two", "The second round is attached: the wordmark with the tighter counter, and the two palettes we talked about on Thursday. I think the warm one wins", "11:43", unread: true, starred: true, files: [("PDF", "Wordmark", "2.4 MB"), ("PNG", "Palettes", "820 KB")], tag: "Work")
                    row(marcus, "Marcus Webb", "Lease for Harbour St, signed copy", "Attached is the countersigned lease. Keys are with the agent from Monday 9am.", "11:07", unread: true, files: [("PDF", "Harbour St lease signed", "1.1 MB")]) } header: { head("Today", "3 unread") }
                Section { row(sam, "Sam, me", "Launch checklist", "You: I’ll do the press list in the morning.", "Thu", count: 4, mine: true, tag: "Work")
                    row(lena, "Lena Fischer", "Photos from the weekend", "Six of my favourites from Bundeena. The one on the rocks is my new lock screen.", "Thu", starred: true)
                    row(qantas, "Qantas", "Your trip to Tokyo: check in now", "Check-in is open for QF25, Sydney to Tokyo Haneda.", "Thu", tag: "Travel") } header: { head("Yesterday", nil) }
            }
            .listStyle(.plain).environment(\.defaultMinListHeaderHeight, 1).contentMargins(.top, 0, for: .scrollContent)
            .safeAreaBar(edge: .top) {
                HStack(spacing: 4) { filter("Unread", 3); filter("Starred", nil); filter("Files", nil); HStack(spacing: 4) { Text("Any time").fixedSize(); Image(systemName: "chevron.down").font(.caption2.bold()) }.font(.subheadline.weight(.medium)).foregroundStyle(.primary.opacity(0.7)).padding(.horizontal, 11).frame(height: 34); Spacer(minLength: 0) }.small().padding(.horizontal, 5)
            }
            .modifier(Floor())
            .navigationTitle("Inbox").toolbarTitleDisplayMode(.inlineLarge)
            .searchable(text: $search, prompt: "Search")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Mailboxes", systemImage: "line.3.horizontal") {}.tint(.primary) }
                ToolbarSpacer(.fixed, placement: .topBarTrailing)
                ToolbarItem(placement: .topBarTrailing) { Button("Profile", systemImage: "person.crop.circle") {}.tint(blue) }
                DefaultToolbarItem(kind: .search, placement: .bottomBar); ToolbarSpacer(.fixed, placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) { Button("Write", systemImage: "square.and.pencil") {}.tint(.primary) }
            }
        }
    }
    private func head(_ t: String, _ n: String?) -> some View { HStack { Text(t).font(.subheadline.weight(.semibold)); if let n { Text(n).font(.subheadline.weight(.medium)).foregroundStyle(blue) }; Spacer() }.foregroundStyle(.primary.opacity(0.75)).padding(.top, 12).padding(.bottom, 2).listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16)) }
    private func filter(_ t: String, _ n: Int?) -> some View { HStack(spacing: 5) { Text(t); if let n { Text("\(n)").font(.caption.weight(.bold)).foregroundStyle(blue) } }.font(.subheadline.weight(.medium)).foregroundStyle(.primary.opacity(0.7)).padding(.horizontal, 11).frame(minHeight: 34).lineLimit(1).dynamicTypeSize(...DynamicTypeSize.xxxLarge) }

    private func row(_ p: Person, _ who: String, _ subject: String, _ text: String, _ time: String, unread: Bool = false, starred: Bool = false, count: Int = 1, mine: Bool = false, files: [(String, String, String)] = [], tag: String? = nil, code: String? = nil) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Tile(p: p)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(who).font(.system(size: scaled(16), weight: unread ? .bold : .medium)).lineLimit(1)
                    if count > 1 { Text("\(count)").font(.caption.weight(.semibold)).foregroundStyle(.primary.opacity(0.6)).padding(.horizontal, 6).frame(height: 18).background(.primary.opacity(0.07), in: .capsule) }
                    Spacer(minLength: 4)
                    if starred { Image(systemName: "star.fill").font(.caption).small().foregroundStyle(.orange) }
                    Text(time).font(.footnote.weight(unread ? .semibold : .regular)).small().fixedSize().monospacedDigit().foregroundStyle(unread ? blue : .primary.opacity(0.6))
                }
                // The dot sits under the time, on the right margin: nothing hangs outside the row.
                HStack(spacing: 8) { Text(subject).font(.system(size: scaled(15), weight: unread ? .semibold : .regular)).lineLimit(1); Spacer(minLength: 0); if unread { Circle().fill(blue).frame(width: 9, height: 9) } }
                Text(text).font(.system(size: scaled(14.5))).foregroundStyle(.primary.opacity(0.6)).lineLimit(unread && code == nil ? 2 : 1)
                if let code { HStack(spacing: 8) { Text(code).font(.system(.title3, design: .rounded, weight: .bold)).monospacedDigit(); HStack(spacing: 5) { Image(systemName: "doc.on.doc").font(.caption.weight(.semibold)); Text("Copy").font(.subheadline.weight(.semibold)) }.foregroundStyle(.white).padding(.horizontal, 12).frame(height: 32).background(blue, in: .capsule) }.small().padding(.top, 6) }
                if !files.isEmpty { HStack(spacing: 6) { ForEach(files, id: \.1) { File(kind: $0.0, name: $0.1, size: $0.2) } }.small().padding(.top, 6) }
                if let tag { Text(tag).font(.caption.weight(.medium)).foregroundStyle(.primary.opacity(0.65)).padding(.horizontal, 7).frame(height: 20).background(.primary.opacity(0.06), in: .rect(cornerRadius: 6)).small().padding(.top, 4) }
            }
        }
        .padding(.vertical, 10).listRowInsets(.init(top: 0, leading: 16, bottom: 0, trailing: 16)).alignmentGuide(.listRowSeparatorLeading) { _ in 52 }
        .listRowBackground(Color.clear)
    }
}

struct MailMessage: View {
    var writing = false
    @FocusState private var focus: Bool
    @State private var text = "The warm one, definitely. Can we see it at 16 px"
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Brand refresh: round two").font(.system(size: scaled(26), weight: .bold)).tracking(-0.5)
                    HStack(spacing: 6) { ForEach(["Work"], id: \.self) { Text($0).font(.caption.weight(.medium)).foregroundStyle(.primary.opacity(0.65)).padding(.horizontal, 7).frame(height: 20).background(.primary.opacity(0.06), in: .rect(cornerRadius: 6)) } }.padding(.top, 8)
                    Divider().padding(.vertical, 14)
                    HStack(spacing: 12) { Tile(p: priya); VStack(alignment: .leading, spacing: 1) { Text("Priya Raman").font(.headline); Text("to me, Sam").font(.subheadline).foregroundStyle(.primary.opacity(0.6)) }; Spacer(); Text("11:43").font(.footnote).foregroundStyle(.primary.opacity(0.6)) }
                    Text("Hi Alex,\n\nThe second round is attached: the wordmark with the tighter counter, and the two palettes we talked about on Thursday. I think the warm one wins, but I’d love your eye on the small sizes before Friday.\n\nPriya").font(.system(size: scaled(16))).lineSpacing(6).padding(.top, 14)
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) { Color.clear.frame(height: 112).overlay { art("still-life").resizable().scaledToFill() }.clipShape(.rect(cornerRadius: 12, style: .continuous)); Text("Palettes.png").font(.footnote.weight(.semibold)); Text("820 KB").font(.caption).foregroundStyle(.secondary) }
                        VStack(alignment: .leading, spacing: 6) {
                            ZStack { RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.primary.opacity(0.055)); VStack(spacing: 6) { Text("ferry & co").font(.system(size: 22, weight: .heavy, design: .serif)); Text("PDF · 6 pages").font(.caption2.weight(.semibold)).foregroundStyle(.red) } }.frame(height: 112)
                            Text("Wordmark round two.pdf").font(.footnote.weight(.semibold)).lineLimit(1); Text("2.4 MB").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 20)
                }
                .padding(.horizontal, 16)
            }
            .scrollEdgeEffectStyle(.soft, for: .bottom)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Back", systemImage: "chevron.backward") {} }
                ToolbarItemGroup(placement: .topBarTrailing) { Button("Next", systemImage: "chevron.down") {}; Button("Star", systemImage: "star.fill") {}.tint(.orange); Button("More", systemImage: "ellipsis") {} }
            }
            .safeAreaBar(edge: .bottom) {
                if writing { composer } else {
                    HStack(spacing: 8) {
                        Image(systemName: "trash").font(.system(size: 17, weight: .semibold)).frame(width: 50, height: 50).glassEffect(.regular.interactive(), in: .circle)
                        HStack(spacing: 10) { Tile(p: priya, size: 28); Text("Reply to Priya, Sam").lineLimit(1).small().foregroundStyle(.primary.opacity(0.6)); Spacer(); Image(systemName: "arrowshape.turn.up.left.fill").small().foregroundStyle(blue) }.padding(.horizontal, 11).frame(height: 50).glassEffect(.regular.interactive(), in: .capsule)
                    }
                    .padding(.horizontal, 16).padding(.top, 8)
                    .background { VStack(spacing: 0) { LinearGradient(colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)], startPoint: .top, endPoint: .bottom).frame(height: 32).padding(.top, -32); Color(.systemBackground).ignoresSafeArea(.all, edges: .bottom) } }
                }
            }
            .tint(.primary)
        }
        .onAppear { if writing { focus = true } }
    }
    private var composer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) { Text("To").foregroundStyle(.primary.opacity(0.6)); ForEach([priya, sam], id: \.name) { p in Text(p.name).fontWeight(.medium).padding(.horizontal, 9).frame(height: 28).background(Color(.secondarySystemFill), in: .capsule) }; Spacer(); Image(systemName: "arrow.up.left.and.arrow.down.right").font(.footnote.weight(.semibold)) }.font(.subheadline)
            TextField("", text: $text, axis: .vertical).focused($focus).font(.system(size: scaled(16))).lineLimit(2...6).tint(blue)
            HStack(spacing: 22) { Image(systemName: "paperclip"); Image(systemName: "text.badge.plus"); Image(systemName: "at"); Spacer(); Image(systemName: "clock"); Image(systemName: "arrow.up").fontWeight(.bold).foregroundStyle(.white).frame(width: 36, height: 36).background(blue, in: .circle) }.font(.title3)
        }
        .padding(16).background(Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(white: 0.13, alpha: 1) : .white }), in: .rect(cornerRadius: 28)).shadow(color: .black.opacity(0.12), radius: 16, y: 4).padding(.horizontal, 8).padding(.bottom, 8)
        // The letter fades out before it, and nothing of it shows between it and the keyboard.
        .background { VStack(spacing: 0) { LinearGradient(colors: [Color(.systemBackground).opacity(0), Color(.systemBackground)], startPoint: .top, endPoint: .bottom).frame(height: 40).padding(.top, -32); Color(.systemBackground).ignoresSafeArea(.all, edges: .bottom) } }
    }
}
