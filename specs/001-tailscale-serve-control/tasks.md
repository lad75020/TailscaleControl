# Tasks: Tailscale Serve Control

**Input**: Design documents from `/specs/001-tailscale-serve-control/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/, quickstart.md, checklists/protocol-actions.md

**Tests**: The constitution and plan require automated coverage for parser, command builder, validation, state transitions, and documented UI/accessibility checks where menu bar automation is brittle.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story. The focused protocol/action checklist is reflected in setup, foundational, story, and polish tasks but remains a requirements-quality review artifact rather than an implementation test suite.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3, US4)
- Include exact file paths in descriptions

## Path Conventions

- **macOS app**: `TailscaleControl/`, `TailscaleControlTests/`, `TailscaleControlUITests/`
- **Feature docs**: `specs/001-tailscale-serve-control/`

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the native macOS menu bar project skeleton and shared documentation hooks.

- [X] T001 Create Xcode macOS app project `TailscaleControl.xcodeproj` with app target `TailscaleControl` and test targets `TailscaleControlTests` and `TailscaleControlUITests`
- [X] T002 Configure `TailscaleControl/App/AppInfo.plist` with macOS 26.0 deployment target metadata and `LSUIElement=true`
- [X] T003 Configure Swift 6 language mode, Apple Swift 6.3.x toolchain assumptions, hardened runtime, and no App Sandbox in `TailscaleControl.xcodeproj`
- [X] T004 [P] Create source directories `TailscaleControl/App`, `TailscaleControl/Features/ServeControl`, `TailscaleControl/Models`, `TailscaleControl/Services`, `TailscaleControl/Shared`, and `TailscaleControl/Resources`
- [X] T005 [P] Create test directories and placeholder test files in `TailscaleControlTests/ServeParserTests.swift`, `TailscaleControlTests/CommandBuilderTests.swift`, `TailscaleControlTests/PortValidationTests.swift`, `TailscaleControlTests/ServeControlStateTests.swift`, and `TailscaleControlUITests/ServeMenuUITests.swift`
- [X] T006 [P] Add build/test command notes and Tailscale prerequisites from quickstart to `README.md`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared models, validation, command safety, and app shell required before any user story work.

**CRITICAL**: No user story work can begin until this phase is complete.

- [X] T007 [P] Define `PortNumber` parsing, validation, display formatting, and duplicate port-pair helpers in `TailscaleControl/Shared/PortValidation.swift`
- [X] T008 [P] Define reported-protocol and command-protocol types that preserve arbitrary `tailscale serve status` protocol text while limiting actions to HTTPS/TCP in `TailscaleControl/Models/ServeEntry.swift`
- [X] T009 [P] Define `ServeEntry`, `ServeStatus`, `ServeActionRequest`, `ServeActionResult`, and `ServiceDeclaration` in `TailscaleControl/Models/ServeEntry.swift`, `TailscaleControl/Models/ServeStatus.swift`, `TailscaleControl/Models/ServeActionResult.swift`, and `TailscaleControl/Models/ServiceDeclaration.swift`
- [X] T010 [P] Define redacted user-facing error categories including `tailscaleMissing`, `notLoggedIn`, `permissionDenied`, `commandFailed`, `timedOut`, `invalidDeclaration`, `parseIssue`, and `unknown` in `TailscaleControl/Shared/AppError.swift`
- [X] T011 [P] Implement command output redaction helpers that remove raw stdout, stderr, paths, environment values, and token-like strings in `TailscaleControl/Shared/Redaction.swift`
- [X] T012 [P] Add port validation unit tests for valid ports, missing values, non-integers, out-of-range values, and duplicate `(protocol, tailscalePort)` conflicts in `TailscaleControlTests/PortValidationTests.swift`
- [X] T013 [P] Add command builder tests for all allowed HTTPS/TCP start and stop command patterns, invalid-port rejection, and unsupported reported-protocol rejection in `TailscaleControlTests/CommandBuilderTests.swift`
- [X] T014 [P] Add redaction and error mapping tests for missing binary, permission denied, command failure, timeout, and unknown failures in `TailscaleControlTests/CommandBuilderTests.swift`
- [X] T015 Implement fixed-allowlist command construction for status, HTTPS start/stop, and TCP start/stop in `TailscaleControl/Services/TailscaleServeService.swift`
- [X] T016 Implement process execution with no shell, executable resolution, permission-denied mapping, 10-second timeout, cancellation, and redacted failure mapping in `TailscaleControl/Services/TailscaleCommandRunner.swift`
- [X] T017 Create menu bar app entry point with SwiftUI `MenuBarExtra` in `TailscaleControl/App/TailscaleControlApp.swift`
- [X] T018 Create observable Serve control state container with refresh/action state transitions in `TailscaleControl/Features/ServeControl/ServeControlViewModel.swift`
- [X] T019 Document the deliberate App Sandbox exception and bounded mitigations in `README.md`

**Checkpoint**: Foundation ready; user story implementation can now begin.

---

## Phase 3: User Story 1 - View Active Serve Processes (Priority: P1) MVP

**Goal**: Opening the menu bar app shows current Tailscale Serve entries with reported protocol, Tailscale-facing port, local service port, and row controls.

**Independent Test**: Open the menu bar app with existing Serve entries and confirm each entry is represented with the protocol text reported by Tailscale; with no entries, confirm an empty state is specified and reachable.

### Tests for User Story 1

- [X] T020 [P] [US1] Add parser tests for HTTPS entries, TCP entries, multiple entries, empty status, malformed rows, and arbitrary non-HTTPS/TCP reported protocols in `TailscaleControlTests/ServeParserTests.swift`
- [X] T021 [P] [US1] Add state tests for initial loading, successful status load, empty status, failed refresh preserving last known status, permission-denied status failure, and redacted error mapping in `TailscaleControlTests/ServeControlStateTests.swift`
- [X] T022 [P] [US1] Add menu bar display UI test or documented manual check for no Dock icon, menu bar presence, reported protocol text, row fields, empty state, and VoiceOver labels in `TailscaleControlUITests/ServeMenuUITests.swift`
- [X] T023 [P] [US1] Add initial-status visibility timing test or documented manual check for the 3-second success criterion in `specs/001-tailscale-serve-control/quickstart.md`

### Implementation for User Story 1

- [X] T024 [US1] Implement tolerant `tailscale serve status` parsing into `ServeStatus` and `ServeEntry` while preserving reported protocol text in `TailscaleControl/Services/TailscaleServeParser.swift`
- [X] T025 [US1] Derive supported HTTPS/TCP command capability separately from displayed reported protocol in `TailscaleControl/Models/ServeEntry.swift`
- [X] T026 [US1] Implement status refresh service method in `TailscaleControl/Services/TailscaleServeService.swift`
- [X] T027 [US1] Implement initial status load and preserve-last-known-status behavior in `TailscaleControl/Features/ServeControl/ServeControlViewModel.swift`
- [X] T028 [US1] Implement menu content container with status summary, empty state, loading state, and error area in `TailscaleControl/Features/ServeControl/ServeMenuView.swift`
- [X] T029 [US1] Implement serve entry row fields that display the actual reported protocol, Tailscale-facing port, local service port, and placeholder start/stop controls in `TailscaleControl/Features/ServeControl/ServeRowView.swift`
- [X] T030 [US1] Add accessibility labels for reported protocol, Tailscale-facing port, local service port, and row controls in `TailscaleControl/Features/ServeControl/ServeRowView.swift`

**Checkpoint**: US1 is independently functional and demonstrates the MVP.

---

## Phase 4: User Story 2 - Refresh Serve Status On Demand (Priority: P2)

**Goal**: The user can refresh displayed Tailscale Serve status at any time without restarting the app.

**Independent Test**: Change Tailscale Serve state outside the app, activate refresh, and confirm the displayed list updates or preserves last known state with a non-sensitive error.

### Tests for User Story 2

- [X] T031 [P] [US2] Add state tests for manual refresh success, manual refresh failure, refresh while status is stale, refresh while a row action is in progress, and refresh preserving reported protocol text in `TailscaleControlTests/ServeControlStateTests.swift`
- [X] T032 [P] [US2] Add UI test or documented manual check for keyboard-accessible refresh, visible refresh progress, preserved rows during failure, and redacted refresh error text in `TailscaleControlUITests/ServeMenuUITests.swift`

### Implementation for User Story 2

- [X] T033 [US2] Add refresh command handling and cancellation-safe refresh task management in `TailscaleControl/Features/ServeControl/ServeControlViewModel.swift`
- [X] T034 [US2] Add refresh control with progress and duplicate-refresh handling in `TailscaleControl/Features/ServeControl/ServeMenuView.swift`
- [X] T035 [US2] Add redacted refresh failure messaging that does not expose raw command output in `TailscaleControl/Features/ServeControl/ServeMenuView.swift`

**Checkpoint**: US1 and US2 work independently; refresh does not require app restart.

---

## Phase 5: User Story 4 - Declare and Start a New Service (Priority: P2)

**Goal**: The user can select `+`, enter protocol, Tailscale-facing port, and local service port, then start a new HTTPS or TCP service.

**Independent Test**: Add a valid HTTPS declaration and a valid TCP declaration, confirm command construction is correct, and confirm invalid values are rejected before a command request.

### Tests for User Story 4

- [X] T036 [P] [US4] Add service declaration validation tests for HTTPS, TCP, missing fields, invalid ports, duplicate protocol/port conflicts, and local-port reuse rules in `TailscaleControlTests/PortValidationTests.swift`
- [X] T037 [P] [US4] Add state tests for opening declaration flow, rejecting invalid declaration, successful HTTPS start, successful TCP start, failed declaration start, and post-success refresh in `TailscaleControlTests/ServeControlStateTests.swift`
- [X] T038 [P] [US4] Add UI test or documented manual check for `+` flow fields, protocol selector, start/cancel actions, validation messages, keyboard access, and VoiceOver labels in `TailscaleControlUITests/ServeMenuUITests.swift`

### Implementation for User Story 4

- [X] T039 [US4] Implement `ServiceDeclaration` validation and duplicate detection against current status in `TailscaleControl/Models/ServiceDeclaration.swift`
- [X] T040 [US4] Implement HTTPS and TCP start action requests from declarations in `TailscaleControl/Services/TailscaleServeService.swift`
- [X] T041 [US4] Add declaration flow state and start-new-service action handling in `TailscaleControl/Features/ServeControl/ServeControlViewModel.swift`
- [X] T042 [US4] Implement `+` button and declaration presentation in `TailscaleControl/Features/ServeControl/ServeMenuView.swift`
- [X] T043 [US4] Implement protocol selector, Tailscale-facing port field, local service port field, validation messages, start, and cancel actions in `TailscaleControl/Features/ServeControl/ServiceDeclarationView.swift`
- [X] T044 [US4] Add accessibility labels and text fitting behavior for declaration controls in `TailscaleControl/Features/ServeControl/ServiceDeclarationView.swift`

**Checkpoint**: New HTTPS and TCP services can be declared and started from the menu bar flow.

---

## Phase 6: User Story 3 - Start and Stop Listed Entries (Priority: P3)

**Goal**: The user can start or stop a specific listed Serve entry and see refreshed status after success.

**Independent Test**: Select start or stop on a displayed row and confirm the correct command request is made, start is active only when the service is off, stop is active only when running, duplicate row actions are blocked, and failures do not falsely update status.

### Tests for User Story 3

- [X] T045 [P] [US3] Add command builder tests for existing-entry HTTPS stop, HTTPS start, TCP stop, TCP start, and unsupported reported-protocol action rejection in `TailscaleControlTests/CommandBuilderTests.swift`
- [X] T046 [P] [US3] Add row action state tests for running rows enabling stop only, off rows enabling start only, malformed rows disabling both controls, unsupported action protocols disabling both controls, duplicate action prevention, and post-success refresh in `TailscaleControlTests/ServeControlStateTests.swift`
- [X] T047 [P] [US3] Add UI test or documented manual check for row-level start/stop active states, disabled in-progress state, failure message, and keyboard access in `TailscaleControlUITests/ServeMenuUITests.swift`

### Implementation for User Story 3

- [X] T048 [US3] Implement existing-entry start and stop command requests for supported HTTPS/TCP entries in `TailscaleControl/Services/TailscaleServeService.swift`
- [X] T049 [US3] Implement row action availability rules from running/off state, malformed state, unsupported command protocol, and in-progress action state in `TailscaleControl/Models/ServeEntry.swift`
- [X] T050 [US3] Implement row action locking, start/stop dispatch, failure mapping, and post-success refresh in `TailscaleControl/Features/ServeControl/ServeControlViewModel.swift`
- [X] T051 [US3] Wire row-level start and stop buttons to view model actions and active-state rules in `TailscaleControl/Features/ServeControl/ServeRowView.swift`
- [X] T052 [US3] Add row-level progress, disabled-state explanation, and redacted action failure display in `TailscaleControl/Features/ServeControl/ServeRowView.swift`

**Checkpoint**: All user stories are independently functional.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Validate release posture, docs, accessibility, Liquid Glass, and command safety across all stories.

- [X] T053 [P] Resolve protocol/action checklist documentation drift by updating reported-protocol display, HTTPS/TCP command support, row active-state, and permission semantics in `specs/001-tailscale-serve-control/data-model.md`, `specs/001-tailscale-serve-control/contracts/menu-bar-ui-contract.md`, and `specs/001-tailscale-serve-control/checklists/protocol-actions.md`
- [X] T054 [P] Run and document `xcodebuild -scheme TailscaleControl -destination 'platform=macOS' build` result in `specs/001-tailscale-serve-control/quickstart.md`
- [X] T055 [P] Run and document `xcodebuild -scheme TailscaleControl -destination 'platform=macOS' test` result in `specs/001-tailscale-serve-control/quickstart.md`
- [X] T056 [P] Review command boundary for no shell execution, fixed allowlist, timeout, cancellation, permission-denied handling, and redaction in `TailscaleControl/Services/TailscaleCommandRunner.swift`
- [X] T057 [P] Review menu bar UI for standard SwiftUI controls, Liquid Glass compatibility, no custom opaque backgrounds, and no unnecessary AppKit interop in `TailscaleControl/Features/ServeControl/ServeMenuView.swift`
- [X] T058 [P] Complete accessibility pass for keyboard navigation, VoiceOver labels, contrast, reduced motion, and text fitting in `TailscaleControlUITests/ServeMenuUITests.swift`
- [X] T059 [P] Verify release settings for no Dock icon, hardened runtime, App Sandbox exception, signing, and notarization readiness in `TailscaleControl.xcodeproj`
- [X] T060 Update user-facing documentation for menu bar usage, Tailscale prerequisites, App Sandbox exception, and supported HTTPS/TCP command behavior in `README.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies.
- **Foundational (Phase 2)**: Depends on Setup; blocks all user stories.
- **User Story 1 (Phase 3)**: Depends on Foundation; MVP.
- **User Story 2 (Phase 4)**: Depends on Foundation and can build on US1 display state.
- **User Story 4 (Phase 5)**: Depends on Foundation and benefits from US1/US2 status refresh behavior.
- **User Story 3 (Phase 6)**: Depends on Foundation and row UI from US1; can reuse refresh behavior from US2.
- **Polish (Phase 7)**: Depends on all desired user stories.

