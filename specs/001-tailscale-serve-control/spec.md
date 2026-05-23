# Feature Specification: Tailscale Serve Control

**Feature Branch**: `001-tailscale-serve-control`

**Created**: 2026-05-23

**Status**: Draft

**Input**: User description: "A macOS Swift app that allows GUI control of Tailscale Serve processes. It reads the current status of Tailscale by using the `tailscale serve status` command. It allows the user to refresh this status at any time. It displays each Tailscale Serve process in the UI with Protocol (TCP or HTTPS), Tailscale TCP port, local service port, a start and a stop button."

## Clarifications

### Session 2026-05-23

- Q: Should new services created from the `+` button support HTTPS only, both HTTPS and TCP, or HTTPS only everywhere? → A: New `+` services support both HTTPS and TCP.
- Q: What command behavior should TCP start and stop actions use? → A: Start TCP with `tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>` and stop TCP with `tailscale serve --tcp=<PORT1> off`.
- Q: When are row start and stop controls active? → A: Start is active only when the service is currently off; stop is active only when the service is running.
- Q: Which protocol value should each row display? → A: Protocol reflects the actual service protocol reported by `tailscale serve status`, not only TCP or HTTPS.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - View active serve processes (Priority: P1)

A Mac user opens the app and sees the current Tailscale Serve processes in a
clear list so they can understand what is currently exposed through Tailscale.

**Why this priority**: Visibility is the minimum useful capability. Users must
trust that the app reflects the current Serve state before they can safely
control anything.

**Independent Test**: Can be tested by opening the app while one or more
Tailscale Serve entries exist and confirming each entry is displayed with its
reported protocol, Tailscale port, local service port, and state-appropriate
start/stop controls.

**Acceptance Scenarios**:

1. **Given** Tailscale Serve has one active HTTPS entry, **When** the user opens the app, **Then** the list shows one row with protocol HTTPS, the Tailscale port, the local service port, stop active, and start inactive.
2. **Given** Tailscale Serve has multiple entries with different reported protocols, **When** the user opens the app, **Then** each entry appears on a separate row with the protocol and port values reported by Tailscale.
3. **Given** there are no Tailscale Serve entries, **When** the user opens the app, **Then** the app shows an empty state explaining that no Serve processes are currently configured.

---

### User Story 2 - Refresh serve status on demand (Priority: P2)

A Mac user refreshes the app at any time to get the latest Tailscale Serve
state after changes happen outside the app.

**Why this priority**: Tailscale Serve can be changed from the terminal or other
tools. The app must let users resync without restarting.

**Independent Test**: Can be tested by changing Tailscale Serve state outside
the app, selecting refresh, and confirming the displayed rows update to match
the latest state.

**Acceptance Scenarios**:

1. **Given** the displayed Serve status is stale, **When** the user selects refresh, **Then** the app updates the list to show the latest Serve entries.
2. **Given** status retrieval fails, **When** the user selects refresh, **Then** the app keeps the last known list visible and shows a clear, non-sensitive error message.

---

### User Story 3 - Start and stop listed entries (Priority: P3)

A Mac user uses the start and stop controls on a listed Serve row to manage a
specific entry without manually typing terminal commands.

**Why this priority**: Control is the core workflow after the user can see and
refresh the current state.

**Independent Test**: Can be tested by selecting start or stop for a displayed
row and confirming the row state updates after the action completes.

**Acceptance Scenarios**:

1. **Given** a listed Serve entry is running, **When** the user selects stop for that row, **Then** the app requests the stop action for that specific entry and refreshes the displayed state.
2. **Given** a listed Serve entry is currently off, **When** the user selects start for that row, **Then** the app requests the start action for that specific entry and refreshes the displayed state.
3. **Given** a start or stop action fails, **When** the app receives the failure, **Then** the app shows a clear, non-sensitive error and does not misrepresent the row as successfully changed.

---

### User Story 4 - Declare and start a new service (Priority: P2)

A Mac user selects the `+` control, enters a protocol, Tailscale-facing port,
and local service port, then starts the new service from the app.

**Why this priority**: Users need to add a service without switching to a
terminal, and this is the natural companion to viewing and refreshing status.

**Independent Test**: Can be tested by adding a new service with protocol,
Tailscale-facing port, and local service port, then confirming it appears in the
refreshed Serve list after it starts.

**Acceptance Scenarios**:

1. **Given** the user enters HTTPS, Tailscale port 443, and local port 3000, **When** the user starts the service, **Then** the app requests a new HTTPS Serve entry from Tailscale port 443 to local port 3000 and refreshes the list.
2. **Given** the user enters TCP, a Tailscale-facing port, and a local service port, **When** the user starts the service, **Then** the app requests a new TCP Serve entry from the Tailscale-facing port to the local service port and refreshes the list.
3. **Given** the user enters an invalid protocol or port value, **When** the user tries to start the service, **Then** the app prevents the action and explains which value must be corrected.

---

### Edge Cases

