# Quickstart: Tailscale Serve Control

## Prerequisites

- macOS 26.0 or newer.
- Xcode 26.4 or newer when available for the local system.
- Apple Swift 6.3.x compiler, Swift 6 language mode.
- Tailscale installed and logged in.
- Current user can run `tailscale serve status` from Terminal.

## Create the App Project

1. Create a macOS app target named `TailscaleControl`.
2. Set deployment target to macOS 26.0.
3. Set Swift language mode to Swift 6.
4. Configure the app as a menu bar utility:
   - Use SwiftUI `MenuBarExtra` as the primary scene.
   - Set `LSUIElement` to `true` in app metadata so no Dock icon appears.
5. Enable hardened runtime for release builds.
6. Do not enable App Sandbox for the initial CLI-based implementation.

## Manual Smoke Checks

From Terminal, confirm the local Tailscale command is available:

```bash
tailscale serve status
```

With at least one HTTPS service:

```bash
tailscale serve --https=443 --bg http://127.0.0.1:3000
tailscale serve status
tailscale serve --https=443 off
```

With at least one TCP service:

```bash
tailscale serve --tcp=9000 --bg tcp://127.0.0.1:3000
tailscale serve status
tailscale serve --tcp=9000 off
```

## Build and Test

Use Xcode once the project exists:

```bash
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' build
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' test
```

In sandboxed Codex validation, use an explicit writable DerivedData path:

```bash
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData build
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData test
```

Required checks before implementation is considered complete:

- Parser tests cover supported HTTPS and TCP entries, malformed rows, empty
  status, and unsupported protocols.
- Command builder tests cover all four command patterns and reject invalid
  ports.
- State tests cover refresh, preserve-last-known-status-on-failure, row action
  locking, and post-success refresh.
- Menu bar UI checks cover no Dock icon, menu bar presentation, row display,
  refresh, new service declaration, start/stop controls, keyboard access, and
  VoiceOver labels.
- Logs and user-facing errors contain no sensitive command output.
- Menu bar UI automation is represented by `TailscaleControlUITests` and
  documented manual checks; the default generated scheme runs unit tests because
  menu bar UI automation can be brittle in local desktop environments.

## Validation Evidence

- 2026-05-23: `xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData build` succeeded with Xcode 26.5 and Swift 6.3.2.
- 2026-05-23: `xcodebuild -scheme TailscaleControl -destination 'platform=macOS' -derivedDataPath /private/tmp/TailscaleControlDerivedData test` succeeded with 29 unit tests and 0 failures.
- 2026-05-23: Full scheme including UI test target built, but UI execution was excluded from the default test action after Xcode attempted locked-device discovery. Menu bar UI checks remain documented manual checks.
- 2026-05-23: Initial-status visibility requirement is covered by the non-blocking `MenuBarExtra` load path and should be manually checked with a normal `tailscale serve status` response under 3 seconds.

## Release Readiness

- Build with hardened runtime.
- Sign with Developer ID for external distribution.
- Notarize the release build.
- Re-run `tailscale serve status` and start/stop smoke checks on a clean user
  account before release.
