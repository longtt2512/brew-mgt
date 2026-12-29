# Security Policy

BrewDock executes a local tool (`brew`) that can mutate the user's machine.
Security is therefore a first-class product concern, not an afterthought.
Changes to anything in this file are `high-risk` and require a decision record.

## Threat Model (MVP)

- **Command injection** — service names must never be interpolated into a shell
  string.
- **Unintended mutation** — refresh/read paths must never trigger a destructive
  `brew services` action.
- **Privilege / scope** — sudo actions are explicit, confirmed, and
  non-interactive. BrewDock must not prompt for or store sudo credentials.
- **Information disclosure** — command output can include local paths; show
  useful detail without storing secrets.
- **Log disclosure** — service logs can contain tokens, local paths, or config
  fragments. Log reading must be explicit, bounded, and non-persistent.

## Controls

1. **Single execution surface.** All Homebrew execution lives behind
   `HomebrewClient` and `BrewCommandRunner`.
2. **No shell strings.** The runner invokes `Process` with `executableURL` and
   an argument array. It never uses `sh -c`.
3. **Fixed action allowlist.** `BrewServiceAction` constructs only the supported
   `brew services` commands.
4. **No implicit mutation.** App launch, manual refresh, auto-refresh, and
   details inspection only run read commands.
5. **Sudo mode is explicit and non-interactive.** Root-owned services require
   the user to enable sudo mode. The runner uses `/usr/bin/sudo -n` with
   argument arrays, never shell command strings. If authorization is required,
   the app instructs the user to run `sudo -v` externally.
6. **Local SwiftData only.** Store favorites, settings, and action history; do
   not store secrets or sudo passwords.
7. **On-demand diagnostics only.** BrewDock reads service logs only after a
   user action, only from Homebrew-reported absolute paths, and only as a
   bounded tail. Log snapshots stay in memory and are never written to
   SwiftData or action history.
8. **No sudo log reading.** Sudo mode applies only to fixed Homebrew service
   actions. Diagnostics do not read root-protected logs through sudo.

## Review Triggers

Require a security review and decision record when changing the command runner,
allowlist, root-service policy, sudo behavior, persistence scope, diagnostics
file-reading scope, or any future helper that executes with elevated
privileges.
