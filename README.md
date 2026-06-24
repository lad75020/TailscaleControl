# TailscaleControl

TailscaleControl is a native macOS menu bar app for viewing, refreshing, starting, and stopping local Tailscale Serve entries.

## Highlights

- SwiftUI `MenuBarExtra` app with no Dock icon (`LSUIElement=true`).
- Reads current Serve state with `tailscale serve status --json`, with parser fallback coverage for text output.
- Displays Serve protocol, Tailscale-facing port, local service port, and state-aware start/stop controls.
- Supports new HTTPS and TCP service declarations from validated port inputs.
- Executes the Tailscale binary directly with fixed argument lists; it does not build shell command strings.
- Keeps App Sandbox disabled for the initial CLI-based implementation and uses hardened runtime settings for release builds.

## Repository layout

- `project.yml` - XcodeGen project definition, build settings, targets, and scheme.
- `TailscaleControl/` - SwiftUI app source.
- `TailscaleControl/App/` - app entry point and Info.plist.
- `TailscaleControl/Features/ServeControl/` - menu UI and view model.
- `TailscaleControl/Models/` - Serve entries, statuses, actions, and declarations.
- `TailscaleControl/Services/` - command runner, status parser, and Serve service.
- `TailscaleControl/Shared/` - validation, redaction, and user-facing errors.
- `TailscaleControlTests/` - unit tests for parsing, command building, state, and validation.
- `TailscaleControlUITests/` - UI automation target for menu bar checks.
- `specs/001-tailscale-serve-control/` - feature spec, quickstart, research, tasks, and checklists.

## Prerequisites

- macOS 26.0 or newer.
- Xcode 26.4 or newer.
- Apple Swift 6.3.x / Swift 6 language mode.
- XcodeGen 2.42.0 or newer when regenerating the project.
- Tailscale installed, logged in, and available to the current user from Terminal.

## Installation and setup

Regenerate the Xcode project after editing `project.yml`:

```bash
xcodegen generate
```

Confirm the required Tailscale command works locally:

```bash
tailscale serve status
```

## Build and run commands

```bash
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' build
open TailscaleControl.xcodeproj
```

For sandboxed automation or temporary builds, keep DerivedData in a writable location:

```bash
xcodebuild -scheme TailscaleControl \
  -destination 'platform=macOS' \
  -derivedDataPath /private/tmp/TailscaleControlDerivedData \
  build
```

## Testing and checks

Run the default unit-test scheme:

```bash
xcodebuild -scheme TailscaleControl -destination 'platform=macOS' test
```

Or with an explicit DerivedData path:

```bash
xcodebuild -scheme TailscaleControl \
  -destination 'platform=macOS' \
  -derivedDataPath /private/tmp/TailscaleControlDerivedData \
  test
```

The default scheme targets unit tests. Menu bar UI checks exist in `TailscaleControlUITests` and are also documented as manual checks because status-bar UI automation can be platform-sensitive.

## Supported Tailscale commands

The app reads status with:

```bash
tailscale serve status --json
```

Start and stop actions are limited to HTTPS and TCP forms:

```bash
tailscale serve --https=<TAILSCALE_PORT> --bg http://127.0.0.1:<LOCAL_PORT>
tailscale serve --https=<TAILSCALE_PORT> off
tailscale serve --tcp=<TAILSCALE_PORT> --bg tcp://127.0.0.1:<LOCAL_PORT>
tailscale serve --tcp=<TAILSCALE_PORT> off
```

## Configuration and security notes

- No credentials are stored by this app.
- Protocols and ports are validated before command construction.
- Command output is redacted before user-facing diagnostics where implemented.
- App Sandbox is disabled because a sandboxed app is expected to have unreliable access to the external Tailscale binary and daemon state.
