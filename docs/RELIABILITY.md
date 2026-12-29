# Reliability Policy

How BrewDock stays predictable while wrapping an external, sometimes-slow,
sometimes-failing CLI.

## Principles

1. **The external tool will fail.** `brew` can be missing, slow, return
   non-zero, or print unexpected JSON. Treat every invocation as fallible.
2. **Fail loud, not silent.** Surface `brew` failures in the UI; never return an
   empty success in place of an error.
3. **Read operations are idempotent.** Listing/inspecting must have no side
   effects and be safe to retry.
4. **Mutations are explicit and reportable.** Service actions record local
   history with stdout, stderr, exit code, and success/failure.
5. **No overlapping work.** Auto-refresh must not run while another refresh or
   action is in progress.
6. **Local diagnostics can fail.** Missing, rotated, root-protected, or
   malformed log files should produce clear UI errors, not crashes.

## Mechanisms

- **Exit-code mapping.** Non-zero `brew` exit becomes a typed command failure
  with captured output.
- **JSON-parse guards.** Shape mismatches are handled parse failures, not app
  crashes.
- **SwiftData writes are local.** Failed service actions may write failure
  history, but they do not mutate preferences or secrets.
- **Root-service guard.** Known root-owned services are rejected before command
  execution; sudo/permission failures get the same MVP limitation message.
- **Refresh coordination.** `RefreshCoordinator` serializes refresh/action work.
- **Bounded log reads.** Diagnostics read only a tail of the reported log file
  and keep the snapshot in memory to avoid loading huge files or persisting
  sensitive output.

## Verification

Reliability behaviors for parser guards, command argument construction, path
resolution, status mapping, bounded log reading, hint detection, and SwiftData
persistence have unit coverage. Real `brew services` failure modes belong to
the `test:platform` lane on a controlled machine.
