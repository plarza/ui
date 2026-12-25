import SwiftUI

/// The app's icon and name, sign in with aza, or not now.
public struct SignInScreen: View {
    let icon: String
    @Environment(Account.self) private var account
    @Environment(\.azaApp) private var app
    @State private var appearance = Appearance.shared
    public init(icon: String = "Icon") { self.icon = icon }

    public var body: some View {
        VStack(spacing: 12) {
            #if os(macOS)
            if case .asking(let qr?) = account.state {
                Text("Scan with the aza app").font(.title2.bold())
                QRCode(text: qr).frame(width: 224, height: 224).padding(16).background(.white, in: .rect(cornerRadius: 24))
                    .accessibilityLabel("QR code to sign in to \(app.name)").accessibilityIdentifier("signIn.qr")
                Button("Cancel", role: .cancel) { account.cancelSignIn() }.keyboardShortcut(.cancelAction).accessibilityIdentifier("signIn.cancel")
            } else if case .confirming(let person) = account.state { confirm(person) } else { welcome }
            #else
            welcome
            #endif
        }
        .padding(.horizontal, 20).padding(.bottom, 8)
        .interactiveDismissDisabled()
        .signInProblems()
    }

    #if os(macOS)
    /// Anyone who saw the QR code could have answered it, so the person says whose account this is.
    private func confirm(_ person: Profile) -> some View {
        VStack(spacing: 12) {
            Spacer(minLength: 0)
            Avatar(name: person.name, id: person.identity ?? person.name, picture: person.picture, size: 96)
            Text(person.name).font(.title.bold())
            if let handle = person.handle { Text(handle).foregroundStyle(.secondary) }
            if let id = person.shortID { Text(id).font(.title3.monospaced()).textSelection(.enabled).accessibilityIdentifier("signIn.id") }
            Spacer(minLength: 0)
            Text("Is this your account?").font(.headline)
            Button("Yes, sign in") { account.accept() }.mainAction().keyboardShortcut(.defaultAction).accessibilityIdentifier("signIn.accept")
            Button("No") { account.reject() }.buttonStyle(.glass).controlSize(.extraLarge).buttonSizing(.flexible).accessibilityIdentifier("signIn.reject")
        }
    }
    #endif

    private var welcome: some View {
        VStack(spacing: 0) {
            Spacer()
            Image(icon).resizable().aspectRatio(1, contentMode: .fit).frame(width: 112).clipShape(.rect(cornerRadius: 26, style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 20, y: 10).accessibilityHidden(true)
            Text(app.name).sized(36, .bold, .rounded).multilineTextAlignment(.center).padding(.top, 20)
            Spacer()
            Spacer()
            AsksAza { ask in
                Button(action: ask) {
                    HStack(spacing: 10) {
                        if account.asking { ProgressView().tint(appearance.onFill) } else { AzaLogo().fill(.foreground, style: FillStyle(eoFill: true)).frame(width: 26, height: 26) }
                        Text(account.asking ? "Waiting for aza" : "Sign in with aza")
                    }
                    .font(.title2.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glassProminent).tint(appearance.fill).foregroundStyle(appearance.onFill).accessibilityIdentifier("signIn")
            }
            Button("Skip") { withAnimation(.smooth) { account.skip() } }
                .font(.title3.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 50).contentShape(.rect).buttonStyle(.plain).padding(.top, 4).accessibilityIdentifier("skip")
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }
}

/// Gives its button the way to ask the aza app: it opens a link, and says if nothing took it.
struct AsksAza<Label: View>: View {
    @ViewBuilder let label: (@escaping () -> Void) -> Label
    @Environment(Account.self) private var account
    @Environment(\.openURL) private var openURL
    var body: some View {
        label { Task { await account.signIn(label: machine) { url in await withCheckedContinuation { done in openURL(url) { done.resume(returning: $0) } } } } }
    }
}

/// What the aza app calls this device: 64 plain characters at most.
@MainActor var machine: String? {
    #if os(macOS)
    let name = Host.current().localizedName ?? "Mac"
    #else
    let name = UIDevice.current.model
    #endif
    return plainLabel(name)
}
nonisolated func plainLabel(_ name: String) -> String? {
    let plain = String(name.unicodeScalars.filter { !$0.properties.isDefaultIgnorableCodePoint && $0.properties.generalCategory != .control && $0.properties.generalCategory != .format })
    let label = String(plain.trimmingCharacters(in: .whitespacesAndNewlines).prefix(64)).trimmingCharacters(in: .whitespaces)
    return label.isEmpty ? nil : label
}

extension View { func signInProblems() -> some View { modifier(SignInProblems()) } }
private struct SignInProblems: ViewModifier {
    @Environment(Account.self) private var account
    func body(content: Content) -> some View {
        content.alert(account.problem?.title ?? "", isPresented: Binding { account.problem != nil } set: { if !$0 { account.cancelSignIn() } }) { Button("OK") {} } message: { Text(account.problem?.message ?? "") }
    }
}
extension SignInProblem {
    var title: String { self == .noAzaApp ? "Get the aza app" : "Couldn’t sign in" }
    var message: String {
        switch self {
        case .noAzaApp: "Signing in needs the aza app on this device."
        case .expired: "The code expired."
        case .offline: "No connection."
        case .server(let status): "The server answered \(status)."
        case .keychain(let status): KeychainError(status: status).description
        case .invalid(let reason): reason
        }
    }
}
