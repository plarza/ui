import SwiftUI

/// Which way in he tapped: an app with tabs has one on each.
@MainActor package enum Door { package static var tapped = "" }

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
    func body(content: Content) -> some View {
        #if os(iOS)
        content.modifier(Grown(shown: $shown, page: page))
        #else
        content.sheet(isPresented: $shown) { page().modifier(WayOut(sheet: true)).frame(minWidth: 480, idealWidth: 860, minHeight: 480, idealHeight: 640) }
        #endif
    }
}