### User Story Dependencies

- **US1 View active serve processes (P1)**: MVP; no dependency on other stories after Foundation.
- **US2 Refresh serve status on demand (P2)**: Uses the same status service and view model as US1.
- **US4 Declare and start a new service (P2)**: Uses command builders and refresh behavior; can be developed after Foundation but integrates best after US2.
- **US3 Start and stop listed entries (P3)**: Uses row UI from US1 and refresh behavior from US2.

### Within Each User Story

- Tests first, before implementation.
- Models and validation before services.
- Services before view model integration.
- View model before SwiftUI control wiring.
- Story complete before moving to the next priority unless work is parallelized by separate files.

## Parallel Opportunities

- Setup directory, test placeholder, and README tasks T004-T006 can run in parallel after T001-T003.
- Foundational type, error, redaction, validation, and command tests T007-T014 can run in parallel.
- US1 tests T020-T023 can run in parallel before implementation.
- US2 tests T031-T032 can run in parallel.
- US4 tests T036-T038 can run in parallel.
- US3 tests T045-T047 can run in parallel.
- Polish tasks T053-T059 can run in parallel after implementation is complete.

## Parallel Example: User Story 1

```bash
Task: "Add parser tests for HTTPS entries, TCP entries, multiple entries, empty status, malformed rows, and arbitrary non-HTTPS/TCP reported protocols in TailscaleControlTests/ServeParserTests.swift"
Task: "Add state tests for initial loading, successful status load, empty status, failed refresh preserving last known status, permission-denied status failure, and redacted error mapping in TailscaleControlTests/ServeControlStateTests.swift"
Task: "Add menu bar display UI test or documented manual check for no Dock icon, menu bar presence, reported protocol text, row fields, empty state, and VoiceOver labels in TailscaleControlUITests/ServeMenuUITests.swift"
Task: "Add initial-status visibility timing test or documented manual check for the 3-second success criterion in specs/001-tailscale-serve-control/quickstart.md"
```

