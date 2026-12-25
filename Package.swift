// swift-tools-version: 6.4
import Foundation
import PackageDescription

let settings: [SwiftSetting] = [
    .defaultIsolation(MainActor.self),
    .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
    .enableUpcomingFeature("InferIsolatedConformances"),
]

// AzaKit, the aza client library, from the protocol repository: released, or a local checkout of
// it with `AZA_PROTOCOL_PATH=<protocol>`.
let protocolPath = Context.environment["AZA_PROTOCOL_PATH"]
let azaKit: Package.Dependency = protocolPath.map { .package(path: $0) }
    ?? .package(url: "https://github.com/plarza/protocol", from: "0.4.0")
// A package's identity is the last component of its URL or folder.
let protocolIdentity = protocolPath.map { URL(fileURLWithPath: $0).lastPathComponent.lowercased() } ?? "protocol"

// `AZA_WITHOUT_ACCOUNT=1`: for an app on AzaSystem alone. Xcode asks for every target's packages, linked or not, so the
// account's targets and AzaKit aren't there at all.
let account = Context.environment["AZA_WITHOUT_ACCOUNT"] == nil

let package = Package(
    name: "AzaUI",
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: (account ? [.library(name: "AzaUI", targets: ["AzaUI"])] : []) + [
        // The system without an account, and so without the protocol's library: for an app that has neither, Spotlight.
        .library(name: "AzaSystem", targets: ["AzaSystem"]),
        // Its own product: it brings RealityKit and Core Motion, which every app linking it loads at launch.
        .library(name: "AzaChrome", targets: ["AzaChrome"]),
        .library(name: "UITestSupport", targets: ["UITestSupport"]),
    ],
    dependencies: account ? [azaKit] : [],
    targets: (account ? [
        .target(
            name: "AzaAccount", dependencies: [.product(name: "AzaKit", package: protocolIdentity)],
            swiftSettings: [.enableUpcomingFeature("NonisolatedNonsendingByDefault")]
        ),
        .testTarget(
            name: "CoreTests", dependencies: ["AzaTokens", "AzaAccount", .product(name: "AzaKit", package: protocolIdentity)],
            path: "tests/CoreTests"
        ),
        .target(name: "AzaUI", dependencies: ["AzaTokens", "AzaAccount", "AzaSystem"], swiftSettings: settings),
        .testTarget(name: "UITests", dependencies: ["AzaUI"], path: "tests/UITests", swiftSettings: settings),
    ] : []) + [
        .target(name: "AzaTokens", swiftSettings: [.enableUpcomingFeature("NonisolatedNonsendingByDefault")]),
        .target(name: "AzaSystem", dependencies: ["AzaTokens"], swiftSettings: settings),
        .target(
            name: "AzaChrome",
            // aza.chromelayout: `bun web/cli.ts assets/aza.svg --only layout --out Sources/AzaChrome/Resources`.
            // Studios: `bun web/studios.ts`.
            resources: [.copy("Resources/aza.chromelayout"), .copy("Resources/Studios")],
            swiftSettings: settings
        ),
        // XCTestCase's methods are nonisolated, so the test helpers can't default to the main actor.
        .target(name: "UITestSupport", swiftSettings: [.swiftLanguageMode(.v5)]),
    ]
)
