import Foundation
import Security

public struct KeychainError: Error, Equatable, Sendable, CustomStringConvertible {
    public let status: OSStatus
    public init(status: OSStatus) { self.status = status }
    public var description: String { (SecCopyErrorMessageString(status, nil) as String?) ?? "Keychain error \(status)" }
}

/// One service's items, by name: readable after the first unlock, only on this device.
///
/// An aza app's own is `Keychain(app: "coach.aza.network")`, service `aza.coach.aza.network`. That name, the item names
/// `client` and `pending`, and the accessibility are what every signed-in device already holds: changing any signs people out.
public struct Keychain: Sendable {
    public let service: String
    public let group: String?

    public init(service: String, group: String? = nil) { self.service = service; self.group = group }
    public init(app: String) { self.init(service: "aza." + app) }

    private func query(_ name: String) -> [CFString: Any] {
        var q: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: service, kSecAttrAccount: name]
        if let group { q[kSecAttrAccessGroup] = group }
        return q
    }

    /// Nil when there is no such item. Throws when there may be one that can't be read, such as before the first unlock:
    /// that is not being signed out.
    public func read(_ name: String) throws(KeychainError) -> Data? {
        var q = query(name), result: AnyObject?
        q[kSecReturnData] = true
        switch SecItemCopyMatching(q as CFDictionary, &result) {
        case errSecSuccess: return result as? Data
        case errSecItemNotFound: return nil
        case let status: throw KeychainError(status: status)
        }
    }

    /// Replaces in place, so a failed write leaves the old item.
    public func write(_ data: Data, _ name: String) throws(KeychainError) {
        let new: [CFString: Any] = [kSecValueData: data, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        var status = SecItemUpdate(query(name) as CFDictionary, new as CFDictionary)
        if status == errSecItemNotFound { status = SecItemAdd(query(name).merging(new) { $1 } as CFDictionary, nil) }
        if status != errSecSuccess { throw KeychainError(status: status) }
    }

    public func delete(_ name: String) throws(KeychainError) {
        let status = SecItemDelete(query(name) as CFDictionary)
        if status != errSecSuccess, status != errSecItemNotFound { throw KeychainError(status: status) }
    }
}
