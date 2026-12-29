# Decision 0004: On-Demand Service Log Diagnostics

- **Id:** 0004-on-demand-service-log-diagnostics
- **Status:** accepted
- **Date:** 2026-06-16
- **Lane:** high-risk
- **Related stories:** BD-004

## Context

Service actions can complete while the service still reports Error, and the
useful cause often appears only in the service log. The user's `cloudflared`
case exposed this: the underlying failure was `Permission denied` in a log file,
not a clean `brew services` command failure.

Logs can contain local paths, tokens, tunnel names, configuration fragments, or
other sensitive data. BrewDock needs diagnostic help without turning local logs
into persisted application data or reading files unexpectedly.

## Decision

Add an explicit on-demand diagnostics panel for the selected service. BrewDock
may read the Homebrew-reported `error_log_path` or `log_path` only after the
user clicks Load/Refresh Log. The reader accepts only absolute paths, rejects
directories and missing files, reads a bounded tail, and returns an in-memory
snapshot with lightweight hints for common failure patterns.

BrewDock does not persist log contents in SwiftData, action history, or command
output. It does not automatically read logs during app launch, refresh,
selection, or auto-refresh. It does not use shell commands such as `tail`; local
file access happens through Foundation file APIs.

Open Log and Reveal controls use `NSWorkspace` for the reported path. They are
user-initiated file actions, not Homebrew or shell execution.

## Alternatives Considered

- Automatically read logs whenever a service is selected — rejected because logs
  may contain sensitive data and selection should remain a read-only UI action
  against already-loaded app state.
- Persist log snapshots for later history — rejected because action history
  should store command results, not potentially secret log contents.
- Let users enter arbitrary diagnostic paths — rejected for this MVP because it
  broadens the local file-reading surface beyond Homebrew service metadata.
- Execute `/usr/bin/tail` through `Process` — rejected because Foundation file
  APIs are simpler, avoid another execution path, and keep diagnostics separate
  from the Homebrew command runner.
- Read root-protected logs through sudo — rejected for this story. Sudo mode is
  for allowlisted Homebrew service actions only.

## Consequences

- Positive: users can inspect recent service failures without leaving BrewDock.
- Positive: common permission, port, bind, and missing-file failures get direct
  UI hints.
- Positive: sensitive log contents remain ephemeral and user-initiated.
- Negative: diagnostics may fail for root-protected or rotated/missing logs.
- Negative: no continuous log streaming in this MVP.
- Follow-up needed: platform smoke on real services and possible future
  redaction/search controls if users need richer diagnostics.

## Register in the durable layer

```bash
scripts/bin/harness-cli decision add \
  --id 0004-on-demand-service-log-diagnostics \
  --title "On-demand service log diagnostics" \
  --doc docs/decisions/0004-on-demand-service-log-diagnostics.md \
  --notes "Accepted during BD-004."
```
