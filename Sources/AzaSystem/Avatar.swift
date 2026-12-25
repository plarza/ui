import AzaTokens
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
    package nonisolated static func initials(_ name: String) -> String {
        String(name.split { $0 == " " || $0 == "." || $0 == "_" }.filter { $0.first?.isLetter == true }.prefix(2).compactMap(\.first)).uppercased()
    }
}
