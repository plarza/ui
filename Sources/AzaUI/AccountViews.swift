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

/// An aza account in one element, the same in every app and in the aza app: the picture, the name, then the handle and
/// the start of the account's ID, with the aza mark pressed into the glass behind them on the right. The ID can't be
/// faked, so it's how you tell your account from one with the same name and picture.
public struct AccountChip<Trailing: View>: View {
    let name: String, handle: String?, identity: String?, picture: Image?, url: URL?, sample: Bool, interactive: Bool, trailing: Trailing
    @Environment(\.accent) private var accent
    @Environment(\.onAccent) private var onAccent
    @Environment(\.dynamicTypeSize) private var textSize

    /// - Parameters:
    ///   - identity: The account's ID as hex. Its first 16 characters are shown in groups of four.
    ///   - picture: Nil shows the name's initials on the app's colour.
    ///   - interactive: True when it's a button or link, so it answers a press.
    ///   - trailing: Anything after the text, such as a chevron.
    public init(name: String, handle: String? = nil, identity: String?, picture: Image?, interactive: Bool = false, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.name = name; self.handle = handle; self.identity = identity; self.picture = picture; url = nil; sample = false; self.interactive = interactive; self.trailing = trailing()
    }

    init(_ p: Profile, interactive: Bool, @ViewBuilder trailing: () -> Trailing) {
        name = p.name; handle = p.handle; identity = p.identity; picture = nil; url = p.isSample ? nil : p.picture; sample = p.isSample; self.interactive = interactive; self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 12) {
            face
            VStack(alignment: .leading, spacing: 2) {
                Text(name).sized(22, .bold, .rounded).lineLimit(1)
                Group {
                // With bigger text the ID has a line of its own: it is never cut.
                if textSize > .xxLarge {
                    if let handle { Text(handle).lineLimit(1) }
                    if let identity { Text(shortID(identity)).monospaced().minimumScaleFactor(0.5) }
                } else if handle != nil || identity != nil { detail.lineLimit(1).minimumScaleFactor(0.75) }
                }
                .foregroundStyle(.primary.opacity(0.7))
            }
            .font(.footnote.weight(.medium))
            Spacer(minLength: 8)
            trailing
        }
        .padding(.leading, 10).padding(.trailing, 20).padding(.vertical, 10)
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .background(alignment: .trailing) { EngravedMark().frame(width: 120, height: 120).offset(x: 22) }
        .clipShape(shape).contentShape(shape)
        .glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 38, style: .continuous) }

    private var detail: Text {
        let id = identity.map { Text(shortID($0)).monospaced() }
        return switch (handle, id) {
        case let (handle?, id?): Text("\(handle) · \(id)")
        case let (handle?, nil): Text(handle)
        case let (nil, id?): id
        case (nil, nil): Text("")
        }
    }

    @ViewBuilder private var face: some View {
        if let picture { picture.resizable().scaledToFill().frame(width: 52, height: 52).clipShape(.circle).accessibilityHidden(true) } else { AccountPicture(name: name, url: url, sample: sample, size: 52) }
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
        .glassEffect(.regular, in: .rect(cornerRadius: 22))
        .contextMenu { Button("Copy", systemImage: "doc.on.doc") { copy() } }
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

    private func copy() {
        #if os(macOS)
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(identity, forType: .string)
        #else
        UIPasteboard.general.string = identity
        #endif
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
                AsyncImage(url: url) { $0.resizable().scaledToFill() } placeholder: {
                    let initials = Avatar.initials(name)
                    Group { if initials.isEmpty { Image(systemName: "person.fill") } else { Text(initials) } }
                        .font(.system(size: size * 0.4, weight: .semibold, design: .rounded)).foregroundStyle(onAccent)
                        .frame(maxWidth: .infinity, maxHeight: .infinity).background(Circle().fill(accent.gradient))
                }
            }
        }
        .frame(width: size, height: size).clipShape(.circle).accessibilityHidden(true)
    }
}

