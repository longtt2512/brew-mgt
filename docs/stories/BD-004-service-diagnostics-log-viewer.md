# Story: BD-004 On-Demand Service Diagnostics Log Viewer

- **Id:** BD-004
- **Lane:** high-risk
- **Status:** done
- **Intake type:** change-request
- **Product docs affected:** docs/product/PRODUCT.md, docs/SECURITY.md
- **Decision record:** docs/decisions/0004-on-demand-service-log-diagnostics.md

## User Story

As a developer troubleshooting a failing Homebrew service, I want BrewDock to
show recent service log output on demand, so that I can diagnose common errors
without leaving the app or storing sensitive log contents.

## Scope

In scope:

- Add a Diagnostics panel to the selected-service detail view.
- Use the Homebrew-reported `error_log_path` or `log_path` from
  `brew services info --all --json`.
- Load only the last 100 lines, bounded by a small byte cap, when the user
  explicitly clicks Load/Refresh Log.
- Show hints for common failure patterns such as permission denied, port in
  use, bind failures, missing config, and missing files.
- Provide Open Log, Reveal, and Copy Path controls for the reported log path.
- Keep log snapshots in memory only and do not write log contents to SwiftData
  or action history.
- Reject missing, relative, directory, or unreadable paths with clear UI
  feedback.

Out of scope:

- Automatic log reading on refresh or selection.
- Streaming/tailing logs continuously.
- Persisting log contents.
- Letting users enter arbitrary paths to read.
- Reading root-protected logs with sudo.
- Full remediation or config editing.

## Behavior / Acceptance Criteria

1. Given a selected service has a reported log path, when the user clicks Load
   Last 100 Lines, then BrewDock reads a bounded tail of that log and displays it
   as selectable monospace text.
2. Given the displayed log contains known failure strings, when diagnostics
   loads, then BrewDock shows concise hints for those failure patterns.
3. Given a selected service reports no log path, when the detail view renders,
   then BrewDock shows an empty diagnostics state rather than reading files.
4. Given a log path is missing, relative, a directory, or unreadable, when the
   user requests diagnostics, then BrewDock shows a Log Unavailable error.
5. Given diagnostics loaded log content, when the app records SwiftData state,
   then log contents are not persisted to preferences, settings, or action
   history.
6. Given another refresh or service action is already running, when diagnostics
   is requested, then BrewDock uses the same coordinator and avoids overlapping
   work.

## Validation (proof)

| proof       | expected | how                                                |
| ----------- | -------- | -------------------------------------------------- |
| unit        | yes      | ServiceLogReader tail, hints, and path validation  |
| integration | yes      | Swift build compiles diagnostics UI/store changes  |
| e2e         | no       | no native UI automation in current harness         |
| platform    | no       | real service log smoke is manual, controlled only  |

Verify command:

```bash
swift test
```

Evidence:

- 2026-06-16: `swift test` PASS — 19 tests including ServiceLogReader bounded
  tail reading, permission/port hint detection, and relative-path rejection.
- 2026-06-16: `swift build` PASS — app target compiles with Diagnostics panel,
  ServiceLogReader, file open/reveal actions, and service-store state.
- Not attempted: native UI automation and manual real-service log smoke.

## Register in the durable layer

```bash
scripts/bin/harness-cli story add \
  --id BD-004 \
  --title "On-demand service diagnostics log viewer" \
  --lane high-risk \
  --verify "swift test"
```
