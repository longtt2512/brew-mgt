# Domain Model

Core BrewDock concepts. Swift structs model Homebrew JSON data; SwiftData models
store only local preferences, settings, and action history.

## BrewService

| field           | type                 | notes                                      |
| --------------- | -------------------- | ------------------------------------------ |
| name            | string               | Homebrew formula/service name              |
| status          | BrewServiceStatus    | started, stopped, error, or unknown(raw)   |
| user            | string?              | user reported by Homebrew                  |
| file            | string?              | plist/service file path                    |
| pid             | int?                 | process id when available                  |
| exitCode        | int?                 | command/service exit code when available   |
| error           | string?              | Homebrew error text when available         |
| startedAt       | date?                | optional Homebrew timestamp                |
| updatedAt       | date?                | optional Homebrew timestamp                |
| isFavorite      | bool                 | merged from SwiftData preferences          |
| lastRefreshedAt | date?                | local refresh timestamp                    |
| info            | BrewServiceInfo?     | details from `services info --all --json`  |

## BrewServiceStatus

Known statuses map to `started`, `stopped`, and `error`. Unknown Homebrew values
are preserved as `unknown(rawValue)` so JSON shape changes do not crash the app.

## BrewServiceInfo

Additional optional fields from `brew services info --all --json`, including
service label, command, working directory, root directory, log paths, running
state, loaded state, pid, user, file, exit code, error, and raw scalar fields.

## BrewServiceAction

Fixed action enum for command construction:

- start
- stop
- stopKeep
- restart
- kill
- cleanup

## BrewCommandResult

Captures executable path, argument array, stdout, stderr, exit code, start time,
and finish time.

## ServiceLogSnapshot

In-memory diagnostics snapshot for a single service log path. Stores the
service name, absolute path, bounded tail content, line count, truncation flag,
capture timestamp, and lightweight `ServiceLogHint` values.

## SwiftData Models

- **ServicePreference** — service name and favorite state.
- **ActionHistory** — service name, action, success/failure, exit code,
  stdout/stderr, error message, and timestamp.
- **AppSettings** — auto-refresh setting, refresh interval, and last selected
  service.

No secrets or sudo passwords are stored.
