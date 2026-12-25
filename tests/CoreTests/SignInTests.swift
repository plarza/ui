@testable import AzaAccount
import AzaKit
import Foundation
import Testing

/// Sign-ins of invented people on a node of this machine's own: `scripts/test-signin.sh` starts it and sets `AZA_TEST_NODE`.
private let node = ProcessInfo.processInfo.environment["AZA_TEST_NODE"]

/// Somebody with an aza account, whose phone says yes to every app.
private struct Person {
    let device: AzaDevice, name: String
    init(_ name: String) async throws { self.name = name; device = try await AzaDevice.create(node: node!, label: "Phone"); try await device.setName(name: name) }
    /// A client of `app` signed in as this person, as AzaUI keeps it.
    func signedIn(_ app: String) async throws -> (data: Data, identity: String, fingerprint: String) {
        let client = try AzaClient(app: app, scopes: ["sign-in"], returnUrl: "https://\(app)/aza", label: "Test")
        try await client.receive(url: device.approveUrl(url: client.approveUrl()!))
        return (await client.save(), await client.identity()!, await client.fingerprint())
    }
}

/// One phone or Mac with one app on it: its settings, and names in the Keychain nothing else uses.
@MainActor private final class Machine {
    let app = "test-\(UUID().uuidString.lowercased()).example"
    let defaults: UserDefaults, shared: Keychain, own: Keychain
    init() {
        #if os(macOS)
        // No test may ever put a password dialog on somebody's screen.
        typealias Quiet = @convention(c) (UInt8) -> OSStatus
        _ = unsafeBitCast(dlsym(dlopen(nil, RTLD_NOW), "SecKeychainSetUserInteractionAllowed"), to: Quiet.self)(0)
        #endif
        defaults = UserDefaults(suiteName: app)!
        shared = Keychain(service: "aza-shared-" + app); own = Keychain(app: app)
    }
    func clean() {
        defaults.removePersistentDomain(forName: app)
        for k in [shared, own] { try? k.delete("client"); try? k.delete("pending") }
    }
    /// What the released versions left behind.
    func left(_ profile: Profile?, shared data: Data? = nil, own mine: Data? = nil) throws {
        if let profile { defaults.set(try JSONEncoder().encode(profile), forKey: "account") }
        if let data { try shared.write(data, "client") }
        if let mine { try own.write(mine, "client") }
    }
    func launch(_ keychain: Keychain? = nil, session: URLSession = .shared) async -> Account {
        let account = Account(defaults: defaults, session: session, shared: keychain ?? shared)
        await account.configure(AzaApp(name: "Test", appID: app))
        return account
    }
}

