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

/// The first row of the app's settings `Form`: who you are, or signing in.
public struct AccountRow: View {
    @Environment(Account.self) private var account
    public init() {}

    public var body: some View {
        Section {
            switch account.state {
            case .signedIn(let profile), .revoked(let profile):
                NavigationLink { AccountPage() } label: { identity(profile) }.accessibilityIdentifier("account")
                if case .revoked = account.state { LabeledContent("Signed out in the aza app") { AsksAza { ask in Button("Sign in", action: ask) } } }
            default: signIn
            }
        }
        .signInProblems()
    }

    /// A row like the ones under it: not glass, and not the page's main button.
    private var signIn: some View {
        AsksAza { ask in
            Button(action: ask) {
                HStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill").font(.largeTitle).foregroundStyle(.secondary)
                    Text(account.asking ? "Waiting for aza" : "Sign in with aza").font(.headline)
                    Spacer(minLength: 0)
                    if account.asking { ProgressView().controlSize(.small) } else { Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary) }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain).accessibilityIdentifier("signIn")
        }
    }

    private func identity(_ p: Profile) -> some View {
        HStack(spacing: 12) {
            if p.isSample { Image(systemName: "person.crop.circle.fill").font(.system(size: 56)).foregroundStyle(.secondary) } else { Avatar(name: p.name, id: p.identity ?? p.name, picture: p.picture, size: 56) }
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(.title2.weight(.semibold))
                if let handle = p.handle { Text(handle).foregroundStyle(.secondary) }
                // Whole at any size: it tells your account from one with the same name.
                if let id = p.shortID { Text(id).font(.callout.monospaced()).lineLimit(nil) }
            }
            .lineLimit(1)
        }
    }
}

struct AccountPage: View {
    @Environment(Account.self) private var account
    @Environment(\.azaApp) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var asks = false

    var body: some View {
        Form {
            if let p = account.profile {
                Section { VStack(spacing: 8) { Avatar(name: p.name, id: p.identity ?? p.name, picture: p.picture, size: 96); Text(p.name).font(.title.bold()); if let h = p.handle { Text(h).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity) }.listRowBackground(Color.clear)
                if let id = p.shortID { LabeledContent("ID") { Text(id).monospaced().textSelection(.enabled) } }
            }
            #if os(iOS)
            if account.profile?.isSample == false { Link("Devices and apps", destination: URL(string: "aza:")!).accessibilityIdentifier("openAza") }
            #endif
            Button("Sign out of \(app.name)", role: .destructive) { asks = true }.accessibilityIdentifier("signOut")
                .confirmationDialog("Sign out of \(app.name)?", isPresented: $asks, titleVisibility: .visible) { Button("Sign out", role: .destructive) { account.signOut(); dismiss() } }
        }
        .formStyle(.grouped).navigationTitle("Account")
    }
}

/// For a toolbar: your picture, or a person when signed out.
public struct ProfileButton: View {
    @Environment(Account.self) private var account
    let action: () -> Void
    public init(action: @escaping () -> Void) { self.action = action }
    public var body: some View {
        Button(action: action) {
            if let p = account.profile, !p.isSample { Avatar(name: p.name, id: p.identity ?? p.name, picture: p.picture, size: 36) } else { Image(systemName: "person.crop.circle") }
        }
        .tint(.primary) // an account is no action of the screen: the accent is for those
        .accessibilityLabel("Profile").accessibilityIdentifier("profile")
    }
}
