# Story: BD-001 BrewDock MVP for Homebrew Services

- **Id:** BD-001
- **Lane:** high-risk
- **Status:** done
- **Intake type:** new-spec
- **Product docs affected:** docs/product/PRODUCT.md
- **Decision record:** docs/decisions/0002-native-brewdock-macos-app.md

## User Story

As a developer using Homebrew services on my personal MacBook, I want a native
macOS utility to inspect and manage user-level services, so that I can avoid
ad-hoc terminal commands for routine service operations.

## Scope

In scope:

- Native macOS SwiftUI app named BrewDock.
- SwiftData persistence for favorite services, last selected service, action
  history, and refresh preferences.
- Public Homebrew CLI integration using `Process` with `executableURL` and
  argument arrays.
- Brew path detection in this order: `/opt/homebrew/bin/brew`,
  `/usr/local/bin/brew`, `/usr/bin/env brew`.
- Parsing `brew services list --json` and
  `brew services info --all --json`.
- User-level service actions: start, stop, stop keep, restart, kill, and
  cleanup. Root/sudo action mode is covered separately by BD-002.
- Confirmation before kill.
- Basic menu bar extra with favorite service status and quick actions.
- Manual refresh and optional 30-second auto-refresh.

Out of scope:

- Interactive sudo password prompts or stored sudo credentials.
- Homebrew Ruby internals/private APIs.
- Electron, Tauri, React, Node, or backend server architecture.
- Remote or multi-host management.

## Behavior / Acceptance Criteria

1. Given Homebrew is installed, when the app launches or refresh is clicked,
   then BrewDock lists Homebrew services with defensive parsing of available
   JSON fields.
2. Given Homebrew is missing, when refresh runs, then BrewDock shows a helpful
   missing-executable error.
3. Given a service is selected, when the user starts, stops, stop-keeps,
   restarts, or kills it, then BrewDock runs the fixed `brew services`
   argument array, records action history, refreshes the list, and shows
   success or failure feedback.
   If a selected user-level service is already loaded but in an error state,
   Start recovers it with the existing restart command and records that actual
   command.
   If the command completes but the service remains in error after refresh,
   BrewDock surfaces the log path and permission/sudo guidance instead of
   implying the service is healthy.
4. Given the kill action is selected, when the user confirms, then the action
   proceeds; without confirmation, no command runs.
5. Given a command output or error exists, when a service is selected, then the
   detail panel shows the latest output and action history for that service,
   including the command line BrewDock ran for each recorded action.
6. Given favorite services exist, when the menu bar extra opens, then it shows
   favorite status and provides quick start/stop/restart actions.
7. Given a command indicates sudo/root permissions are required, then BrewDock
   shows sudo guidance. BD-002 covers the explicit sudo action mode.

## Validation (proof)

| proof       | expected | how                                                       |
| ----------- | -------- | --------------------------------------------------------- |
| unit        | yes      | Swift tests for path resolution, parsing, status, actions |
| integration | yes      | Swift build compiles app integration boundaries           |
| e2e         | no       | No UI automation in MVP harness                           |
| platform    | no       | Real Homebrew smoke belongs to controlled manual testing  |

Verify command:

```bash
swift test
```

Evidence:

- 2026-06-16: `swift test` PASS — 13 tests covering path resolution, service
  JSON parsing, status mapping, command argument construction, SwiftData
  persistence including stored history command lines, and loaded-error start
  recovery with post-action error feedback.
- 2026-06-16: `swift build` PASS — app target compiles after service action
  recovery hardening.
- Not attempted: native UI automation and real Homebrew platform smoke.

## Notes / Risks

- Mutating service actions affect the host and remain explicit only.
- The app does not prompt for or store sudo credentials.
- SwiftData is used only for local preferences/history, not secrets.

## Register in the durable layer

```bash
scripts/bin/harness-cli story add \
  --id BD-001 \
  --title "BrewDock MVP for Homebrew services" \
  --lane high-risk \
  --verify "swift test"
```
