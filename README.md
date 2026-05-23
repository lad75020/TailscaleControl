# TailscaleControl

TailscaleControl is a native macOS 26.0+ SwiftUI menu bar app for viewing and controlling local Tailscale Serve entries.

## Prerequisites

- macOS 26.0 or newer.
- Xcode 26.4 or newer.
- Apple Swift 6.3.x with Swift 6 language mode.
- Tailscale installed and logged in.
- The current user can run `tailscale serve status` from Terminal.

## Build and Test

Generate the Xcode project after changing `project.yml`:

```sh
xcodegen generate
```

Build and test:

```sh
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' build
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' test
```

For sandboxed automation, keep DerivedData in a writable location:

```sh
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData build
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData test
```

The default scheme runs the unit test target. Menu bar UI checks are kept as a UI test target plus documented manual checks because status-bar UI automation is platform-sensitive.

## Tailscale Commands

The app reads status with:

```sh
tailscale serve status
```

Supported start and stop commands are limited to HTTPS and TCP:

```sh
tailscale serve --https=<PORT> off
tailscale serve --https=<PORT1> --bg http://127.0.0.1:<PORT2>
tailscale serve --tcp=<PORT1> off
tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>
```

The app does not build shell strings. It validates protocol and port values before command construction and runs the Tailscale executable directly.

## Menu Bar App

The app uses SwiftUI `MenuBarExtra` and sets `LSUIElement=true`, so it appears in the macOS menu bar without a Dock icon. Opening the menu lists Serve entries with reported protocol, Tailscale-facing port, local service port, and row-level start/stop controls.

## App Sandbox Exception

App Sandbox is intentionally disabled for the initial direct CLI implementation. A sandboxed app is expected to have unreliable access to the external Tailscale binary and local daemon state. The bounded mitigations are no shell execution, fixed command allowlists, validated arguments, no credential storage, redacted diagnostics, hardened runtime for release builds, and no unnecessary network entitlement.
