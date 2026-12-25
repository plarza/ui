import Foundation

/// What other people see of an identity (protocol section 6).
public struct Profile: Codable, Equatable, Sendable {
    /// Up to 64 characters. Not unique.
    public var name: String
    /// Kept only when true, so what was saved before still reads.
    private var unnamed: Bool?
    /// Whether `name` is a name. False for words that stand where one would ("Add your name"): no initials are made of them.
    public var named: Bool { get { unnamed != true } set { unnamed = newValue ? nil : true } }
    /// The saved picture on this device.
    public var picture: URL?
    /// A domain the identity has proved it owns.
    public var handle: String?
    /// The identity's ID as hex. Nil only for the sample account and before the ID is known.
    public var identity: String?

    public init(name: String, named: Bool = true, picture: URL? = nil, handle: String? = nil, identity: String? = nil) {
        self.name = name; unnamed = named ? nil : true; self.picture = picture; self.handle = handle; self.identity = identity
    }

    /// Stands in for a real account in previews, tests and apps without an app ID.
    public static let sample = Profile(name: "Sample account")
    public var isSample: Bool { self == .sample }

    /// The first 16 characters of the ID in fours: how you tell your account from one with the same name.
    public var shortID: String? {
        identity.map { id in
            let start = Array(id.prefix(16))
            return stride(from: 0, to: start.count, by: 4).map { String(start[$0..<min($0 + 4, start.count)]) }.joined(separator: " ")
        }
    }
}
