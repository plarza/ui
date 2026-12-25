import SwiftUI

/// An aza account, the same card in every app and in the aza app: the picture, the name and the handle, beside the aza mark
/// pressed into the card. Hold it to copy the account's ID. Signed out, asking and signed in are one height: nothing under
/// it ever moves.
public struct AccountChip<Trailing: View>: View {
    let name: String, handle: String?, identity: String?, face: Face, note: String?, trailing: Trailing
    enum Face { case image(Image?), file(URL?), sample, mark }

    /// - Parameters:
    ///   - named: False when `name` only stands where one would, "Add your name" say: the face is the @ mark, never initials.
    ///   - identity: The account's ID as hex, to be copied. It isn't shown: that's for the Account page, and for an approval.
    ///   - picture: Nil shows the name's initials on the app's colour.
    ///   - trailing: Anything after the text, such as a chevron.
    public init(name: String, named: Bool = true, handle: String? = nil, identity: String?, picture: Image?, interactive: Bool = false, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.name = name; self.handle = handle; self.identity = identity; face = named || picture != nil ? .image(picture) : .mark; note = nil; self.trailing = trailing()
    }
    init(_ p: Profile, @ViewBuilder trailing: () -> Trailing) {
        name = p.name; handle = p.handle; identity = p.identity; face = p.isSample ? .sample : Account.shared.picture.map { .image(Image(decorative: $0, scale: 1)) } ?? (p.named || p.picture != nil ? .file(p.picture) : .mark); note = nil; self.trailing = trailing()
    }
    init(asks title: String, _ note: String, @ViewBuilder trailing: () -> Trailing) { name = title; handle = nil; identity = nil; face = .mark; self.note = note; self.trailing = trailing() }

    public var body: some View {
        PersonCard(name: name, line: note ?? handle) { picture } end: { trailing }
            .contextMenu { if let identity { Button("Copy account ID", systemImage: "square.on.square") { Clipboard.copy(identity) } } }
    }

    @ViewBuilder private var picture: some View {
        switch face {
        case .image(let image?): image.resizable().scaledToFill()
        case .file(let url): AccountPicture(name: name, url: url, sample: false, size: 56)
        case .image(nil): AccountPicture(name: name, url: nil, sample: false, size: 56)
        case .sample: AccountPicture(name: name, url: nil, sample: true, size: 56)
        case .mark: AzaLogo().fill(Color.ink, style: FillStyle(eoFill: true)).frame(width: 30, height: 30).frame(width: 56, height: 56).background(Color.raised)
        }
    }
}

/// Pictures from this device, decoded once and there in the first frame.
@MainActor enum Pictures {
    private static let kept = NSCache<NSURL, CGImage>()
    static func image(_ url: URL?) -> Image? {
        guard let url, url.isFileURL else { return nil }
        if let have = kept.object(forKey: url as NSURL) { return Image(decorative: have, scale: 1) }
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 256, kCGImageSourceShouldCacheImmediately: true] as CFDictionary) else { return nil }
        kept.setObject(image, forKey: url as NSURL)
        return Image(decorative: image, scale: 1)
    }
}

/// The first 16 characters of an ID, in groups of four: `9557 a8a8 b00e d7ed`.
public func shortID(_ id: String) -> String { Profile(name: "", identity: id).shortID ?? id }

/// An account's ID, large and in four groups, to be held against another screen: in the aza app before an answer, and on
/// the Mac when a sign-in comes back. At the largest text sizes the groups stand two by two.
public struct AccountID: View {
    let identity: String
    @Environment(\.dynamicTypeSize) private var textSize
    /// - Parameter identity: the account's ID as hex.
    public init(_ identity: String) { self.identity = identity }

    private var groups: [String] { shortID(identity).split(separator: " ").map(String.init) }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Account ID").font(.footnote).foregroundStyle(.primary.opacity(0.6))
            if textSize.isAccessibilitySize { row(groups.prefix(2)); row(groups.dropFirst(2)) } else { row(groups[...]) }
        }
        .padding(16)
        .background(Color.card, in: .rect(cornerRadius: Measure.card, style: .continuous))
        .contextMenu { Button("Copy", systemImage: "square.on.square") { Clipboard.copy(identity) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Account ID " + groups.map { $0.map(String.init).joined(separator: " ") }.joined(separator: ", "))
        .accessibilityIdentifier("signIn.id")
    }

    private func row(_ part: ArraySlice<String>) -> some View {
        HStack(spacing: 0) {
            ForEach(part.indices, id: \.self) { i in
                if i > part.startIndex { Spacer(minLength: 8) }
                Text(part[i]).sized(20, .semibold, .monospaced).lineLimit(1).minimumScaleFactor(0.5)
            }
        }
    }

}

