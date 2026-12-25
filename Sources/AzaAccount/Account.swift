import AzaKit
import CoreGraphics
import Foundation
import Observation

/// What an app is to aza.
public struct AzaApp: Sendable {
    public let name: String
    /// A domain whose universal links open the app at `/aza`. Nil signs in as the sample account.
    public let appID: String?
    public let scopes: [String]
    public init(name: String, appID: String?, scopes: [String] = ["sign-in"]) { self.name = name; self.appID = appID; self.scopes = scopes }
}

public enum SignInProblem: Error, Equatable, Sendable {
    /// Nothing on this device opens `aza:` links.
    case noAzaApp
    /// Not answered in time.
    case expired
    case offline
    /// The app's server or the aza node refused, with its status.
    case server(Int)
    case keychain(OSStatus)
    /// The answer wasn't one to our request.
    case invalid(String)
}

/// Who is signed in to this app.
///
/// Signing in asks the aza app for a certificate (protocol section 7): `aza:approve#req=…` out, and
/// `https://<app ID>/aza#aza=…` back, a universal link only the real app receives, which `receive` takes. A Mac shows a
/// QR code for the phone instead. The client's keys and certificate stay in this device's Keychain.
@MainActor @Observable public final class Account {
    public static let shared = Account()

    public enum State: Equatable, Sendable {
        /// The Keychain hasn't been read yet, or can't be before the first unlock.
        case unknown
        case signedOut
        /// Asked. On a Mac, the QR code to scan.
        case asking(qr: String?)
        /// Answered from another device, and not in use yet: anyone who saw the QR code could have answered it, so the
        /// person says whether this is them. `accept` or `reject`.
        case confirming(Profile)
        case signedIn(Profile)
        /// This device was signed out from the aza app. The profile is who it was.
        case revoked(Profile)
    }

    public private(set) var state = State.unknown
    /// Signed in, or "Not now" pressed: the sign-in screen doesn't cover the app at launch.
    public private(set) var answered: Bool
    /// The app's aza client while signed in.
    @ObservationIgnored public private(set) var client: AzaClient?
    public private(set) var problem: SignInProblem?

    public var profile: Profile? { if case .signedIn(let p) = state { p } else { nil } }

    @ObservationIgnored private var app: AzaApp?
    @ObservationIgnored private var pending: AzaClient?
    @ObservationIgnored private var phone: Task<Void, Never>?
    /// Goes up with every sign-in and sign-out, so an answer that comes late changes nothing.
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var offered: CheckedContinuation<Bool, Never>?
    private let defaults: UserDefaults, session: URLSession, shared: Keychain

    // Frozen names: devices already hold them.
    private static let profileKey = "account", answeredKey = "signInAnswered", clientItem = "client", pendingItem = "pending"

