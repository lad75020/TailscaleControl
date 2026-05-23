# Research: Tailscale Serve Control

## Swift and macOS Toolchain

Decision: Target macOS 26.0+ with Apple Swift 6.3.x compiler and Swift 6
language mode.

Rationale: The project constitution requires macOS 26.0+. The local toolchain
reports Apple Swift 6.3.2 targeting arm64-apple-macosx26.0. Apple Developer
Support lists Xcode 26.4 with Swift compiler 6.3 and Swift 6 language mode,
which aligns with the user's request to use the latest Swift available on
macOS 26.

Alternatives considered: Swift 5 language mode was rejected because the user
explicitly requested the latest Swift and the constitution favors current
platform capabilities.

Sources:
- Apple Developer Support, Xcode releases:
  https://developer.apple.com/support/xcode/
- Xcode 26 release notes:
  https://developer.apple.com/documentation/Xcode-Release-Notes/xcode-26-release-notes

## Menu Bar App Architecture

Decision: Use SwiftUI `MenuBarExtra` for the primary app surface and
`LSUIElement=true` in app metadata to remove the Dock icon.

Rationale: The app is a menu bar utility. `MenuBarExtra` gives a native SwiftUI
surface for status-bar-driven interaction without AppKit view plumbing.
`LSUIElement` is the standard app metadata switch for agent-style apps that
should not appear in the Dock.

Alternatives considered: An AppKit `NSStatusItem` wrapper was rejected for the
initial plan because no required behavior currently needs AppKit interop.
A normal windowed SwiftUI app was rejected because the user explicitly wants no
Dock icon and a menu bar interaction model.

## Tailscale Command Integration

Decision: Encapsulate all Tailscale CLI use behind `TailscaleCommandRunner` and
`TailscaleServeService`, using fixed command builders and no shell evaluation.

Rationale: The feature requires `tailscale serve status`,
`tailscale serve --https=<PORT> off`,
`tailscale serve --https=<PORT1> --bg http://127.0.0.1:<PORT2>`,
`tailscale serve --tcp=<PORT1> off`, and
`tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>`. A command boundary
keeps parsing, validation, redaction, timeouts, and error mapping testable.

Alternatives considered: Calling a Tailscale local API was rejected because the
feature explicitly specifies CLI commands. Shell-based execution was rejected
because user-entered ports must never be interpolated into shell strings.

## Sandbox and Distribution Posture

Decision: Do not enable App Sandbox for the initial direct CLI implementation;
use hardened runtime and notarization for release builds.

Rationale: A sandboxed macOS app is expected to have unreliable access to an
external Tailscale binary and local daemon socket. The constitution allows the
App Sandbox only where compatible with required functionality. Risk is managed
with least-privilege app capabilities, fixed command arguments, no credential
storage, and redacted logs.

Alternatives considered: A sandboxed app plus privileged helper was rejected
for the first release because it adds installation, authorization, signing, and
IPC complexity beyond the current feature.

## Status Parsing

Decision: Treat `tailscale serve status` output as an external text contract and
parse it into tolerant intermediate records before producing supported
`ServeEntry` values.

Rationale: The spec requires displaying TCP and HTTPS entries while gracefully
handling unsupported protocols and malformed rows. A tolerant parser lets the
UI show supported entries and non-sensitive validation issues without crashing.

Alternatives considered: Strict parsing that fails the entire refresh on one
malformed row was rejected because it conflicts with preserving last known
status and distinguishing malformed entries.

## State Management

Decision: Use an observable view model with actor-isolated command execution
and explicit row action state.

Rationale: The app must prevent duplicate actions on the same row, preserve
last known status during refresh, keep UI responsive, and refresh after
successful actions. Explicit state transitions are easier to test than
scattered view-local async tasks.

Alternatives considered: Direct command calls from views were rejected because
they would mix UI, process execution, parsing, and error handling.

## Testing Strategy

Decision: Prioritize automated tests for command builders, parser behavior,
port validation, redaction, and state transitions; cover menu bar interaction
with XCUITest where reliable and documented manual checks where menu bar
automation is brittle.

Rationale: The highest risk is command construction and state/error behavior.
Menu bar UI automation can be platform-sensitive, so manual accessibility and
visual checks remain acceptable when automation is not practical.

Alternatives considered: Manual-only validation was rejected because the
constitution requires useful automated coverage for behavior users rely on.
