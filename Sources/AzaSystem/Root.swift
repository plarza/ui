@_exported import AzaTokens
import SwiftUI

public extension View {
    /// On the root of an app without an account: theme, accent, passing messages, and the way settings open. An app with
    /// one takes `.azaUI` of AzaUI instead, which does this too.
    func azaSystem(accent: String = Appearance.standard) -> some View { modifier(SystemRoot(own: accent)) }
}

private struct SystemRoot: ViewModifier {
    let own: String
    @State private var appearance = Appearance.shared
    @Namespace private var door
    func body(content: Content) -> some View {
        content.environment(\.azaDoor, door).tint(appearance.tint).environment(\.accent, appearance.fill).environment(\.onAccent, appearance.onFill)
            .modifier(PassingLayer()).task { appearance.start(accent: own) }.onChange(of: own) { appearance.start(accent: own) }
    }
}
