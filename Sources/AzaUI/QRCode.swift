import CoreImage.CIFilterBuiltins
import SwiftUI

/// A QR code, drawn sharp at any size. The last one drawn is kept, so a view that redraws for
/// something else doesn't make it again.
public struct QRCode: View {
    let text: String

    public init(text: String) {
        self.text = text
    }

    public var body: some View {
        if let image = Self.image(text) {
            Image(decorative: image, scale: 1)
                .interpolation(.none)
                .resizable()
                .aspectRatio(1, contentMode: .fit)
        }
    }

    private static let context = CIContext()
    private static var last: (text: String, image: CGImage)?

    private static func image(_ text: String) -> CGImage? {
        if let last, last.text == text { return last.image }
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage, let image = context.createCGImage(output, from: output.extent) else { return nil }
        last = (text, image)
        return image
    }
}