    public convenience init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
        self.init(defaults: defaults, session: session, shared: Keychain(service: "aza"))
    }
    /// `shared`: the service every app used before AzaUI 0.17.2. Tests name their own, away from real sign-ins.
    init(defaults: UserDefaults, session: URLSession, shared: Keychain) {
        self.defaults = defaults; self.session = session; self.shared = shared
        answered = defaults.bool(forKey: Self.answeredKey) || defaults.data(forKey: Self.profileKey) != nil
        // `1`, or an invented person for pictures: `Mira Osei|mira.example|9557a8…`.
        if let sample = Self.invented { state = .signedIn(sample); answered = true }
    }

    /// The picture is kept with the app's data, so it's there in the first frame, offline too.
    private nonisolated static func file(_ name: String) -> URL {
        let folder = URL.applicationSupportDirectory.appending(path: "aza")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: name)
    }

    // MARK: The aza app itself

    /// Whether this app has the account itself: the aza app. Nothing is asked of a client then.
    public private(set) var held = false
    /// The picture as that app has it.
    public private(set) var picture: CGImage?
    /// The aza app says who it is, at launch and at every change; nil when there's nobody.
    public func holds(_ profile: Profile?, picture: CGImage? = nil) {
        held = true; answered = true; self.picture = picture
        state = profile.map { .signedIn($0) } ?? .signedOut
    }

    // MARK: Launch

    private nonisolated static let invented: Profile? = ProcessInfo.processInfo.environment["SAMPLE_ACCOUNT"].map {
        let p = $0.split(separator: "|").map(String.init)
        return p.count == 3 ? Profile(name: p[0], handle: p[1], identity: p[2]) : .sample
    }

    /// Reads who was signed in. Returns without waiting for the network; the profile is brought up to date after.
    /// Call again once the device is unlocked if the state is still `unknown`.
    public func configure(_ app: AzaApp) async {
        self.app = app
        if Self.invented != nil || held { return }
        #if DEBUG
        // For pictures of the two pages between scanning and signing in.
        switch ProcessInfo.processInfo.environment["SAMPLE_STATE"] {
        case "asking": state = .asking(qr: "https://gallery.example/aza?sample"); return
        case "confirming": state = .confirming(Profile(name: "Mira Osei", handle: "mira.example", identity: "9557a8a81f0c44d2b7e19a3c5d6e7f80")); return
        default: break
        }
        #endif
        var saved = defaults.data(forKey: Self.profileKey).flatMap { try? JSONDecoder().decode(Profile.self, from: $0) }
        // An update moves the app's folder: only the file's name is worth keeping.
        if let old = saved?.picture, old.isFileURL { saved?.picture = Self.file(old.lastPathComponent) }
        guard let appID = app.appID else { state = saved?.isSample == true ? .signedIn(.sample) : .signedOut; return }
        // Without a saved profile, Keychain items are from an install that was deleted: not signed in.
        guard let saved, !saved.isSample else { state = .signedOut; return }
        let now = turn, own = Keychain(app: appID)
        do {
            if let data = try own.read(Self.clientItem), let found = await Self.client(data, of: appID) {
                guard turn == now else { return }
                // The client is the truth; a profile saved for someone else is what's out of date.
                restore(found, saved.identity == nil || saved.identity == found.identity ? saved : Profile(name: "aza account", named: false))
            } else if let data = try shared.readShared(Self.clientItem), let found = await Self.client(data, of: appID),
                      saved.identity == nil || saved.identity == found.identity {
                guard turn == now else { return }
                // Not copied this time (a full disk, say): signed in all the same, and copied at the next launch.
                try? own.write(data, Self.clientItem)
                restore(found, saved)
            } else if turn == now { state = .signedOut }
        } catch { if turn == now { state = .unknown } }   // locked: the item is there but can't be read
    }

    private func restore(_ found: (client: AzaClient, identity: String), _ saved: Profile) {
        client = found.client
        var profile = saved
        profile.identity = found.identity
        state = .signedIn(profile)
        Task { await refresh() }
    }

    /// The client in `data`, if it is `appID`'s and signed in. On a Mac several apps shared the old name, and one that
    /// only asked is saved the same way.
    private static func client(_ data: Data, of appID: String) async -> (client: AzaClient, identity: String)? {
        guard let client = try? AzaClient.load(saved: data), await client.app() == appID, let id = await client.identity() else { return nil }
        return (client, id)
    }

    // MARK: Signing in

    /// Asks the aza app. `open` opens a URL and says whether anything took it.
    public func signIn(label: String?, open: @escaping @MainActor (URL) async -> Bool) async {
        problem = nil
        guard let app else { return }
        guard let appID = app.appID else { keep(.sample); return }
        turn += 1
        do {
            let client = try AzaClient(app: appID, scopes: app.scopes, returnUrl: "https://\(appID)/aza", label: label)
            guard let approve = client.approveUrl(), let url = URL(string: approve) else { throw SignInProblem.invalid("No request") }
            pending = client
            #if os(macOS)
            try await askPhone(client, approve: approve, appID: appID)
            #else
            // iOS may end this app while the aza app is open: the asking client comes back from the Keychain.
            try Keychain(app: appID).write(await client.save(), Self.pendingItem)
            state = .asking(qr: nil)
            if await !open(url) { throw SignInProblem.noAzaApp }
            #endif
        } catch { fail(error) }
    }

    /// From another machine: the app's server holds the request, the phone answers it there, and the Mac collects the answer.
    private func askPhone(_ client: AzaClient, approve: String, appID: String) async throws {
        let base = URL(string: "https://\(appID)/aza")!, now = turn
        let qr = try await post(approve, to: base)
        guard turn == now else { return }
        state = .asking(qr: qr)
        let asked = await client.save(), collect = base.appending(path: "certificate/\(await client.fingerprint())")
        phone = Task { [weak self] in
            do { try await self?.collect(collect, approve: approve, base: base, asked: asked, turn: now) } catch {
                if !Task.isCancelled, let self, self.turn == now { self.fail(error) }
            }
        }
    }

    private func post(_ approve: String, to base: URL) async throws -> String? {
        var post = URLRequest(url: base.appending(path: "request"))
        post.httpMethod = "POST"
        post.setValue("application/json", forHTTPHeaderField: "Content-Type")
        post.httpBody = try JSONEncoder().encode(["approve": approve])
        let (data, response) = try await session.data(for: post)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw SignInProblem.server(status) }
        return try JSONDecoder().decode([String: String].self, from: data)["qr"]
    }

    /// `url` is what servers answered before aza-server.
    private struct Answers: Decodable { var urls: [String]?, url: String? }

    private func collect(_ from: URL, approve: String, base: URL, asked: Data, turn now: Int) async throws {
        let clock = ContinuousClock(), until = clock.now + .seconds(512)
        var had = 0
        while clock.now < until, !Task.isCancelled {
            let start = clock.now
            // `wait` asks the server to hold the question until there is an answer past the `after` it gave already.
            let question = from.appending(queryItems: [.init(name: "wait", value: "32")] + (had > 0 ? [.init(name: "after", value: "\(had)")] : []))
            if let (data, response) = try? await session.data(from: question) {
                switch (response as? HTTPURLResponse)?.statusCode {
                case 200:
                    let answers = try? JSONDecoder().decode(Answers.self, from: data)
                    let urls = answers?.urls ?? (had == 0 ? answers?.url.map { [$0] } : nil) ?? []
                    had += urls.count
                    for url in urls {
                        // Each on a copy: one that isn't an answer to our request leaves nothing behind.
                        guard let candidate = try? AzaClient.load(saved: asked), (try? await candidate.receive(url: url)) != nil,
                              let identity = await candidate.identity(), turn == now else { continue }
                        if await offer(candidate, identity, turn: now) { return }
                    }
                case 410:
                    // The server started again, or gave the request up: a new code for the same request.
                    let qr = try await post(approve, to: base)
                    guard turn == now else { return }
                    (had, state) = (0, .asking(qr: qr))
                default: break
                }
            }
            guard turn == now else { return }
            // A server that answers at once is asked again no sooner than every two seconds.
            try? await Task.sleep(until: start + .seconds(2))
        }
        if !Task.isCancelled { throw SignInProblem.expired }
    }

    /// Shows whose account answered, and keeps it if the person says it's theirs.
    private func offer(_ client: AzaClient, _ identity: String, turn now: Int) async -> Bool {
        let was = state, info = try? await client.profile()
        var profile = Profile(name: info?.name ?? "aza account", named: info?.name != nil, handle: info?.handle, identity: identity)
        if let hash = info?.pictureHash, let image = try? await client.picture() {
            let file = Self.file("aza-picture-\(hash)")
            if (try? await Self.write(image, to: file)) != nil { profile.picture = file }
        }
        guard turn == now else { return true }
        state = .confirming(profile)
        guard await withCheckedContinuation({ offered = $0 }) else {
            if turn == now { state = was }
            return turn != now
        }
        do { try await keep(client, profile) } catch { fail(error) }
        return true
    }

    /// Yes, this is my account.
    public func accept() { offered?.resume(returning: true); offered = nil }
    /// No: someone else answered. Goes on waiting for the right one.
    public func reject() { offered?.resume(returning: false); offered = nil }

    /// Takes the aza app's answer. False for any other URL.
    public func receive(_ url: URL) async -> Bool {
        guard let appID = app?.appID, url.scheme == "https", url.host() == appID, url.path() == "/aza",
              url.fragment()?.hasPrefix("aza=") == true else { return false }
        await finish(url)
        return true
    }

    private func finish(_ url: URL) async {
        guard let appID = app?.appID else { return }
        let keychain = Keychain(app: appID)
        do {
            guard let client = try pending ?? keychain.read(Self.pendingItem).map({ try AzaClient.load(saved: $0) }),
                  await client.app() == appID else { return }
            turn += 1
            let now = turn
            try await client.receive(url: url.absoluteString)
            guard let identity = await client.identity() else { throw SignInProblem.invalid("No identity") }
            guard turn == now else { return }
            try await keep(client, Profile(name: "aza account", named: false, identity: identity))
            await refresh()
        } catch { fail(error) }
    }

    /// Signed in only once the Keychain has it: a session that is gone at the next launch is worse than none.
    private func keep(_ client: AzaClient, _ profile: Profile) async throws {
        guard let appID = app?.appID else { return }
        let now = turn, saved = await client.save(), keychain = Keychain(app: appID)
        guard turn == now else { return }
        try keychain.write(saved, Self.clientItem)
        try? keychain.delete(Self.pendingItem)
        pending = nil; phone = nil
        self.client = client
        keep(profile)
    }

    public func cancelSignIn() {
        turn += 1
        phone?.cancel(); phone = nil; pending = nil; problem = nil
        reject()
        switch state { case .asking, .confirming: state = .signedOut; default: break }
        if let appID = app?.appID { try? Keychain(app: appID).delete(Self.pendingItem) }
    }

    private func fail(_ error: any Error) {
        problem = switch error {
        case let known as SignInProblem: known
        case let known as KeychainError: .keychain(known.status)
        case AzaError.Network, is URLError: .offline
        case AzaError.Node(let status, _): .server(Int(status))
        default: .invalid(String(describing: error))
        }
        pending = nil
        switch state { case .asking, .confirming: state = .signedOut; default: break }
    }

    // MARK: Signed in

    /// The name, picture or handle may have changed, or this device been signed out, in the aza app.
    public func refresh() async {
        guard let client, case .signedIn(let was) = state else { return }
        do {
            let info = try await client.profile()
            var picture = was.picture
            if let hash = info.pictureHash {
                let file = Self.file("aza-picture-\(hash)")
                if file != was.picture || !FileManager.default.fileExists(atPath: file.path()) {
                    if let image = try await client.picture() { try await Self.write(image, to: file); picture = file }
                }
            } else { picture = nil }
            guard self.client === client else { return }
            let fresh = Profile(name: info.name ?? "aza account", named: info.name != nil, picture: picture, handle: info.handle, identity: info.identity)
            if fresh != was { keep(fresh) }
        } catch {}   // offline: what was saved stands
    }

    /// The node answered 403 to something this app may do, such as its sync: the aza app signed this device out.
    /// Nothing else shows it (a profile is public, so asking for one goes on working).
    public func turnedAway() {
        guard case .signedIn(let was) = state, client != nil else { return }
        turn += 1
        client = nil
        state = .revoked(was)
    }

    @concurrent private nonisolated static func write(_ data: Data, to file: URL) async throws { try data.write(to: file, options: .atomic) }

    public func skip() { answered = true; defaults.set(true, forKey: Self.answeredKey) }

    /// Forgets this device's client. Revoking it is done in the aza app.
    public func signOut() {
        if let picture = profile?.picture, picture.isFileURL { try? FileManager.default.removeItem(at: picture) }
        cancelSignIn()
        if let appID = app?.appID {
            try? Keychain(app: appID).delete(Self.clientItem)
            // The copy under the old name too, if it is this app's: signed out means gone.
            Task { [shared] in if let data = try? shared.readShared(Self.clientItem), await Self.client(data, of: appID) != nil { try? shared.delete(Self.clientItem) } }
        }
        client = nil
        state = .signedOut
        defaults.removeObject(forKey: Self.profileKey)
        skip()
    }

    private func keep(_ profile: Profile) {
        state = .signedIn(profile)
        defaults.set(try? JSONEncoder().encode(profile), forKey: Self.profileKey)
        skip()
    }
}