@Suite(.serialized, .enabled(if: node != nil), .timeLimit(.minutes(4))) @MainActor struct OldSignIns {
    private let m = Machine()

    @Test func copiedOnceAndLeftAlone() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: id), shared: data)
        #expect(await m.launch().profile?.identity == id)
        #expect(try m.own.read("client") == data)
        #expect(try m.shared.read("client") == data, "the version before still finds its own")
        // The next launch doesn't need the old one.
        try m.shared.delete("client")
        #expect(await m.launch().profile?.identity == id)
    }

    /// Profiles saved before the ID was kept in them.
    @Test func profileWithoutAnID() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn(m.app)
        try m.left(Profile(name: "Mira"), shared: data)
        let profile = await m.launch().profile
        #expect(profile?.identity == id && profile?.name == "Mira")
    }

    /// On a Mac several apps wrote to one name, and the last one stands there.
    @Test func anotherAppsIsNotOurs() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn("other.example")
        try m.left(Profile(name: "Mira", identity: id), shared: data)
        let account = await m.launch()
        #expect(account.state == .signedOut && account.client == nil && account.answered)
        #expect(try m.shared.read("client") == data && m.own.read("client") == nil)
        account.signOut()
        try await Task.sleep(for: .milliseconds(500))
        #expect(try m.shared.read("client") == data, "signing out here must not sign the other app out")
    }

    /// This app's, but not the person the app last showed: never swap one account for another without asking.
    @Test func anotherPersonsIsNotOurs() async throws {
        defer { m.clean() }
        let (data, _, _) = try await Person("Jules").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: "00"), shared: data)
        #expect(await m.launch().state == .signedOut)
        #expect(try m.own.read("client") == nil)
    }

    @Test func rubbishIsNotASignIn() async throws {
        defer { m.clean() }
        try m.left(Profile(name: "Mira", identity: "00"), shared: Data("rubbish".utf8))
        #expect(await m.launch().state == .signedOut)
    }

    @Test func ownRubbishFallsBackToTheOldOne() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: id), shared: data, own: Data("rubbish".utf8))
        #expect(await m.launch().profile?.identity == id)
        #expect(try m.own.read("client") == data)
    }

    @Test func ownWins() async throws {
        defer { m.clean() }
        let old = try await Person("Mira").signedIn(m.app), new = try await Person("Mira's new account").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: new.identity), shared: old.data, own: new.data)
        #expect(await m.launch().profile?.identity == new.identity)
        #expect(try m.own.read("client") == new.data)
    }

    /// Ended between saving the client and saving the profile: the client is who is signed in, under no one else's name.
    @Test func clientBeatsAStaleProfile() async throws {
        defer { m.clean() }
        let new = try await Person("Jules").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: "00"), own: new.data)
        let profile = await m.launch().profile
        #expect(profile?.identity == new.identity && profile?.name != "Mira")
    }

    /// Items outlive a deleted iPhone app; settings don't. A fresh install isn't signed in.
    @Test func freshInstallIsSignedOut() async throws {
        defer { m.clean() }
        let (data, _, _) = try await Person("Mira").signedIn(m.app)
        try m.left(nil, shared: data, own: data)
        let account = await m.launch()
        #expect(account.state == .signedOut && !account.answered)
    }

    /// Before the first unlock: not signed out, and right once it can be read.
    #if os(iOS)
    @Test func unreadableIsNotSignedOut() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: id), shared: data)
        let locked = Keychain(service: m.shared.service, group: "no.such.group")
        #expect(throws: KeychainError.self) { try locked.read("client") }
        let account = await m.launch(locked)
        #expect(account.state == .unknown && account.answered)
        #expect(m.defaults.data(forKey: "account") != nil)
        #expect(await m.launch().profile?.identity == id)
    }
    #endif

    @Test func signingOutLeavesNothing() async throws {
        defer { m.clean() }
        let (data, id, _) = try await Person("Mira").signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: id), shared: data)
        let account = await m.launch()
        account.signOut()
        try await Task.sleep(for: .milliseconds(500))
        #expect(try m.own.read("client") == nil && m.shared.read("client") == nil)
        #expect(await m.launch().state == .signedOut)
    }

    /// Taken away in the aza app: said so, and not before it is true.
    @Test func revoked() async throws {
        defer { m.clean() }
        let mira = try await Person("Mira"), (data, id, fingerprint) = try await mira.signedIn(m.app)
        try m.left(Profile(name: "Mira", identity: id), shared: data)
        let account = await m.launch()
        await account.refresh()
        #expect(account.profile?.identity == id)
        try await mira.device.revokeClient(client: fingerprint)
        await account.refresh()
        #expect(account.profile?.identity == id, "a public profile says nothing about it")
        account.turnedAway()   // what the app does when its sync is refused
        guard case .revoked(let who) = account.state else { Issue.record("\(account.state)"); return }
        #expect(who.identity == id && account.client == nil)
    }
}

