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
