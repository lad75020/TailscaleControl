# Data Model: Tailscale Serve Control

## ServeEntry

Represents one Tailscale Serve item shown in the menu bar list.

Fields:
- `id`: Stable row identity derived from protocol, Tailscale-facing port, local
  service port, and parsed source line when available.
- `reportedProtocol`: Raw protocol text reported by `tailscale serve status`,
  normalized only for display casing. This value is not limited to HTTPS or
  TCP.
- `commandProtocol`: Optional command-supported protocol, currently `https` or
  `tcp`, derived separately from `reportedProtocol`.
- `tailscalePort`: Validated `PortNumber` for the Tailscale-facing port.
- `localServicePort`: Validated `PortNumber` for the local service port.
- `displayState`: `running`, `off`, `malformed`, or `unsupported`.
- `actionState`: `idle`, `starting`, `stopping`, `refreshing`, or `failed`.
- `validationIssue`: Optional non-sensitive explanation for malformed or
  unsupported entries.

Validation rules:
- Reported protocol text is preserved for display even when it is not
  command-supported.
- TCP and HTTPS are the only command-supported protocols.
- Port values must be integers in the user-port range 1...65535.
- A command-supported entry requires both Tailscale-facing and local service
  ports.
- Unsupported or malformed entries must not crash display or refresh and must
  not expose active start/stop actions.
- Start is available only when a command-supported entry is off and idle.
- Stop is available only when a command-supported entry is running and idle.

Relationships:
- Belongs to one `ServeStatus`.
- May be the target of one `ServeActionRequest` at a time.

## ServeStatus

Represents the latest known Serve list and refresh state.

Fields:
- `entries`: Ordered list of `ServeEntry` values.
- `lastSuccessfulRefresh`: Optional timestamp for the most recent successful
  status read.
- `refreshState`: `idle`, `loading`, or `failed`.
- `lastError`: Optional redacted `UserFacingError`.

Validation rules:
- A failed refresh preserves the previous `entries` value.
- Empty `entries` with successful refresh is a valid empty state.

## ServiceDeclaration

Represents user-entered values from the `+` flow before a service is started.

Fields:
- `protocol`: Command-supported protocol, limited to `https` or `tcp`.
- `tailscalePort`: `PortNumber`.
- `localServicePort`: `PortNumber`.

Validation rules:
- All fields are required.
- Ports must be integers from 1...65535.
- The pair `(protocol, tailscalePort)` must not conflict with an existing
  supported entry.
- Local service port may match another entry only if the protocol and
  Tailscale-facing port are distinct.

## ServeActionRequest

Represents a requested start or stop operation.

Fields:
- `kind`: `start` or `stop`.
- `protocol`: `https` or `tcp`; arbitrary reported protocols are display-only
  and cannot produce action requests.
- `tailscalePort`: `PortNumber`.
- `localServicePort`: Required for `start`, absent for `stop`.
- `source`: `existingEntry` or `serviceDeclaration`.

Validation rules:
- HTTPS stop maps to `tailscale serve --https=<PORT> off`.
- HTTPS start maps to
  `tailscale serve --https=<PORT1> --bg http://127.0.0.1:<PORT2>`.
- TCP stop maps to `tailscale serve --tcp=<PORT1> off`.
- TCP start maps to
  `tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>`.

## ServeActionResult

Represents command outcome after a start or stop request.

Fields:
- `request`: The original `ServeActionRequest`.
- `outcome`: `success`, `failure`, or `timedOut`.
- `userMessage`: Optional non-sensitive summary.
- `shouldRefreshStatus`: Boolean, true for successful actions.

Validation rules:
- Raw command output must not be exposed unless redacted.
- Failure does not mutate displayed status as if the action succeeded.

## UserFacingError

Represents redacted errors shown in the menu bar UI.

Fields:
- `category`: `tailscaleMissing`, `notLoggedIn`, `permissionDenied`,
  `commandFailed`, `timedOut`, `invalidDeclaration`, `parseIssue`, or
  `unknown`.
- `message`: Short non-sensitive explanation.
- `recoveryHint`: Optional user-actionable guidance.

Validation rules:
- Must not include secrets, tokens, full environment, or unredacted command
  output.
- Should preserve enough context for the user to recover.

## State Transitions

```text
ServeStatus.refreshState:
idle -> loading -> idle
idle -> loading -> failed
failed -> loading -> idle

ServeEntry.actionState:
idle -> starting -> refreshing -> idle
idle -> stopping -> refreshing -> idle
idle -> starting -> failed -> idle
idle -> stopping -> failed -> idle
```