## Parallel Example: User Story 2

```bash
Task: "Add state tests for manual refresh success, manual refresh failure, refresh while status is stale, refresh while a row action is in progress, and refresh preserving reported protocol text in TailscaleControlTests/ServeControlStateTests.swift"
Task: "Add UI test or documented manual check for keyboard-accessible refresh, visible refresh progress, preserved rows during failure, and redacted refresh error text in TailscaleControlUITests/ServeMenuUITests.swift"
```

## Parallel Example: User Story 4

```bash
Task: "Add service declaration validation tests for HTTPS, TCP, missing fields, invalid ports, duplicate protocol/port conflicts, and local-port reuse rules in TailscaleControlTests/PortValidationTests.swift"
Task: "Add state tests for opening declaration flow, rejecting invalid declaration, successful HTTPS start, successful TCP start, failed declaration start, and post-success refresh in TailscaleControlTests/ServeControlStateTests.swift"
Task: "Add UI test or documented manual check for + flow fields, protocol selector, start/cancel actions, validation messages, keyboard access, and VoiceOver labels in TailscaleControlUITests/ServeMenuUITests.swift"
```

## Parallel Example: User Story 3

```bash
Task: "Add command builder tests for existing-entry HTTPS stop, HTTPS start, TCP stop, TCP start, and unsupported reported-protocol action rejection in TailscaleControlTests/CommandBuilderTests.swift"
Task: "Add row action state tests for running rows enabling stop only, off rows enabling start only, malformed rows disabling both controls, unsupported action protocols disabling both controls, duplicate action prevention, and post-success refresh in TailscaleControlTests/ServeControlStateTests.swift"
Task: "Add UI test or documented manual check for row-level start/stop active states, disabled in-progress state, failure message, and keyboard access in TailscaleControlUITests/ServeMenuUITests.swift"
```

## Implementation Strategy

### MVP First (US1 Only)

1. Complete Phase 1: Setup.
2. Complete Phase 2: Foundation.
3. Complete Phase 3: US1 view active Serve processes.
4. Stop and validate status parsing, menu bar display, empty state, reported protocol display, 3-second visibility, and no Dock icon.

### Incremental Delivery

1. Deliver US1 to show current status.
2. Add US2 to refresh status on demand.
3. Add US4 to declare and start new HTTPS/TCP services.
4. Add US3 to start/stop listed entries with correct active-state rules.
5. Complete cross-cutting release, security, accessibility, and Liquid Glass checks.

### Validation Before Release

1. Run all parser, command builder, validation, and state tests.
2. Run or document menu bar UI checks from quickstart.
3. Verify 100% of rows display the reported protocol, ports, and correct start/stop active states.
4. Verify no raw command output or sensitive environment data appears in logs or UI.
5. Verify hardened runtime, no Dock icon, App Sandbox exception, and signing/notarization readiness.
