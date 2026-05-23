---

description: "Task list template for feature implementation"
---

# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`

**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: Constitution gates require the smallest useful automated coverage for
each implemented user journey. Include XCTest, Swift Testing, XCUITest, or
documented manual checks when automation is not practical.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions

- **Single project**: `src/`, `tests/` at repository root
- **Web app**: `backend/src/`, `frontend/src/`
- **Mobile**: `api/src/`, `ios/src/` or `android/src/`
- **macOS app**: `TailscaleControl/`, `TailscaleControlTests/`, `TailscaleControlUITests/`
- **Swift Package app**: `Sources/`, `Tests/`
- Paths shown below assume a macOS SwiftUI app - adjust based on plan.md structure

<!--
  ============================================================================
  IMPORTANT: The tasks below are SAMPLE TASKS for illustration purposes only.

  The /speckit-tasks command MUST replace these with actual tasks based on:
  - User stories from spec.md (with their priorities P1, P2, P3...)
  - Feature requirements from plan.md
  - Entities from data-model.md
  - Endpoints from contracts/

  Tasks MUST be organized by user story so each story can be:
  - Implemented independently
  - Tested independently
  - Delivered as an MVP increment

  DO NOT keep these sample tasks in the generated tasks.md file.
  ============================================================================
-->

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [ ] T001 Create project structure per implementation plan
- [ ] T002 Initialize Swift/SwiftUI macOS 26.0+ project dependencies
- [ ] T003 [P] Configure Swift formatting, linting, and static analysis tools
- [ ] T004 [P] Configure baseline test targets for XCTest, Swift Testing, or XCUITest

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

Examples of foundational tasks (adjust based on your project):

- [ ] T005 Setup persistence or secure storage foundation if required
- [ ] T006 [P] Configure least-privilege entitlements and privacy usage descriptions
- [ ] T007 [P] Establish native SwiftUI navigation, toolbar, search, settings, and window structure
- [ ] T008 Create base models/entities that all stories depend on
- [ ] T009 Configure typed error handling and privacy-preserving logging infrastructure
- [ ] T010 Setup environment configuration and dependency audit process

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - [Title] (Priority: P1) 🎯 MVP

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 1 ⚠️

> **NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T011 [P] [US1] Unit or integration test for [behavior] in TailscaleControlTests/[name]Tests.swift
- [ ] T012 [P] [US1] UI journey test or documented manual check for [journey] in TailscaleControlUITests/[name]UITests.swift

### Implementation for User Story 1

- [ ] T013 [P] [US1] Create [Entity1] model in TailscaleControl/Models/[Entity1].swift
- [ ] T014 [P] [US1] Create [Entity2] model in TailscaleControl/Models/[Entity2].swift
- [ ] T015 [US1] Implement [Service] in TailscaleControl/Services/[Service].swift (depends on T013, T014)
- [ ] T016 [US1] Implement SwiftUI feature surface in TailscaleControl/Features/[Feature]/[View].swift
- [ ] T017 [US1] Add validation, typed errors, and privacy-preserving logging
- [ ] T018 [US1] Validate accessibility, keyboard, pointer, VoiceOver, contrast, reduced motion, and text fitting
- [ ] T019 [US1] Validate Liquid Glass behavior using standard SwiftUI surfaces or justified custom glassEffect usage

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

## Phase 4: User Story 2 - [Title] (Priority: P2)

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 2 ⚠️

- [ ] T020 [P] [US2] Unit or integration test for [behavior] in TailscaleControlTests/[name]Tests.swift
- [ ] T021 [P] [US2] UI journey test or documented manual check for [journey] in TailscaleControlUITests/[name]UITests.swift

### Implementation for User Story 2

