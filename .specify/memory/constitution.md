<!--
Sync Impact Report
Version change: template -> 1.0.0
Modified principles:
- Placeholder Principle 1 -> I. Native macOS 26+ SwiftUI Foundation
- Placeholder Principle 2 -> II. Liquid Glass System Design
- Placeholder Principle 3 -> III. Security, Privacy, and Supply Chain
- Placeholder Principle 4 -> IV. Testable Quality and Release Gates
- Placeholder Principle 5 -> V. Accessibility, Performance, and Desktop Ergonomics
Added sections:
- Platform Constraints
- Development Workflow
- Full governance rules for amendments, versioning, and compliance review
Removed sections:
- None
Templates requiring updates:
- ✅ updated: .specify/templates/plan-template.md
- ✅ updated: .specify/templates/spec-template.md
- ✅ updated: .specify/templates/tasks-template.md
- ✅ reviewed, no changes required: .specify/extensions/git/commands/*.md
- ✅ reviewed, no changes required: AGENTS.md
Follow-up TODOs:
- None
-->

# TailscaleControl Constitution

## Core Principles

### I. Native macOS 26+ SwiftUI Foundation

TailscaleControl MUST be a native macOS application written in Swift and
SwiftUI, targeting macOS 26.0 or newer. New user-facing surfaces MUST prefer
SwiftUI app, scene, command, toolbar, navigation, settings, and window APIs
before introducing AppKit interop. AppKit interop is permitted only when a
required macOS behavior has no complete SwiftUI API, and the justification MUST
be recorded in the implementation plan.

Rationale: the product depends on desktop-native behavior, system integration,
and maintainability on current macOS releases.

### II. Liquid Glass System Design

The interface MUST follow modern macOS Liquid Glass conventions. Standard
SwiftUI structures and controls MUST be used before custom glass surfaces:
NavigationSplitView, TabView, searchable, toolbars, sheets, inspectors, menus,
commands, and settings screens MUST remain system-native unless a feature
requires a documented exception. Custom glassEffect surfaces MUST be limited to
app-specific controls or status surfaces, grouped with GlassEffectContainer
when visually related, and tinted only for semantic meaning.

Rationale: Liquid Glass is most robust when the system owns structure,
materials, motion, legibility, focus, and scroll-edge behavior.

### III. Security, Privacy, and Supply Chain

Every change MUST preserve a no-known-vulnerability release posture. The app
MUST use least-privilege entitlements, the macOS App Sandbox where compatible
with required functionality, hardened runtime for distributable builds, secure
storage for secrets and tokens, privacy-preserving logging, and explicit user
consent for privileged or network-sensitive actions. Dependencies MUST be
minimal, actively maintained, pinned or otherwise reproducible, license
compatible, and free of known critical or high-severity advisories before
release. Hardcoded secrets, unsafe shell execution with untrusted input,
unvalidated file access, and unnecessary network privileges are prohibited.

Rationale: a control application may touch network state and credentials; user
trust requires secure defaults and a defensible supply chain.

### IV. Testable Quality and Release Gates

Features MUST be specified as independently testable user journeys. Each
journey MUST include deterministic acceptance criteria and the implementation
MUST include the smallest useful automated coverage with XCTest, Swift Testing,
or UI automation. Security-sensitive, stateful, or integration-heavy behavior
MUST include negative tests and regression tests. A feature is not complete
until tests, formatting, static analysis, and a local macOS build pass.

Rationale: desktop apps fail through edge cases in state, permissions,
windows, and lifecycle; tests must cover the behavior users rely on.

### V. Accessibility, Performance, and Desktop Ergonomics

The app MUST be usable with keyboard, pointer, VoiceOver, dynamic type or
larger accessibility text where supported, high contrast, reduced motion, and
standard macOS focus behavior. UI changes MUST maintain legible contrast over
Liquid Glass materials and avoid text overlap at supported window sizes.
Primary interactions SHOULD complete without blocking the main actor, and
visible UI SHOULD remain responsive at 60 fps during ordinary use. Background
work MUST be cancellable or clearly bounded when it can outlive the initiating
view.

Rationale: a modern macOS app must be fast, accessible, and predictable for
repeated desktop workflows.

## Platform Constraints

- Language and UI stack: Swift and SwiftUI are mandatory for application code.
- Target platform: macOS 26.0 or newer is mandatory unless the constitution is
  amended.
- Concurrency: new asynchronous code MUST use Swift structured concurrency and
  respect actor isolation. Main-actor work MUST be limited to UI state changes.
- Persistence: local data MUST use platform APIs such as SwiftData, Core Data,
  UserDefaults, Keychain, or file coordination according to sensitivity and
  durability needs.
- Networking: network calls MUST have bounded timeouts, cancellation, typed
  errors, and privacy-preserving diagnostics. Sensitive values MUST never be
  logged.
- Entitlements: every entitlement MUST map to a user-visible capability or
  documented integration need.
- Distribution: release builds MUST be signed, hardened, and notarized when
  distributed outside local development.

## Development Workflow

- Specifications MUST define prioritized user journeys, acceptance criteria,
  edge cases, security/privacy implications, accessibility expectations, and
  measurable success criteria.
- Plans MUST document Swift, SwiftUI, macOS target, dependencies, persistence,
  build/test commands, entitlement changes, Liquid Glass approach, performance
  goals, and any AppKit interop justification.
- Tasks MUST be grouped by independently testable user story and include
  explicit tasks for tests, accessibility, security/privacy review, Liquid Glass
  validation, and local build verification.
- Reviews MUST reject changes that introduce avoidable custom chrome, unsafe
  entitlements, hardcoded secrets, untested security-sensitive behavior, or
  undocumented dependency risk.
- Exceptions MUST be recorded in the plan with the reason, rejected simpler
  alternatives, risk, and follow-up owner.

## Governance

This constitution supersedes conflicting project guidance for TailscaleControl.
Feature specifications, implementation plans, task lists, code reviews, and
release decisions MUST verify compliance with these principles.

Amendments require a documented change to this file, a rationale, an impact
review of affected templates and runtime guidance, and an explicit version
bump. Backward-incompatible principle removals or redefinitions require a MAJOR
version bump. New principles, new mandatory sections, or materially expanded
requirements require a MINOR version bump. Clarifications that do not change
governance requirements require a PATCH version bump.

Compliance review is mandatory at three points: before Phase 0 research, after
Phase 1 design, and before release or merge. Any violation MUST be either fixed
or recorded in Complexity Tracking with a time-bound mitigation. Unresolved
critical security issues, known high-severity dependency advisories, broken
release builds, or inaccessible primary workflows block release.

**Version**: 1.0.0 | **Ratified**: 2026-05-23 | **Last Amended**: 2026-05-23
