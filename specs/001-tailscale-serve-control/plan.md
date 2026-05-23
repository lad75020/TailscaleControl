# Implementation Plan: Tailscale Serve Control

**Branch**: `001-tailscale-serve-control` | **Date**: 2026-05-23 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-tailscale-serve-control/spec.md`

## Summary

Build TailscaleControl as a macOS 26.0+ menu bar utility with no Dock icon.
Clicking the menu bar icon opens a compact SwiftUI menu bar scene listing
current Tailscale Serve entries, each with protocol, Tailscale-facing port,
local service port, and row-level start/stop controls. The app reads status via
`tailscale serve status`, refreshes on demand and after successful actions, and
lets users declare new HTTPS or TCP services with a `+` flow.

The implementation will use SwiftUI `MenuBarExtra` for the menu bar surface,
`LSUIElement` for Dock suppression, a small Tailscale command runner boundary
with fixed allowlisted commands, and actor-isolated state for refresh/action
coordination.

## Technical Context

**Language/Version**: Apple Swift 6.3.x compiler, Swift 6 language mode. Local
toolchain reports Apple Swift 6.3.2 targeting arm64-apple-macosx26.0.

**Primary Dependencies**: SwiftUI, Foundation, Observation, OSLog, XCTest,
Swift Testing, XCUITest. No third-party runtime dependencies planned.

**Storage**: UserDefaults for non-sensitive UI preferences only. No persisted
Tailscale credentials or tokens. Optional recent service declarations may be
stored only if they contain non-secret protocol/port values.

**Testing**: Swift Testing or XCTest for parser, command builder, validation,
and state reducer tests; XCUITest or documented manual checks for menu bar
interaction and accessibility.

**Target Platform**: macOS 26.0+.

**Project Type**: macOS desktop menu bar app with no Dock icon.

**Performance Goals**: Show last known or freshly loaded Serve status within 3
seconds when Tailscale responds normally; keep menu interactions responsive at
60 fps; keep refresh/start/stop work off the main actor except UI state
updates; time out command execution at 10 seconds.

**Constraints**: Menu bar only; no Dock icon; no hardcoded secrets; fixed
Tailscale command allowlist; no shell interpolation; privacy-preserving errors;
hardened runtime for distribution. App Sandbox is not enabled for the initial
direct CLI approach because the sandbox is expected to block reliable access to
the external Tailscale binary and daemon socket.

**Scale/Scope**: Single-user local utility; expected Serve list size under 50
entries; one active refresh or row action per affected row; no remote service
or multi-device synchronization.

**Entitlements/Permissions**: `LSUIElement=true` in app metadata to suppress
Dock icon. No network client entitlement is planned because the app controls
local Tailscale through the installed CLI. No file access entitlement beyond
standard app resources. Hardened runtime enabled for release builds.

**Liquid Glass Approach**: Use standard SwiftUI menu bar, list/form, button,
picker, toolbar, popover/sheet, and validation controls. Avoid custom glass
surfaces unless visual testing shows a menu bar row action group needs a custom
surface; any custom glass must be justified before implementation.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Native macOS: PASS. Plan targets macOS 26.0+, Swift 6 mode, SwiftUI
  `MenuBarExtra`, and no Dock icon via app metadata. No AppKit interop is
  planned.
- Liquid Glass: PASS. Standard SwiftUI menu bar and controls are preferred;
  custom glass is deferred unless justified by visual validation.
- Security/privacy: PASS WITH DOCUMENTED EXCEPTION. App Sandbox is not enabled
  for direct Tailscale CLI control because the app must invoke an installed
  local command and reach Tailscale daemon state. Risk is bounded by hardened
  runtime, no shell, absolute executable resolution, fixed argument allowlist,
  no credential storage, and redacted diagnostics.
- Quality gates: PASS. Parser, command builder, validation, action state, and
  failure behavior have automated test targets; menu bar behavior receives UI
  tests or documented manual checks.
- Accessibility/performance: PASS. Keyboard, VoiceOver labels, contrast,
  reduced motion, text fitting, non-blocking command execution, cancellation,
  and timeout behavior are included in design artifacts.
- Release readiness: PASS. Build/test commands, signing/hardened runtime, and
  notarization expectations are documented in quickstart.

## Project Structure

### Documentation (this feature)

```text
specs/001-tailscale-serve-control/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── tailscale-command-contract.md
│   └── menu-bar-ui-contract.md
└── tasks.md
```

### Source Code (repository root)

```text
TailscaleControl.xcodeproj/
TailscaleControl/
├── App/
│   ├── TailscaleControlApp.swift
│   └── AppInfo.plist
├── Features/
│   └── ServeControl/
│       ├── ServeMenuView.swift
│       ├── ServeRowView.swift
│       ├── ServiceDeclarationView.swift
│       └── ServeControlViewModel.swift
├── Models/
│   ├── ServeEntry.swift
│   ├── ServeStatus.swift
│   ├── ServeActionResult.swift
│   └── ServiceDeclaration.swift
├── Services/
│   ├── TailscaleCommandRunner.swift
│   ├── TailscaleServeParser.swift
│   └── TailscaleServeService.swift
├── Shared/
│   ├── AppError.swift
│   ├── PortValidation.swift
│   └── Redaction.swift
└── Resources/

TailscaleControlTests/
├── ServeParserTests.swift
├── CommandBuilderTests.swift
├── PortValidationTests.swift
└── ServeControlStateTests.swift

TailscaleControlUITests/
└── ServeMenuUITests.swift
```

**Structure Decision**: Use a standard Xcode macOS app project rather than a
pure Swift Package because menu bar app metadata, signing, hardened runtime,
Info.plist settings, and UI tests are easier to manage through Xcode project
settings.

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| App Sandbox disabled for initial release | Direct `tailscale` CLI control must reach an installed executable and local Tailscale daemon state; sandboxing is expected to block that integration. | A sandboxed helper/XPC architecture is more complex and still needs privileged local daemon access; direct CLI control is the feature requirement. |