- Tailscale is not installed or cannot be found.
- Tailscale is installed but the user is not logged in.
- Status retrieval returns no Serve entries.
- Status retrieval is slow, interrupted, or fails.
- A Serve entry uses an unsupported or unrecognized protocol.
- A row has missing or malformed port information.
- A running service row must keep start inactive while stop remains active.
- An off service row must keep stop inactive while start remains active.
- The user refreshes while a start or stop action is already in progress.
- The Serve state changes outside the app during a start or stop action.
- Multiple rows expose the same local service port through different protocols or Tailscale ports.
- The user attempts to declare a new service with a duplicate protocol and Tailscale-facing port.
- The user attempts to declare a new TCP service with invalid or conflicting port values.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The app MUST read the current Tailscale Serve status when the user opens the app.
- **FR-002**: The app MUST provide a refresh control that the user can activate at any time.
- **FR-003**: The app MUST display each discovered Tailscale Serve entry as a separate row.
- **FR-004**: Each row MUST show the actual service protocol reported by `tailscale serve status`, including protocols other than TCP or HTTPS when present.
- **FR-005**: Each row MUST show the Tailscale-facing port for the Serve entry.
- **FR-006**: Each row MUST show the local service port for the Serve entry.
- **FR-007**: Each row MUST include a start control and a stop control for that specific Serve entry.
- **FR-007a**: The start control MUST be active only when the service is currently off.
- **FR-007b**: The stop control MUST be active only when the service is currently running.
- **FR-008**: The app MUST refresh the displayed Serve status after a successful start or stop action.
- **FR-009**: The app MUST show a clear empty state when no Tailscale Serve entries are present.
- **FR-010**: The app MUST show a clear, non-sensitive error message when status refresh, start, or stop cannot be completed.
- **FR-011**: The app MUST prevent duplicate or conflicting actions on the same row while an action for that row is already in progress.
- **FR-012**: The app MUST preserve the last successfully loaded status while a refresh is pending or when a refresh fails.
- **FR-013**: The app MUST distinguish unsupported or malformed Serve entries from start/stop-supported TCP and HTTPS entries without crashing.
- **FR-014**: The app MUST avoid displaying sensitive command output beyond the protocol, Tailscale port, local service port, and user-actionable error summary.
- **FR-015**: The app MUST provide a `+` control for declaring a new service.
- **FR-016**: The new service flow MUST collect protocol, Tailscale-facing port, and local service port.
- **FR-017**: The new service flow MUST support both HTTPS and TCP protocols.
- **FR-018**: For HTTPS entries, the app MUST stop a service using the `tailscale serve --https=<PORT> off` command pattern.
- **FR-019**: For HTTPS entries, the app MUST start a service using the `tailscale serve --https=<PORT1> --bg http://127.0.0.1:<PORT2>` command pattern.
- **FR-020**: For TCP entries, the app MUST stop a service using the `tailscale serve --tcp=<PORT1> off` command pattern.
- **FR-021**: For TCP entries, the app MUST start a service using the `tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>` command pattern.
- **FR-022**: The app MUST validate that protocol and port values are present and well-formed before requesting a new service start.

### Constitution-Aligned Requirements *(mandatory for this project)*

- **PAR-001**: Feature MUST target macOS 26.0+ as a native Swift and SwiftUI experience.
- **PAR-002**: Feature MUST identify required permissions for reading Tailscale status and controlling Serve entries.
- **PAR-003**: Feature MUST use standard SwiftUI Liquid Glass surfaces unless a custom row action surface is justified during planning.
- **PAR-004**: Feature MUST support keyboard navigation, pointer interaction, VoiceOver labels for row fields and controls, legible contrast, reduced motion, and text fitting at supported window sizes.
- **PAR-005**: Feature MUST exclude sensitive command output from logs and user-visible errors.
- **PAR-006**: Feature MUST keep status refresh and start/stop actions from blocking ordinary UI interaction.
- **PAR-007**: Feature MUST provide acceptance evidence through automated tests or documented manual checks for status display, refresh, action failure, empty state, and accessibility behavior.

### Key Entities *(include if feature involves data)*

- **Serve Entry**: A Tailscale Serve item shown to the user, including reported protocol, Tailscale-facing port, local service port, running/off state, availability of start/stop actions, current row action state, and any non-sensitive validation issue.
- **Serve Status**: The collection of Serve entries and the time or result state of the most recent successful status read.
- **Serve Action Result**: The outcome of a requested start or stop action, including success, failure summary, and whether the display should refresh.
- **Service Declaration**: User-entered values for a new service, including protocol, Tailscale-facing port, and local service port.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Users can view the current Serve list within 3 seconds of opening the app when Tailscale responds normally.
- **SC-002**: Users can manually refresh the displayed Serve status in one action.
- **SC-003**: 100% of Serve entries display the reported protocol, Tailscale port, local service port, and row-level start and stop controls with active state matching running/off status.
- **SC-004**: After a successful start or stop action, the displayed status updates without requiring the user to restart the app.
- **SC-005**: When status retrieval or a row action fails, users receive a clear error message while the app remains usable.
- **SC-006**: A keyboard-only user can reach refresh, every displayed row, and each row's start and stop controls.
- **SC-007**: Users can declare and start a new service by entering protocol, Tailscale-facing port, and local service port in one flow.

## Assumptions

- The user has Tailscale installed on the Mac and has permission to view and manage Tailscale Serve for their current account.
- The user meant `tailscale serve status`; the misspelled `tailscale serve staus` in the request is treated as a typo.
- The first version manages Serve entries discoverable from current Tailscale Serve status and user-declared services created from the `+` flow.
- User-declared services may use HTTPS or TCP.
- Start and stop actions apply to a specific listed entry and are followed by a status refresh.
- The app does not store Tailscale credentials or tokens.
- Required macOS permissions and Tailscale privileges are acceptable for local desktop use.