/// The first row of the app's profile page. Signed in, it opens the account page; signed out, it signs in. In a `Form`,
/// give it clear insets and background: it brings its own glass.
public struct AccountRow: View {
    @Environment(Account.self) private var account
    @Environment(\.accent) private var accent
    public init() {}

    public var body: some View {
        Group {
            switch account.state {
            case .signedIn(let profile): NavigationLink { AccountPage() } label: { AccountChip(profile, interactive: true) { if profile.isSample { PreviewLabel() } } }.accessibilityIdentifier("account")
            case .revoked: signIn("Signed out in the aza app")
            default: signIn(account.asking ? "Waiting for the aza app" : "Not signed in")
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: account.profile != nil) { _, signedIn in signedIn }
        .signInProblems()
    }

    private func signIn(_ state: String) -> some View {
        AsksAza { ask in
            Button(action: ask) {
                HStack(spacing: 12) {
                    AzaLogo().fill(Appearance.shared.tint, style: FillStyle(eoFill: true)).frame(width: 28, height: 28).frame(width: 48, height: 48).background(Circle().fill(accent.opacity(0.15)))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Sign in with aza").sized(20, .bold, .rounded)
                        Text(state).font(.subheadline).foregroundStyle(.primary.opacity(0.6)).lineLimit(1)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                }
                .padding(.leading, 8).padding(.trailing, 20).padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
                .contentShape(.capsule).glassEffect(.regular.interactive(), in: .capsule)
            }
            .accessibilityIdentifier("signIn")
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

/// Who you're signed in as, and signing out.
struct AccountPage: View {
    @Environment(Account.self) private var account
    @Environment(\.azaApp) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var asks = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let p = account.profile { AccountChip(p, interactive: false) { if p.isSample { PreviewLabel() } }.textSelection(.enabled).padding(.top, 12) }
                VStack(spacing: 0) {
                    #if os(iOS)
                    if account.profile?.isSample == false {
                        Button { openURL(URL(string: "aza:")!) } label: {
                            HStack {
                                Text("Devices and apps")
                                Spacer()
                                Text("In the aza app").foregroundStyle(.secondary)
                                Image(systemName: "arrow.up.forward").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                            }
                            .frame(minHeight: 50).contentShape(.rect)
                        }
                        .buttonStyle(.plain).accessibilityIdentifier("openAza")
                        Divider().opacity(0.5)
                    }
                    #endif
                    Button(role: .destructive) { asks = true } label: { Text("Sign out of \(app.name)").frame(maxWidth: .infinity, minHeight: 50, alignment: .leading).contentShape(.rect) }
                        .buttonStyle(.plain).foregroundStyle(.red).accessibilityIdentifier("signOut")
                }
                .padding(.horizontal, 16).glassEffect(.regular, in: .rect(cornerRadius: 24)).padding(.top, 12)
            }
            .padding(.horizontal, 20)
        }
        .navigationTitle("Account")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .alert("Sign out of \(app.name)?", isPresented: $asks) { Button("Cancel", role: .cancel) {}; Button("Sign out", role: .destructive) { account.signOut(); dismiss() } }
    }
}

/// Top right of the app's main screen; opens its profile page. Signed in, your picture in a glass ring; signed out, a
/// glass person button in the app's colour.
public struct ProfileButton: View {
    @Environment(Account.self) private var account
    @Environment(\.accent) private var accent
    let size: CGFloat, action: () -> Void
    public init(size: CGFloat = 48, action: @escaping () -> Void) { self.size = size; self.action = action }

    public var body: some View {
        Button(action: action) {
            Group {
                if let p = account.profile { AccountPicture(name: p.name, url: p.picture, sample: p.isSample, size: size - 6) } else {
                    Image(systemName: "person.crop.circle").font(.system(size: size * 0.5, weight: .semibold)).foregroundStyle(accent)
                }
            }
            .frame(width: size, height: size).contentShape(.circle).transition(.blurReplace)
        }
        .buttonStyle(.plain).glassEffect(.regular.interactive(), in: .circle).animation(.smooth, value: account.profile)
        .accessibilityLabel("Profile").accessibilityIdentifier("profile")
    }
}
