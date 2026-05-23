# Contract: Menu Bar UI

## Purpose

Defines the user-facing menu bar surface for the Tailscale Serve Control
feature.

## App Presence

- The app appears in the macOS menu bar.
- The app does not appear in the Dock.
- The primary interface opens from the menu bar icon.

## Menu Contents

The opened menu surface contains:
- Status summary or empty state.
- Refresh control.
- `+` control for declaring a new service.
- One row per supported or explainable Tailscale Serve entry.
- Non-sensitive error message area when needed.

## Serve Entry Row

Each row exposes the following information:
- Protocol: the actual protocol text reported by `tailscale serve status`,
  including protocols other than TCP or HTTPS.
- Tailscale-facing port.
- Local service port.
- Start control.
- Stop control.

Row interaction rules:
- Start is active only when the service is currently off, has valid port data,
  uses command-supported HTTPS or TCP, and has no row action in progress.
- Stop is active only when the service is currently running, has valid port
  data, uses command-supported HTTPS or TCP, and has no row action in progress.
- Unsupported reported protocols and malformed rows remain visible but expose
  no active start or stop action.
- While a row action is in progress, duplicate actions for that row are not
  available.
- A failed row action leaves the previously displayed status intact.
- A successful row action requests status refresh.

## New Service Declaration

The `+` control opens a compact declaration flow with:
- Protocol selector limited to HTTPS or TCP.
- Tailscale-facing port field.
- Local service port field.
- Start action.
- Cancel or dismiss action.

Validation rules:
- Missing values are identified before start.
- Non-integer ports are rejected before start.
- Ports outside 1...65535 are rejected before start.
- Duplicate `(protocol, Tailscale-facing port)` conflicts are identified before
  start when current status is available.

## Error and Permission Semantics

- Missing Tailscale, not logged in, permission denied, command failure,
  timeout, invalid declaration, parse issue, and unknown failures are distinct
  user-facing error categories.
- User-visible errors summarize recovery without exposing raw stdout, stderr,
  paths, environment values, tokens, or command internals.

## Accessibility

- Refresh, `+`, start, stop, protocol, Tailscale-facing port, and local service
  port controls have VoiceOver labels.
- Keyboard-only users can reach refresh, each row, each row action, and the new
  service declaration flow.
- Text remains legible with larger accessibility text where supported.
- Reduced motion users are not required to rely on animation to understand
  refresh or action state.
