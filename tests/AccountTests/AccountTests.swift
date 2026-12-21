import AzaKit
@testable import AzaUI
import Foundation
import Testing

@Test @MainActor func distinctServices() {
    #expect(Account.service("first.example") != Account.service("second.example"))
    #expect(Account.service("first.example") != "aza")
}

@Test @MainActor func pendingClientIsNotASession() async throws {
    let pending = try AzaClient(app: "first.example", scopes: ["sign-in"], returnUrl: "https://first.example/aza")
    let loaded = try AzaClient.load(saved: await pending.save())
    let sameApp = await Account.matches(loaded, app: "first.example", identity: nil)
    let otherApp = await Account.matches(loaded, app: "second.example", identity: nil)
    #expect(!sameApp && !otherApp)
}
