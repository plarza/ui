import AzaAccount
import AzaKit
import AzaTokens
import Foundation
import Testing

@Suite struct Tokens {
    @Test func inkReads() {
        for theme in Theme.light + Theme.dark { #expect(theme.palette.accent.contrast(theme.palette.accent.ink) >= 4.5) }
        #expect(RGBA(hex: "A4F53C")!.ink == .black)
        for white in ["0A84FF", "FF375F", "5E5CE6", "3355FF"] { #expect(RGBA(hex: white)!.label == .white) }
        for black in ["A4F53C", "FF9F0A", "30D158", "FFFFFF"] { #expect(RGBA(hex: black)!.label == .black) }
        #expect(RGBA(hex: "#5865f2")?.hex == "5865F2")
        #expect(RGBA(hex: "fff") == .white)
        #expect(RGBA(hex: "nope") == nil)
    }
}

@Suite(.serialized) struct Credentials {
    private let app = "test-\(UUID().uuidString.lowercased()).example"

    @Test func service() { #expect(Keychain(app: "coach.aza.network").service == "aza.coach.aza.network") }

    @Test func roundTrip() throws {
        let keychain = Keychain(app: app)
        defer { try? keychain.delete("client") }
        #expect(try keychain.read("client") == nil)
        try keychain.write(Data([1]), "client")
        try keychain.write(Data([2, 3]), "client")
        #expect(try keychain.read("client") == Data([2, 3]))
        try keychain.delete("client")
        try keychain.delete("client")
        #expect(try keychain.read("client") == nil)
    }

    /// An item written exactly as the frozen version wrote it is read, and replaced in place.
    @Test func readsWhatTheOldVersionWrote() throws {
        let old: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrService: "aza." + app, kSecAttrAccount: "client",
                                    kSecValueData: Data([7]), kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        #expect(SecItemAdd(old as CFDictionary, nil) == errSecSuccess)
        defer { try? Keychain(app: app).delete("client") }
        #expect(try Keychain(app: app).read("client") == Data([7]))
        try Keychain(app: app).write(Data([8]), "client")
        #expect(try Keychain(app: app).read("client") == Data([8]))
    }

    /// A client that only asked is not a session, whatever the saved profile says.
    @Test @MainActor func askingIsNotSignedIn() async throws {
        let defaults = UserDefaults(suiteName: app)!
        defer { defaults.removePersistentDomain(forName: app); try? Keychain(app: app).delete("client") }
        let asked = try AzaClient(app: app, scopes: ["sign-in"], returnUrl: "https://\(app)/aza")
        try Keychain(app: app).write(await asked.save(), "client")
        defaults.set(try JSONEncoder().encode(Profile(name: "Jules", identity: "00")), forKey: "account")
        let account = Account(defaults: defaults)
        await account.configure(AzaApp(name: "Test", appID: app))
        #expect(account.state == .signedOut && account.client == nil && account.answered)
    }

    @Test @MainActor func onlyItsOwnLink() async {
        let account = Account(defaults: UserDefaults(suiteName: app)!)
        await account.configure(AzaApp(name: "Test", appID: app))
        #expect(await account.receive(URL(string: "https://elsewhere.example/aza#aza=x")!) == false)
        #expect(await account.receive(URL(string: "https://\(app)/other#aza=x")!) == false)
    }

    @Test func shortID() { #expect(Profile(name: "a", identity: "9557a8a8b00ed7ed11").shortID == "9557 a8a8 b00e d7ed") }
}
