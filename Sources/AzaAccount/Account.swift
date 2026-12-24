import AzaKit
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
    private let defaults: UserDefaults, session: URLSession

    // Frozen names: devices already hold them.
    private static let profileKey = "account", answeredKey = "signInAnswered", clientItem = "client", pendingItem = "pending"

    public init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
        self.defaults = defaults; self.session = session
        answered = defaults.bool(forKey: Self.answeredKey) || defaults.data(forKey: Self.profileKey) != nil
        // `1`, or an invented person for pictures: `Mira Osei|mira.example|9557a8…`.
        if let sample = Self.invented { state = .signedIn(sample); answered = true }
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
        if Self.invented != nil { return }
        let saved = defaults.data(forKey: Self.profileKey).flatMap { try? JSONDecoder().decode(Profile.self, from: $0) }
        guard let appID = app.appID else { state = saved?.isSample == true ? .signedIn(.sample) : .signedOut; return }
        // Without a saved profile, Keychain items are from an install that was deleted: not signed in.
        guard let saved, !saved.isSample else { state = .signedOut; return }
        let now = turn
        do {
            let found = try await Self.saved(appID: appID, identity: saved.identity)
            guard turn == now else { return }
            guard let found else { state = .signedOut; return }
            client = found.client
            var profile = saved
            profile.identity = found.identity
            state = .signedIn(profile)
            Task { await refresh() }
        } catch { state = .unknown }   // locked: the item is there but can't be read
    }

    /// The client this device holds for this app, if it is this app's and this identity's.
    ///
    /// AzaUI before 0.17.2 kept it under the service `aza`, which on a Mac several apps could share. It is copied to the
    /// app's own service once, and only when it proves to be this app's.
    private static func saved(appID: String, identity: String?) async throws(KeychainError) -> (client: AzaClient, identity: String)? {
        let own = Keychain(app: appID)
        let kept = try own.read(clientItem)
        var data = kept
        if data == nil { data = try Keychain(service: "aza").read(clientItem) }
        guard let data, let client = try? AzaClient.load(saved: data),
              await client.app() == appID, let id = await client.identity(), identity == nil || identity == id else { return nil }
        if kept == nil { try own.write(data, clientItem) }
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
        var post = URLRequest(url: base.appending(path: "request"))
        post.httpMethod = "POST"
        post.setValue("application/json", forHTTPHeaderField: "Content-Type")
        post.httpBody = try JSONEncoder().encode(["approve": approve])
        let (data, response) = try await session.data(for: post)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw SignInProblem.server(status) }
        let qr = try JSONDecoder().decode([String: String].self, from: data)["qr"]
        guard turn == now else { return }
        state = .asking(qr: qr)
        // `wait` asks the server to hold the request until there is an answer.
        let answer = base.appending(path: "certificate/\(await client.fingerprint())").appending(queryItems: [.init(name: "wait", value: "32")])
        phone = Task { [weak self, session] in
            let clock = ContinuousClock(), until = clock.now + .seconds(512)
            while clock.now < until, !Task.isCancelled {
                let asked = clock.now
                if let (data, response) = try? await session.data(from: answer), (response as? HTTPURLResponse)?.statusCode == 200,
                   let url = (try? JSONDecoder().decode([String: String].self, from: data))?["url"].flatMap(URL.init(string:)) {
                    await self?.finish(url); return
                }
                // A server that answers at once is asked again no sooner than every two seconds.
                try? await Task.sleep(until: asked + .seconds(2))
            }
            if !Task.isCancelled, let self, self.turn == now { self.fail(SignInProblem.expired) }
        }
    }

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
            let saved = await client.save()
            guard turn == now else { return }
            try keychain.write(saved, Self.clientItem)
            try? keychain.delete(Self.pendingItem)
            pending = nil
            self.client = client
            keep(Profile(name: "aza account", identity: identity))
            await refresh()
        } catch { fail(error) }
    }

    public func cancelSignIn() {
        turn += 1
        phone?.cancel(); phone = nil; pending = nil; problem = nil
        if case .asking = state { state = .signedOut }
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
        if case .asking = state { state = .signedOut }
    }

    // MARK: Signed in

    /// The name, picture or handle may have changed, or this device been signed out, in the aza app.
    public func refresh() async {
        guard let client, case .signedIn(let was) = state else { return }
        do {
            let info = try await client.profile()
            var picture = was.picture
            if let hash = info.pictureHash {
                let file = URL.cachesDirectory.appending(path: "aza-picture-\(hash)")
                if file != was.picture || !FileManager.default.fileExists(atPath: file.path()) {
                    if let image = try await client.picture() { try await Self.write(image, to: file); picture = file }
                }
            } else { picture = nil }
            guard self.client === client else { return }
            let fresh = Profile(name: info.name ?? "aza account", picture: picture, handle: info.handle, identity: info.identity)
            if fresh != was { keep(fresh) }
        } catch AzaError.Node(403, _) {
            guard self.client === client else { return }
            self.client = nil
            state = .revoked(was)
        } catch {}   // offline: what was saved stands
    }

    @concurrent private nonisolated static func write(_ data: Data, to file: URL) async throws { try data.write(to: file, options: .atomic) }

    public func skip() { answered = true; defaults.set(true, forKey: Self.answeredKey) }

    /// Forgets this device's client. Revoking it is done in the aza app.
    public func signOut() {
        if let picture = profile?.picture, picture.isFileURL { try? FileManager.default.removeItem(at: picture) }
        cancelSignIn()
        if let appID = app?.appID { try? Keychain(app: appID).delete(Self.clientItem) }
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