- [ ] T022 [P] [US2] Create [Entity] model in TailscaleControl/Models/[Entity].swift
- [ ] T023 [US2] Implement [Service] in TailscaleControl/Services/[Service].swift
- [ ] T024 [US2] Implement SwiftUI feature surface in TailscaleControl/Features/[Feature]/[View].swift
- [ ] T025 [US2] Integrate with User Story 1 components if needed while preserving independent testability
- [ ] T026 [US2] Validate security/privacy, accessibility, performance, and Liquid Glass acceptance criteria

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently

---

## Phase 5: User Story 3 - [Title] (Priority: P3)

**Goal**: [Brief description of what this story delivers]

**Independent Test**: [How to verify this story works on its own]

### Tests for User Story 3 ⚠️

- [ ] T027 [P] [US3] Unit or integration test for [behavior] in TailscaleControlTests/[name]Tests.swift
- [ ] T028 [P] [US3] UI journey test or documented manual check for [journey] in TailscaleControlUITests/[name]UITests.swift

### Implementation for User Story 3

- [ ] T029 [P] [US3] Create [Entity] model in TailscaleControl/Models/[Entity].swift
- [ ] T030 [US3] Implement [Service] in TailscaleControl/Services/[Service].swift
- [ ] T031 [US3] Implement SwiftUI feature surface in TailscaleControl/Features/[Feature]/[View].swift
- [ ] T032 [US3] Validate security/privacy, accessibility, performance, and Liquid Glass acceptance criteria

**Checkpoint**: All user stories should now be independently functional

---

[Add more user story phases as needed, following the same pattern]

---

## Phase N: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [ ] TXXX [P] Documentation updates in docs/
- [ ] TXXX Code cleanup and refactoring
- [ ] TXXX Performance optimization across all stories
- [ ] TXXX [P] Additional unit/UI tests in TailscaleControlTests/ or TailscaleControlUITests/
- [ ] TXXX Security hardening, entitlement review, and dependency advisory check
- [ ] TXXX Accessibility audit for keyboard, pointer, VoiceOver, contrast, reduced motion, and text fitting
- [ ] TXXX Liquid Glass review for standard SwiftUI surfaces, semantic tint, and justified custom glassEffect usage
- [ ] TXXX Local macOS build, signing/hardened runtime/notarization readiness check
- [ ] TXXX Run quickstart.md validation

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - User stories can then proceed in parallel (if staffed)
  - Or sequentially in priority order (P1 → P2 → P3)
- **Polish (Final Phase)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) - May integrate with US1 but should be independently testable
- **User Story 3 (P3)**: Can start after Foundational (Phase 2) - May integrate with US1/US2 but should be independently testable

### Within Each User Story

- Tests MUST be written and FAIL before implementation unless the plan documents
  why a specific check cannot be automated
- Models before services
- Services before endpoints
- Core implementation before integration
- Story complete before moving to next priority

### Parallel Opportunities

- All Setup tasks marked [P] can run in parallel
- All Foundational tasks marked [P] can run in parallel (within Phase 2)
- Once Foundational phase completes, all user stories can start in parallel (if team capacity allows)
- All tests for a user story marked [P] can run in parallel
- Models within a story marked [P] can run in parallel
- Different user stories can be worked on in parallel by different team members

---

## Parallel Example: User Story 1

```bash
# Launch all tests for User Story 1 together:
Task: "Unit or integration test for [behavior] in TailscaleControlTests/[name]Tests.swift"
Task: "UI journey test or documented manual check for [journey] in TailscaleControlUITests/[name]UITests.swift"

# Launch all models for User Story 1 together:
Task: "Create [Entity1] model in TailscaleControl/Models/[Entity1].swift"
Task: "Create [Entity2] model in TailscaleControl/Models/[Entity2].swift"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently
5. Deploy/demo if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently → Deploy/Demo
4. Add User Story 3 → Test independently → Deploy/Demo
5. Each story adds value without breaking previous stories

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: User Story 1
   - Developer B: User Story 2
   - Developer C: User Story 3
3. Stories complete and integrate independently

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Verify tests fail before implementing
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
