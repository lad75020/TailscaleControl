# Contract: Tailscale Command Boundary

## Purpose

Defines the only Tailscale command shapes the app may construct and execute.
All commands are executed without a shell and with prevalidated arguments.

## Executable Resolution

- Preferred executable name: `tailscale`.
- Resolution order:
  1. User-configured absolute path if a future settings flow adds one.
  2. Common install paths such as `/usr/local/bin/tailscale`,
     `/opt/homebrew/bin/tailscale`, and `/Applications/Tailscale.app/Contents/MacOS/Tailscale`.
  3. Process environment PATH only for development builds.
- If no executable is found, return `tailscaleMissing`.

## Status Command

Request:

```text
tailscale serve status
```

Expected result:
- Exit code 0: parse standard output into `ServeStatus`.
- Non-zero exit: return `commandFailed` with redacted summary.
- Timeout: return `timedOut` and preserve last known status.

## HTTPS Stop Command

Request:

```text
tailscale serve --https=<PORT> off
```

Validation:
- `<PORT>` is the Tailscale-facing HTTPS port from a supported entry.

Expected result:
- Exit code 0: request status refresh.
- Non-zero exit: keep previous display state and show redacted error.

## HTTPS Start Command

Request:

```text
tailscale serve --https=<PORT1> --bg http://127.0.0.1:<PORT2>
```

Validation:
- `<PORT1>` is the Tailscale-facing HTTPS port.
- `<PORT2>` is the local service port.
- Both ports are integers from 1...65535.

Expected result:
- Exit code 0: request status refresh.
- Non-zero exit: keep previous display state and show redacted error.

## TCP Stop Command

Request:

```text
tailscale serve --tcp=<PORT1> off
```

Validation:
- `<PORT1>` is the Tailscale-facing TCP port from a supported entry.

Expected result:
- Exit code 0: request status refresh.
- Non-zero exit: keep previous display state and show redacted error.

## TCP Start Command

Request:

```text
tailscale serve --tcp=<PORT1> --bg tcp://127.0.0.1:<PORT2>
```

Validation:
- `<PORT1>` is the Tailscale-facing TCP port.
- `<PORT2>` is the local service port.
- Both ports are integers from 1...65535.

Expected result:
- Exit code 0: request status refresh.
- Non-zero exit: keep previous display state and show redacted error.

## Safety Rules

- Never build a shell string.
- Never pass unvalidated protocol or port text to the process runner.
- Never log raw standard output or standard error by default.
- Redact paths, environment values, tokens, and unrecognized output before
  user-facing display.
- Cancel or time out commands after 10 seconds.