#if os(macOS)
/// The app's server, as aza-server answers: it keeps the request, and hands over whatever was posted to it.
private final class Relay: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var approve: String?, posts = 0, asked: [String] = []
    /// What each question gets, in turn: a status and a body. The last one stays.
    nonisolated(unsafe) static var answers: [@Sendable () -> (Int, String)] = []
    static func session() -> URLSession { let c = URLSessionConfiguration.ephemeral; c.protocolClasses = [Relay.self]; return URLSession(configuration: c) }
    static func reset() { approve = nil; posts = 0; asked = []; answers = [] }

    override class func canInit(with request: URLRequest) -> Bool { request.url?.host()?.hasSuffix(".example") == true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        var (status, body) = (200, "")
        if request.httpMethod == "POST" {
            var data = Data(), chunk = [UInt8](repeating: 0, count: 4096)
            if let stream = request.httpBodyStream { stream.open(); while true { let n = stream.read(&chunk, maxLength: chunk.count); if n <= 0 { break }; data.append(contentsOf: chunk[..<n]) } }
            Self.approve = (try? JSONDecoder().decode([String: String].self, from: data))?["approve"]
            Self.posts += 1
            body = "{\"qr\":\"code \(Self.posts)\"}"
        } else {
            Self.asked.append(request.url!.query() ?? "")
            // Nothing to say once a test is over: a sign-in it left behind may still ask.
            let next = Self.answers.count > 1 ? Self.answers.removeFirst() : Self.answers.first
            (status, body) = next?() ?? (204, "")
        }
        client?.urlProtocol(self, didReceive: HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Suite(.serialized, .enabled(if: node != nil), .timeLimit(.minutes(4))) @MainActor struct FromAPhone {
    private let m = Machine()

    private func until(_ what: String, _ seconds: Double = 64, _ done: () -> Bool) async throws {
        let end = Date.now.addingTimeInterval(seconds)
        while !done() { if Date.now > end { Issue.record("never: \(what)"); return }; try await Task.sleep(for: .milliseconds(50)) }
    }
    private func ask() async throws -> Account {
        let account = await m.launch(session: Relay.session())
        await account.signIn(label: "Mac") { _ in true }
        #expect(account.state == .asking(qr: "code 1"))
        return account
    }

    /// Rubbish and a stranger answer first. Nothing is kept until the person has said yes, and only the right one is.
    @Test func onlyWhoIsConfirmed() async throws {
        defer { m.clean(); Relay.reset() }
        let mira = try await Person("Mira"), stranger = try await Person("Stranger")
        Relay.answers = [{ (204, "") }]
        let account = try await ask()
        let approve = Relay.approve!
        let bad = try await stranger.device.approveUrl(url: approve), good = try await mira.device.approveUrl(url: approve)
        Relay.answers = [{ (200, "{\"urls\":[\"https://x.example/aza#aza=nonsense\",\"\(bad)\"]}") }, { (200, "{\"urls\":[\"\(good)\"]}") }]
        try await until("the stranger is shown") { if case .confirming(let p) = account.state { p.name == "Stranger" } else { false } }
        #expect(try m.own.read("client") == nil && account.client == nil && account.profile == nil)
        account.reject()
        try await until("Mira is shown") { if case .confirming(let p) = account.state { p.name == "Mira" } else { false } }
        #expect(Relay.asked.contains { $0.contains("after=2") }, "asks only for what came after the two it had")
        account.accept()
        try await until("signed in") { account.profile != nil }
        #expect(account.profile?.name == "Mira")
        #expect(await m.launch().profile?.identity == account.profile?.identity, "and still at the next launch")
    }

    /// The server started again and forgot: a new code, no error.
    @Test func forgottenRequestIsPostedAgain() async throws {
        defer { m.clean(); Relay.reset() }
        Relay.answers = [{ (410, "") }, { (204, "") }]
        let account = try await ask()
        try await until("a second code") { account.state == .asking(qr: "code 2") }
        #expect(account.problem == nil)
        account.cancelSignIn()
        #expect(account.state == .signedOut)
    }

    /// Today's servers answer `{"url": …}`.
    @Test func oldServers() async throws {
        defer { m.clean(); Relay.reset() }
        let mira = try await Person("Mira")
        Relay.answers = [{ (204, "") }]
        let account = try await ask(), good = try await mira.device.approveUrl(url: Relay.approve!)
        Relay.answers = [{ (200, "{\"url\":\"\(good)\"}") }]
        try await until("Mira is shown") { if case .confirming = account.state { true } else { false } }
        account.accept()
        try await until("signed in") { account.profile?.name == "Mira" }
    }

    @Test func cancelledWhileConfirming() async throws {
        defer { m.clean(); Relay.reset() }
        let mira = try await Person("Mira")
        Relay.answers = [{ (204, "") }]
        let account = try await ask(), good = try await mira.device.approveUrl(url: Relay.approve!)
        Relay.answers = [{ (200, "{\"urls\":[\"\(good)\"]}") }]
        try await until("Mira is shown") { if case .confirming = account.state { true } else { false } }
        account.cancelSignIn()
        try await Task.sleep(for: .seconds(1))
        #expect(account.state == .signedOut && account.client == nil)
        #expect(try m.own.read("client") == nil)
    }
}
#endif
