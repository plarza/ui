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
        case errSecSuccess: return (result as? Data).flatMap { $0.isEmpty ? nil : $0 }   // empty: deleted, as well as a Mac could
        case errSecItemNotFound: return nil
        case let status: throw KeychainError(status: status)
        }
    }

    /// For a name other apps use too. On a Mac, asking for another app's item puts up a password dialog: this answers nil
    /// instead, as for one that isn't there.
    func readShared(_ name: String) throws(KeychainError) -> Data? {
        #if os(macOS)
        let before = Self.dialogs(false)
        defer { _ = Self.dialogs(before) }
        do { return try read(name) } catch { if error.status == errSecAuthFailed { return nil }; throw error }
        #else
        return try read(name)
        #endif
    }

    #if os(macOS)
    /// `SecKeychainSetUserInteractionAllowed`, answering what it was: deprecated with the whole login keychain, which has
    /// nothing newer.
    private static func dialogs(_ allowed: Bool) -> Bool {
        typealias Get = @convention(c) (UnsafeMutablePointer<UInt8>) -> OSStatus
        typealias Set = @convention(c) (UInt8) -> OSStatus
        let system = dlopen(nil, RTLD_NOW)
        guard let get = dlsym(system, "SecKeychainGetUserInteractionAllowed"), let set = dlsym(system, "SecKeychainSetUserInteractionAllowed") else { return true }
        var before: UInt8 = 1
        _ = unsafeBitCast(get, to: Get.self)(&before)
        _ = unsafeBitCast(set, to: Set.self)(allowed ? 1 : 0)
        return before != 0
    }
    #endif

    /// Replaces in place, so a failed write leaves the old item.
    public func write(_ data: Data, _ name: String) throws(KeychainError) {
        let new: [CFString: Any] = [kSecValueData: data, kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        var status = SecItemUpdate(query(name) as CFDictionary, new as CFDictionary)
        if status == errSecItemNotFound { status = SecItemAdd(query(name).merging(new) { $1 } as CFDictionary, nil) }
        if status != errSecSuccess { throw KeychainError(status: status) }
        #if os(macOS)
        // A Mac lets an app overwrite an item it can't read, and says it went well.
        let before = Self.dialogs(false)
        defer { _ = Self.dialogs(before) }
        if try read(name) != data { throw KeychainError(status: errSecAuthFailed) }
        #endif
    }

    public func delete(_ name: String) throws(KeychainError) {
        var status = SecItemDelete(query(name) as CFDictionary)
        // On a Mac only the very build that made an item may delete it. A later one may still empty it.
        if status == errSecInvalidOwnerEdit { status = SecItemUpdate(query(name) as CFDictionary, [kSecValueData: Data()] as CFDictionary) }
        if status != errSecSuccess, status != errSecItemNotFound { throw KeychainError(status: status) }
    }
}
