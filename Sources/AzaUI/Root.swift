@_exported import AzaAccount
@_exported import AzaSystem
@_exported import AzaTokens
import SwiftUI

extension EnvironmentValues {
    @Entry var azaApp = AzaApp(name: "", appID: nil)
}

public extension View {
    /// On the window's root view: theme, accent, account, the sign-in screen and the aza app's answer.
    /// `asksAtLaunch` false never covers the app with the sign-in screen, for one that works the same signed out.
    func azaUI(_ app: AzaApp, accent: String = Appearance.standard, icon: String = "Icon", asksAtLaunch: Bool = true) -> some View {
        modifier(Root(app: app, own: accent, icon: icon, asks: asksAtLaunch))
    }
}

private struct Root: ViewModifier {
    let app: AzaApp, own: String, icon: String, asks: Bool
    @State private var account = Account.shared
    @State private var appearance = Appearance.shared
    @Environment(\.scenePhase) private var phase
    @Namespace private var door

    /// What the settings show of the account. The system itself knows none.
    private var slot: AccountSlot {
        AccountSlot(app: app.name, known: account.profile != nil, syncs: account.profile.map { !$0.isSample } ?? false,
                    card: { step in AnyView(AccountRow(step: step)) }, page: { AnyView(AccountPage()) }, leave: { if !account.held { account.signOut() } })
    }

    func body(content: Content) -> some View {
        content
            .environment(\.azaDoor, door).environment(\.accountSlot, slot)
            .tint(appearance.tint)
            .environment(\.accent, Appearance.shared.fill).environment(\.onAccent, Appearance.shared.onFill).environment(account).environment(\.azaApp, app)
            .task { appearance.start(accent: own); await account.configure(app) }
            .onChange(of: own) { appearance.start(accent: own) }
            // Before the first unlock the Keychain can't be read: look again when the app is in front.
            // And back from the aza app: a new name, picture or sign-out shows without a tap.
            .onChange(of: phase) { if phase == .active { Task { if account.state == .unknown { await account.configure(app) } else { await account.refresh() } } } }
            .onOpenURL { url in Task { _ = await account.receive(url) } }
            .modifier(PassingLayer())
            .modifier(SignInCover(icon: icon, asks: asks))
            .modifier(Shared(app: app, account: account, tint: appearance.tint))
    }
}

/// Covers and sheets don't take the environment set above them.
struct Shared: ViewModifier {
    let app: AzaApp, account: Account, tint: Color
    func body(content: Content) -> some View { content.tint(tint).environment(\.accent, Appearance.shared.fill).environment(\.onAccent, Appearance.shared.onFill).environment(account).environment(\.azaApp, app) }
}

private struct SignInCover: ViewModifier {
    let icon: String, asks: Bool
    @Environment(Account.self) private var account
    @Environment(\.azaApp) private var app

    func body(content: Content) -> some View {
        let screen = SignInScreen(icon: icon).modifier(Shared(app: app, account: account, tint: Appearance.shared.tint))
        #if os(macOS)
        content.sheet(isPresented: Binding { asks && !account.answered || account.asking } set: { if !$0 { account.cancelSignIn() } }) { screen.frame(width: 380, height: 460) }
        #else
        content.fullScreenCover(isPresented: .constant(asks && !account.answered)) { screen }
        #endif
    }
}

extension Account { var asking: Bool { switch state { case .asking, .confirming: true; default: false } } }