/// An account's picture; without one, the name's initials on the app's colour. The sample account is a grey person, so
/// it never passes for a real one.
struct AccountPicture: View {
    let name: String
    var named = true
    let url: URL?, sample: Bool, size: CGFloat
    @Environment(\.accent) private var accent
    @Environment(\.onAccent) private var onAccent

    var body: some View {
        Group {
            if sample {
                Image(systemName: "person.fill").font(.system(size: size * 0.45, weight: .semibold)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity).background(Circle().fill(.quaternary))
            } else {
                if let image = Account.shared.picture.map({ Image(decorative: $0, scale: 1) }) ?? Pictures.image(url) { image.resizable().scaledToFill() } else {
                    let initials = Avatar.initials(name)
                    Group { if !named { AzaLogo().fill(.foreground, style: FillStyle(eoFill: true)).frame(width: size * 0.5, height: size * 0.5) } else if initials.isEmpty { Image(systemName: "person.fill") } else { Text(initials) } }
                        .font(.system(size: size * 0.4, weight: .semibold)).foregroundStyle(onAccent)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Circle().fill(accent))
                }
            }
        }
        .frame(width: size, height: size).clipShape(.circle).accessibilityHidden(true)
    }
}

/// The first card of the settings. Signed in, it opens the account's page; signed out, it signs in.
public struct AccountRow: View {
    @Environment(Account.self) private var account
    @Environment(\.settingsGo) private var go
    private var step: SettingsStep?
    public init() {}
    init(step: SettingsStep) { self.step = step }

    public var body: some View {
        Group {
            switch account.state {
            case .signedIn(let profile):
                let card = AccountChip(profile) { HStack(spacing: 10) { if profile.isSample { PreviewLabel() }; Onward() } }
                Group { if let step { Button { go(step) } label: { card } } else { NavigationLink { AccountPage() } label: { card } } }.accessibilityIdentifier("account")
            case .revoked: signIn("Sign in again", "Signed out in the aza app")
            default: signIn("Sign in with aza", account.asking ? "Waiting for the aza app" : "Not signed in")
            }
        }
        .buttonStyle(CardPress())
        .motion(.quick, value: account.state)
        .onChange(of: account.profile != nil) { if account.profile != nil { Haptic.done.play() } }
        .signInProblems()
    }

    private func signIn(_ title: String, _ state: String) -> some View {
        AsksAza { ask in
            Button(action: ask) { AccountChip(asks: title, state) { Onward().opacity(account.asking ? 0 : 1) } }.accessibilityIdentifier("signIn")
        }
    }
}

/// Marks the sample account, so it never passes for a real one.
struct PreviewLabel: View {
    var body: some View {
        Text("Preview").font(.footnote.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 4)
            .background(Capsule().fill(.quaternary)).foregroundStyle(.secondary).accessibilityIdentifier("preview")
    }
}

/// Who you're signed in as. Signing out is the last row of the settings, in every app.
struct AccountPage: View {
    @Environment(Account.self) private var account
    @Environment(\.azaApp) private var app
    @Environment(\.openURL) private var openURL
    @Environment(\.settingsGround) private var ground
    @State private var copied = false

