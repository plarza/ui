# Building an aza app

Only what isn't obvious. Each rule comes from one of the apps or from the iOS 27 SDK.

## Identity

| | |
|---|---|
| Bundle ID | `network.aza.<app>` |
| URL scheme | `network-aza-<app>` |
| Team | `H5A6B4L9W8` |
| Minimum | iOS 27, macOS 27 |
| Project | XcodeGen `project.yml`; the `.xcodeproj` is gitignored |

## Info.plist

| Key | Why |
|---|---|
| `CADisableMinimumFrameDurationOnPhone: true` | Without it, iPhone caps the app's animations at 60 Hz. |
| `ITSAppUsesNonExemptEncryption: false` | TestFlight stops asking on every upload. |
| `UIRequiresFullScreen: true` | On iOS 27 it only limits resizing to discrete sizes; it no longer opts out. |

On iOS 27, iPhone apps resize (on iPad and in iPhone Mirroring), and supported orientations are only a preference. Lay out by the view's size, never by orientation, idiom or `UIScreen.main`.

## Build settings

| Target | Setting |
|---|---|
| App, extensions | `SWIFT_VERSION: 6.0`, `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor`, `SWIFT_APPROACHABLE_CONCURRENCY: YES` |
| UI tests | `SWIFT_VERSION: 5.0`, `SWIFT_DEFAULT_ACTOR_ISOLATION: nonisolated`. `XCTestCase`'s overrides are nonisolated. |

## Concurrency

- `nonisolated async` functions run on the caller's actor. Mark work that must leave the main actor `@concurrent`.
- Closures that a framework calls on its own thread trap if they were made on the main actor. Examples: dynamic colours (`UIColor { traits in … }`), `MPMediaItemArtwork`'s image closure, `AVAudioSourceNode`'s render block. Build them in a `nonisolated` function or type.
- Generated bindings (UniFFI) go in their own target with `SWIFT_DEFAULT_ACTOR_ISOLATION: nonisolated`, or every call into the core becomes main-actor code.
- SwiftData `@Model` types are nonisolated, so anything they call (`oneRepMax`, `Catalog`) must be `nonisolated` too.
- Non-`Sendable` system objects such as `Activity` can't be captured into a `Task`. Keep the ID, and look the object up inside a `@concurrent` function.
- If iOS can relaunch the app in the background (location, audio), build the model in the app delegate's `didFinishLaunching`. No scene connects on a background relaunch.

## Data

| Data | Store |
|---|---|
| Records you edit | SwiftData (Coach) |
| High-rate append-only samples | One file per day, rebuilt on read (Timeline) |
| Heavy or shared with the Mac | Rust core over UniFFI (Stream) |
| Preferences | `@AppStorage`. The `appearance`, `accent`, `account` and `signInAnswered` keys belong to AzaUI. |
| Secrets | `Keychain` (`read`, `write`, `delete`, by name and service): `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` |

`@State` is a macro on iOS 27, and an `@Observable` held in `@State` is created once. Don't give it a default and also assign it in `init`.

## SwiftUI

| Do | Instead of | Because |
|---|---|---|
| `window.overrideUserInterfaceStyle` (AzaUI does this) | `preferredColorScheme` | It doesn't reach a sheet that's already open. |
| `ScrollView` + `VStack` for cards that change height | `List` | `List` animates row heights on its own clock, so cards jump. |
| Keep content laid out and reveal it with `frame(height: open ? nil : 0)` + `clipped()` | Inserting it with `if` | Opening animates as smoothly as closing. |
| A drag handle with a vertical-only `DragGesture` and `accessibilityAdjustableAction` for a list of cards | `.reorderable()` | On iOS 27 its lifted preview shrinks, moves sideways with the finger and carries a square background. |
| `.swipeActionsContainer()` on a `ScrollView` | Rebuilding as a `List` for swipes | |
| `.alert(_:item:)`, `.confirmationDialog(_:item:)` | A `Bool` plus a separate value | |
| `.onGeometryChange` | `GeometryReader` | Measures without changing layout. |
| Show an always-on sheet only once `Account.answered` is true | `.sheet(isPresented: .constant(true))` | The first-launch sign-in screen can't present over a sheet. |
| `AsyncImage` | Your own image cache | It follows HTTP caching on iOS 27. Use `.asyncImageURLSession` for a custom session. |

Liquid Glass:

- Use glass for controls that float over content, never for content itself.
- Use `.interactive()` only on things you can tap.
- Put glass that should merge or morph in one `GlassEffectContainer`, with `glassEffectID`. Timeline's calendar grows out of its button this way.

## Tests

- Write end-to-end XCUITests on the Simulator only. They never touch the Mac's mouse or keyboard.
- Launch once per run. A DEBUG-only `network-aza-<app>://reset` link returns to the first screen between tests.
- Poll every 0.1 s (`UITestSupport.poll`). XCTest's own waits check about once a second.
- Tests find their data, for example a training day in whatever plan exists. Never assume it.
- Environment variables open the app in any state, for screenshots: `<APP>_MOCK=1`, `<APP>_SHEET=profile`.
- `scripts/test.sh` runs `build-for-testing` only when a source file is newer than the last build.

## Scripts

| Script | Does |
|---|---|
| `scripts/deploy.sh` | Release build, install and launch on the iPhone (`DEVICE=`) |
| `scripts/testflight.sh [build]` | Archive and upload with the App Store Connect API key; the build number defaults to a timestamp |
| `scripts/test.sh [xcodebuild args]` | UI tests on the Simulator |
| `scripts/screenshots.sh` | README screenshots from mock data |

## App README

The shape of [Chat's](https://git.aza.network/aza/chat/src/branch/main/README.md): the icon, name and a one-line tagline centred, then `docs/showcase.webp` (the app on a made-up demo world, composed as a window and phones), a short paragraph, **Run**, one numbered **How … works** list, and **Build and test**.
