import SwiftUI

struct AppInfo {
    var name = ""
    var icon = "Icon"
    var accent = Accent.standard
    /// Nil for an app that sets its own theme.
    var appearance: Appearance? = .system
    var appID: String?
    var scopes = ["sign-in"]
}

extension EnvironmentValues {
    @Entry var appInfo = AppInfo()
}

public extension View {
    /// Put on the root view of the app's window. Applies the chosen theme and colour, provides `Account.shared`,
    /// and covers the app with the sign-in screen until it's answered.
    ///
    /// - Parameters:
    ///   - name: Shown on the sign-in screen and the account page.
    ///   - icon: An image set with the app icon, for the sign-in screen.
    ///   - accent: The colour until one is picked, as hex.
    ///   - appearance: The theme until one is picked. Nil for an app with a theme setting of its own: AzaUI then
    ///     leaves the theme alone.
    ///   - appID: The app's aza app ID, a domain whose universal links open this app at `/aza`. Without one,
    ///     signing in signs in as the sample account.
    ///   - scopes: What the app asks the aza app for: `sign-in`, and `read` and `write` for sync data.
    ///   - showsSignIn: False for a scene other than the main window, such as Settings or a menu bar extra.
    ///   - asksAtLaunch: False for an app that works the same signed out, where signing in is only ever from its
    ///     settings: the sign-in screen never covers it.
    func azaUI(name: String, icon: String = "Icon", accent: String = Accent.standard,
               appearance: Appearance? = .system, appID: String? = nil, scopes: [String] = ["sign-in"],
               showsSignIn: Bool = true, asksAtLaunch: Bool = true) -> some View {
        modifier(Root(info: AppInfo(name: name, icon: icon, accent: accent, appearance: appearance,
                                    appID: appID, scopes: scopes), showsSignIn: showsSignIn, asksAtLaunch: asksAtLaunch))
    }
}

private struct Root: ViewModifier {
    let info: AppInfo
    let showsSignIn: Bool
    let asksAtLaunch: Bool
    @State private var account = Account.shared
    @AppStorage private var accent: String
    @AppStorage private var appearance: Appearance

    init(info: AppInfo, showsSignIn: Bool, asksAtLaunch: Bool) {
        self.info = info
        self.showsSignIn = showsSignIn
        self.asksAtLaunch = asksAtLaunch
        // Registered, not only each view's AppStorage default: whatever reads the defaults finds
        // the app's own until one is picked (settings sync, the profile page).
        UserDefaults.standard.register(defaults: [Accent.key: info.accent, Appearance.key: (info.appearance ?? .system).rawValue])
        _accent = AppStorage(wrappedValue: info.accent, Accent.key)
        _appearance = AppStorage(wrappedValue: info.appearance ?? .system, Appearance.key)
        // Before anything shows, so a cold launch from the aza app's answer finds it configured.
        Account.shared.configure(appID: info.appID, scopes: info.scopes)
    }

    func body(content: Content) -> some View {
        content
            .modifier(Shared(info: info, accent: accent, account: account))
            .onChange(of: appearance, initial: true) { if info.appearance != nil { appearance.apply() } }
            .onOpenURL { url in if showsSignIn { account.receive(url) } }
            #if os(iOS)
            .fullScreenCover(isPresented: .constant(showsSignIn && asksAtLaunch && !account.answered)) { cover }
            #else
            .sheet(isPresented: .constant(showsSignIn && asksAtLaunch && !account.answered)) { cover }
            // Signing in later, from the profile page.
            .sheet(isPresented: Binding(get: { showsSignIn && (account.answered || !asksAtLaunch) && account.qr != nil },
                                        set: { if !$0 { account.cancelSignIn() } })) {
                if let qr = account.qr { PhoneSignIn(qr: qr).modifier(Shared(info: info, accent: accent, account: account)) }
            }
            #endif
    }

    /// Presentations don't reliably inherit the environment set above them, so the cover gets its own.
    private var cover: some View {
        SignInScreen().modifier(Shared(info: info, accent: accent, account: account))
    }
}

private struct Shared: ViewModifier {
    let info: AppInfo
    let accent: String
    let account: Account

    func body(content: Content) -> some View {
        content
            .tint(Color(hex: accent))
            .environment(\.accent, Color(hex: accent))
            .environment(\.onAccent, Accent.on(accent))
            .environment(\.appInfo, info)
            .environment(account)
    }
}
