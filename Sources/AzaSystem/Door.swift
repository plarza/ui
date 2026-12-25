import SwiftUI

extension EnvironmentValues {
    /// Where the settings grow out of and go back into. `.azaUI` and `.azaSystem` set it.
    @Entry package var azaDoor: Namespace.ID?
}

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
    @Environment(\.azaDoor) private var door
    func body(content: Content) -> some View {
        content.sheet(isPresented: $shown) {
            #if os(iOS)
            // On an iPad as wide as the index and a page beside it.
            if let door { page().shaded().presentationSizing(Roomy()).navigationTransition(.zoom(sourceID: Door.tapped, in: door)) } else { page().shaded().presentationSizing(Roomy()) }
            #else
            page().modifier(WayOut(sheet: true)).frame(minWidth: 480, idealWidth: 860, minHeight: 480, idealHeight: 640)
            #endif
        }
    }
}

#if os(iOS)
private struct Roomy: PresentationSizing {
    func proposedSize(for root: PresentationSizingRoot, context: PresentationSizingContext) -> ProposedViewSize { ProposedViewSize(width: 768, height: 960) }
}
#endif
