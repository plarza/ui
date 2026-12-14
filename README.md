<h1 align="center">AzaUI</h1>

<p align="center">Shared UI for the aza apps.</p>

<p align="center"><img src="docs/showcase.webp" alt="Sign in with aza, the settings page and a chat with Jarvis"></p>

The parts that must look and behave the same in every aza app: Sign in with aza, the profile and
account pages, theme and colour, a streamed AI chat and the chrome logo, in SwiftUI for iPhone and
Mac. The same package has the web's board of cards, charts and chrome logo in Svelte
(`@aza/ui`). Anything else, apps write themselves.

## Run

```swift
// Package.swift or project.yml: https://github.com/plarza/ui
WindowGroup {
    RootView().azaUI(name: "Timeline", accent: "0A84FF", appID: "timeline.aza.network")
}
```

An app with no `appID:` signs in as a sample account, for previews and screenshots.

## How signing in works

1. **Ask.** The app opens `aza:approve#req=…` with what it wants and this device's name. On a Mac
   it shows a QR code for the phone's aza app instead.
2. **Approve.** The aza app shows the request; once approved it opens
   `https://<app ID>/aza#aza=…`, a universal link only the real app receives.
3. **Keep.** AzaUI uploads the certificate, loads the profile, and keeps the keys in this
   device's Keychain.
4. **Use.** `Account.client` is the app's AzaKit client for sync data and server sign-ins.

[docs/components.md](docs/components.md) lists every part and how to use it;
[docs/apps.md](docs/apps.md) is what to know building an aza app on iOS 27.

## Build and test

```sh
scripts/build.sh                    # iPhone and Mac
bun run check                       # the web code
bun test                            # the board's layout
bun web/cli.ts logo.svg             # a chrome logo still, videos and mesh
git tag 0.x.y && git push --tags    # release a version
```
