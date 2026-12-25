import SwiftUI

/// A picture, or initials on a colour made from the ID, the same on the web.
public struct Avatar: View {
    let name: String, id: String, picture: URL?, size: CGFloat
    public init(name: String, id: String, picture: URL? = nil, size: CGFloat = 44) { self.name = name; self.id = id; self.picture = picture; self.size = size }

    public var body: some View {
        AsyncImage(url: picture) { $0.resizable().scaledToFill() } placeholder: {
            let ground = Self.colour(id)
            Group {
                // A phone number has no initials: the same figure Contacts draws.
                if Self.initials(name).isEmpty { Image(systemName: "person.fill") } else { Text(Self.initials(name)) }
            }
            .font(.system(size: size * 0.4, weight: .semibold)).foregroundStyle(Color(ground.ink)).frame(width: size, height: size).background(Color(ground))
        }
        .frame(width: size, height: size).clipShape(.circle).accessibilityHidden(true)
    }

    private nonisolated static let colours: [UInt32] = [0xC2410CFF, 0xA16207FF, 0x15803DFF, 0x0F766EFF, 0x0369A1FF, 0x4F46E5FF, 0x9333EAFF, 0xBE185DFF]
    /// FNV-1a over the ID's bytes; `web/avatar.ts` is the same function.
    public nonisolated static func colour(_ id: String) -> RGBA { RGBA(colours[Int(id.utf8.reduce(UInt32(2_166_136_261)) { ($0 ^ UInt32($1)) &* 16_777_619 } % 8)]) }
    nonisolated static func initials(_ name: String) -> String {
        String(name.split { $0 == " " || $0 == "." || $0 == "_" }.filter { $0.first?.isLetter == true }.prefix(2).compactMap(\.first)).uppercased()
    }
}

/// An aza account, the same card in every app and in the aza app: the picture, the name and the handle, beside the aza mark
/// pressed into the card. Hold it to copy the account's ID. Signed out, asking and signed in are one height: nothing under
/// it ever moves.
public struct AccountChip<Trailing: View>: View {
    let name: String, handle: String?, identity: String?, face: Face, note: String?, trailing: Trailing
    @Environment(\.dynamicTypeSize) private var textSize
    enum Face { case image(Image?), file(URL?), sample, mark }

    /// - Parameters:
    ///   - identity: The account's ID as hex. Its first 16 characters are shown in groups of four.
    ///   - picture: Nil shows the name's initials on the app's colour.
    ///   - trailing: Anything after the text, such as a chevron.
    public init(name: String, handle: String? = nil, identity: String?, picture: Image?, interactive: Bool = false, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.name = name; self.handle = handle; self.identity = identity; face = .image(picture); note = nil; self.trailing = trailing()
    }
    init(_ p: Profile, @ViewBuilder trailing: () -> Trailing) {
        name = p.name; handle = p.handle; identity = p.identity; face = p.isSample ? .sample : Account.shared.picture.map { .image(Image(decorative: $0, scale: 1)) } ?? .file(p.picture); note = nil; self.trailing = trailing()
    }
    init(asks title: String, _ note: String, @ViewBuilder trailing: () -> Trailing) { name = title; handle = nil; identity = nil; face = .mark; self.note = note; self.trailing = trailing() }

    public var body: some View {
        HStack(spacing: 14) {
            picture.frame(width: 56, height: 56).clipShape(.circle).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(name).font(.system(.title3, weight: .bold)).foregroundStyle(Color.ink).lineLimit(textSize.isAccessibilitySize ? 2 : 1)
                // The ID only where there's no handle to know it by.
                if let line = note ?? handle ?? identity.map({ shortID($0) }) { Text(line).lineLimit(textSize.isAccessibilitySize ? 3 : 1).minimumScaleFactor(0.75) }
            }
            .type(.detail).foregroundStyle(Color.quiet).contentTransition(.opacity)
            Spacer(minLength: 8)
            trailing
        }
        .padding(12).padding(.trailing, 4).frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
        .background(alignment: .trailing) { EngravedMark().frame(width: 104, height: 104).padding(.trailing, 28) }
        .background(Color.card).clipShape(shape).contentShape(shape)
        .contextMenu { if let identity { Button("Copy account ID", systemImage: "square.on.square") { Clipboard.copy(identity) } } }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Measure.card, style: .continuous) }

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
    let name: String, url: URL?, sample: Bool, size: CGFloat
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
                    Group { if initials.isEmpty { Image(systemName: "person.fill") } else { Text(initials) } }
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
    private var step: SettingsStep?
    public init() {}
    init(step: SettingsStep) { self.step = step }

    public var body: some View {
        Group {
            switch account.state {
            case .signedIn(let profile):
                let card = AccountChip(profile) { HStack(spacing: 10) { if profile.isSample { PreviewLabel() }; Onward() } }
                Group { if let step { NavigationLink(value: step) { card } } else { NavigationLink { AccountPage() } label: { card } } }.accessibilityIdentifier("account")
            case .revoked(let was): signIn("Sign in again", "\(was.name) was signed out in the aza app")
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
            Button(action: ask) { AccountChip(asks: title, state) { ZStack(alignment: .trailing) { if account.asking { Working() } else { Onward().transition(.opacity) } } } }.accessibilityIdentifier("signIn")
        }
    }
}

