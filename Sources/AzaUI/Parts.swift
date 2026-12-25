import SwiftUI

public extension Font {
    /// SF Pro, heavy and condensed: a number to read from across a room.
    static func number(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy).width(.condensed) }
}

/// One number as large as `size`, or as the space allows. Grows with the text size, never past its frame.
public struct BigNumber: View {
    let value: String
    @ScaledMetric private var size: CGFloat
    public init(_ value: String, size: CGFloat) { self.value = value; _size = ScaledMetric(wrappedValue: size, relativeTo: .largeTitle) }
    public var body: some View { Text(value).font(.number(size)).lineLimit(1).minimumScaleFactor(0.3).contentTransition(.numericText()) }
}

public extension View {
    /// A screen's one main action: the system's prominent button, full width, in the app's colour.
    func mainAction() -> some View {
        buttonStyle(.glassProminent).controlSize(.extraLarge).buttonSizing(.flexible)
            .tint(Appearance.shared.fill).foregroundStyle(Appearance.shared.onFill)
    }

    /// Content on a solid ground, as a grouped list draws its rows. Never glass: that's for what floats.
    func card() -> some View {
        #if os(macOS)
        background(.quinary, in: .rect(cornerRadius: 24))
        #else
        background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 24))
        #endif
    }

    /// Symbols side by side in a fixed row grow with the text up to the largest standard size, as the system's bars do.
    func controlRow() -> some View { dynamicTypeSize(...DynamicTypeSize.xxxLarge) }
}

public extension EnvironmentValues {
    /// The app's colour as it was picked, and what reads on it. Set by `.azaUI`, and in its sheets and covers.
    @Entry var accent: Color = .accentColor
    @Entry var onAccent: Color = .white
}

extension View {
    /// Exactly this size at the normal text size, and growing with it from there.
    public func sized(_ size: CGFloat, _ weight: Font.Weight = .regular, _ design: Font.Design = .default) -> some View { modifier(Sized(size: size, weight: weight, design: design)) }
}

private struct Sized: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight, design: Font.Design
    init(size: CGFloat, weight: Font.Weight, design: Font.Design) { _size = ScaledMetric(wrappedValue: size, relativeTo: .body); self.weight = weight; self.design = design }
    func body(content: Content) -> some View { content.font(.system(size: size, weight: weight, design: design)) }
}
