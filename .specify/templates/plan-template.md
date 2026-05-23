# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]

**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command. See `.specify/templates/plan-template.md` for the execution workflow.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

**Language/Version**: Swift [version/language mode] or NEEDS CLARIFICATION

**Primary Dependencies**: SwiftUI, Foundation, and [platform frameworks/packages] or NEEDS CLARIFICATION

**Storage**: [if applicable, e.g., SwiftData, Core Data, UserDefaults, Keychain, files or N/A]

**Testing**: [e.g., XCTest, Swift Testing, XCUITest or NEEDS CLARIFICATION]

**Target Platform**: macOS 26.0+ or NEEDS CLARIFICATION

**Project Type**: macOS desktop app or NEEDS CLARIFICATION

**Performance Goals**: [domain-specific, e.g., responsive main thread, 60 fps ordinary UI interactions, bounded network latency or NEEDS CLARIFICATION]

**Constraints**: [domain-specific, e.g., App Sandbox, hardened runtime, least-privilege entitlements, offline behavior, no known high/critical vulnerabilities or NEEDS CLARIFICATION]

**Scale/Scope**: [domain-specific, e.g., 10k users, 1M LOC, 50 screens or NEEDS CLARIFICATION]

**Entitlements/Permissions**: [list required macOS entitlements, privacy prompts, network/file access or N/A]

**Liquid Glass Approach**: [standard SwiftUI surfaces first; custom glassEffect usage and rationale or N/A]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Native macOS: plan targets macOS 26.0+, Swift, and SwiftUI; any AppKit interop is justified.
- Liquid Glass: standard SwiftUI navigation, toolbar, search, sheet, inspector, menu, and control APIs are preferred before custom glassEffect surfaces.
- Security/privacy: entitlements are least-privilege, secrets use secure storage, logs exclude sensitive values, and dependencies have no known critical/high advisories.
- Quality gates: independently testable journeys map to XCTest, Swift Testing, XCUITest, or documented manual checks where automation is not practical.
- Accessibility/performance: keyboard, pointer, VoiceOver, contrast, reduced motion, text fitting, main-thread responsiveness, and cancellation are addressed.
- Release readiness: local macOS build, formatting, static analysis, tests, signing/hardened runtime/notarization needs, and migration risks are documented.

## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit-plan command output)
├── research.md          # Phase 0 output (/speckit-plan command)
├── data-model.md        # Phase 1 output (/speckit-plan command)
├── quickstart.md        # Phase 1 output (/speckit-plan command)
├── contracts/           # Phase 1 output (/speckit-plan command)
└── tasks.md             # Phase 2 output (/speckit-tasks command - NOT created by /speckit-plan)
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
# [REMOVE IF UNUSED] Option 1: Xcode macOS app
TailscaleControl.xcodeproj/ or TailscaleControl.xcworkspace/
TailscaleControl/
├── App/
├── Features/
├── Shared/
├── Models/
├── Services/
├── Resources/
└── TailscaleControl.entitlements

TailscaleControlTests/
├── Unit/
└── Integration/

TailscaleControlUITests/
└── UserJourneys/

# [REMOVE IF UNUSED] Option 2: Swift Package with macOS app target
Package.swift
Sources/
├── TailscaleControlApp/
├── TailscaleControlCore/
└── TailscaleControlUI/

Tests/
├── TailscaleControlCoreTests/
└── TailscaleControlUITests/
```

**Structure Decision**: [Document the selected structure and reference the real
directories captured above]

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