/// A card that is one button: it darkens as rows do.
public struct CardPress: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label.overlay { RoundedRectangle(cornerRadius: Measure.card, style: .continuous).fill(Color.pressed).opacity(configuration.isPressed ? 1 : 0).allowsHitTesting(false) }
            .animation(configuration.isPressed ? nil : Motion.quick.animation, value: configuration.isPressed)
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

enum Clipboard {
    static func copy(_ text: String) {
        #if os(macOS)
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
        #else
        UIPasteboard.general.string = text
        #endif
    }
}

/// Top right of the app's first screen, in every app: the way to the settings, which grow out of it. Signed in it's your
/// picture; signed out a figure in ink. Never the app's colour: it's yours, not the app's.
public struct ProfileButton: View {
    @Environment(Account.self) private var account
    @Environment(\.azaDoor) private var door
    /// Its own: an app with tabs has one on each, and the page grows out of the one he tapped.
    @State private var id = UUID().uuidString
    @MainActor static var tapped = ""
    let size: CGFloat, action: () -> Void
    public init(size: CGFloat = 44, action: @escaping () -> Void) { self.size = size; self.action = action }

    public var body: some View {
        let button = Button { Self.tapped = id; action() } label: {
            Group {
                if let p = account.profile { AccountPicture(name: p.name, url: p.picture, sample: p.isSample, size: size) } else {
                    Image(systemName: "person.fill").font(.system(size: size * 0.42, weight: .medium)).foregroundStyle(Color.ink).frame(width: size, height: size).glassEffect(.regular.interactive(), in: .circle)
                }
            }
            .frame(width: size, height: size).contentShape(.circle).transition(.appear)
        }
        .buttonStyle(.plain).motion(.quick, value: account.profile)
        .accessibilityLabel("Settings").accessibilityIdentifier("profile")
        #if os(iOS)
        // The page grows out of a plain circle behind the picture, which stays: stretched, a face is a coloured cloud.
        if let door { button.background { Circle().fill(Color.card).matchedTransitionSource(id: id, in: door) { $0.clipShape(.rect(cornerRadius: size / 2)) } } } else { button }
        #else
        button
        #endif
    }
}

/// His picture where every app has it: at the end of the first page's bar, one circle, without the bar's own glass.
public struct ProfileItem: ToolbarContent {
    let action: () -> Void
    public init(action: @escaping () -> Void) { self.action = action }
    public var body: some ToolbarContent { ToolbarItem(placement: .primaryAction) { ProfileButton(action: action) }.sharedBackgroundVisibility(.hidden) }
}

public extension View {
    /// The first page's name, large and level with his picture, shrinking into the bar as the page scrolls.
    func firstPage(_ title: String) -> some View {
        navigationTitle(title)
            #if os(iOS)
            .toolbarTitleDisplayMode(.inlineLarge)
            #endif
    }

    /// The settings, growing out of the profile button and going back into it, at the finger's speed.
    func settings(_ shown: Binding<Bool>, @ViewBuilder _ page: @escaping () -> some View) -> some View { modifier(SettingsSheet(shown: shown, page: page)) }
}

private struct SettingsSheet<Page: View>: ViewModifier {
    @Binding var shown: Bool
    let page: () -> Page
    @Environment(\.azaDoor) private var door
    func body(content: Content) -> some View {
        content.sheet(isPresented: $shown) {
            #if os(iOS)
            if let door { page().navigationTransition(.zoom(sourceID: ProfileButton.tapped, in: door)) } else { page() }
            #else
            page().frame(minWidth: 480, idealWidth: 860, minHeight: 480, idealHeight: 640)
            #endif
        }
    }
}

#if DEBUG
/// The account's card in every state it has, for looking at them together.
public struct AccountStates: View {
    public init() {}
    public var body: some View {
        let mira = Profile(name: "Mira Osei", handle: "mira.example", identity: "9557a8a81f0c44d2b7e19a3c5d6e7f80")
        VStack(spacing: Space.x8) {
            AccountChip(asks: "Sign in with aza", "Not signed in") { Onward() }
            AccountChip(asks: "Sign in with aza", "Waiting for the aza app") { Working() }
            AccountChip(asks: "Sign in again", "Mira Osei was signed out in the aza app") { Onward() }
            AccountChip(mira) { Onward() }
            AccountChip(Profile(name: "Mira Osei", identity: mira.identity)) { Onward() }
            AccountChip(Profile(name: "Bartholomew Featherstonehaugh-Cholmondeley", handle: "bartholomew.featherstonehaugh.example", identity: mira.identity)) { Onward() }
            AccountChip(.sample) { HStack(spacing: 10) { PreviewLabel(); Onward() } }
        }
    }
}
#endif