    var body: some View {
        ScrollView {
            VStack(spacing: Space.x32) {
                if let p = account.profile {
                    AccountChip(p) { if p.isSample { PreviewLabel() } }
                    if let id = p.identity {
                        Card {
                            Button { Clipboard.copy(id); Haptic.done.play(); copied = true; Task { try? await Task.sleep(for: .seconds(1)); copied = false } } label: {
                                Row("Account ID", detail: shortID(id)) { Image(systemName: copied ? "checkmark" : "square.on.square").contentTransition(.symbolEffect(.replace)).foregroundStyle(copied ? Color.good : .quiet) }
                            }
                            .accessibilityHint("Copies the whole ID")
                            #if os(iOS)
                            Button { openURL(URL(string: "aza:app/\(app.appID ?? "")")!) } label: { Row("Devices and apps", detail: "Where you’re signed in, in the aza app") { Image(systemName: "arrow.up.forward").font(.system(.footnote, weight: .semibold)).foregroundStyle(Color.faint) } }
                                .accessibilityIdentifier("openAza")
                            #endif
                        }
                        .buttonStyle(PressStyle())
                    }
                }
            }
            .padding(.horizontal, Measure.edge).padding(.top, Space.x8).frame(maxWidth: Measure.page).frame(maxWidth: .infinity)
        }
        .background(ground.ignoresSafeArea())
        .navigationTitle("Account")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// Top right of the app's first screen, in every app: the way to the settings, which grow out of it. Signed in it's your
/// picture; signed out a figure in ink. Never the app's colour: it's yours, not the app's.
public struct ProfileButton: View {
    @Environment(Account.self) private var account
    @Environment(\.accent) private var accent
    @Environment(\.onAccent) private var onAccent
    /// Its own: an app with tabs has one on each, and the page grows out of the one he tapped.
    @State private var id = UUID().uuidString
    let size: CGFloat, action: () -> Void
    public init(size: CGFloat = 44, action: @escaping () -> Void) { self.size = size; self.action = action }

    public var body: some View {
        let button = Button { Door.tapped = id; action() } label: {
            Group {
                if let p = account.profile { AccountPicture(name: p.name, named: p.named, url: p.picture, sample: p.isSample, size: size) } else {
                    Image(systemName: "person.fill").font(.system(size: size * 0.42, weight: .medium)).foregroundStyle(Color.ink).frame(width: size, height: size).glassEffect(.regular.interactive(), in: .circle)
                }
            }
            .frame(width: size, height: size).contentShape(.circle).transition(.appear)
        }
        .buttonStyle(.plain).motion(.quick, value: account.profile)
        .accessibilityLabel("Settings").accessibilityIdentifier("profile")
        #if os(iOS)
        button.doorway(id, face)
        #else
        button
        #endif
    }

    #if os(iOS)
    /// As it is in the card on its way: solid, glass has nothing to lie on there.
    private var face: some View {
        Group {
            if let p = account.profile { AccountPicture(name: p.name, named: p.named, url: p.picture, sample: p.isSample, size: size) } else {
                Image(systemName: "person.fill").font(.system(size: size * 0.42, weight: .medium)).foregroundStyle(Color.ink).frame(width: size, height: size).background(Color.raised, in: .circle)
            }
        }
        .frame(width: size, height: size).environment(\.accent, accent).environment(\.onAccent, onAccent)
    }
    #endif
}

/// His picture where every app has it: at the end of the first page's bar, one circle, without the bar's own glass.
public struct ProfileItem: ToolbarContent {
    let action: () -> Void
    public init(action: @escaping () -> Void) { self.action = action }
    public var body: some ToolbarContent { ToolbarItem(placement: .primaryAction) { ProfileButton(action: action) }.sharedBackgroundVisibility(.hidden) }
}

/// The account's card in every state it has, for looking at them together.
public struct AccountStates: View {
    public init() {}
    public var body: some View {
        let mira = Profile(name: "Mira Osei", handle: "mira.example", identity: "9557a8a81f0c44d2b7e19a3c5d6e7f80")
        VStack(spacing: Space.x8) {
            AccountChip(asks: "Sign in with aza", "Not signed in") { Onward() }
            AccountChip(asks: "Sign in with aza", "Waiting for the aza app") { Onward().opacity(0) }
            AccountChip(asks: "Sign in again", "Signed out in the aza app") { Onward() }
            AccountChip(mira) { Onward() }
            AccountChip(Profile(name: "Mira Osei", identity: mira.identity)) { Onward() }
            AccountChip(Profile(name: "Bartholomew Featherstonehaugh-Cholmondeley", handle: "bartholomew.featherstonehaugh.example", identity: mira.identity)) { Onward() }
            AccountChip(.sample) { HStack(spacing: 10) { PreviewLabel(); Onward() } }
        }
    }
}
