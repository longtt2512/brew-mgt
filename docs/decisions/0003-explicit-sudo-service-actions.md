# Decision 0003: Explicit Sudo Service Actions

- **Id:** 0003-explicit-sudo-service-actions
- **Status:** accepted
- **Date:** 2026-06-16
- **Lane:** high-risk
- **Related stories:** BD-002

## Context

BrewDock originally scoped root-level Homebrew service management out of the
MVP. Real-world services such as `cloudflared` can fail with `Permission
denied` in their service logs even when the `brew services` command itself
completes. The user requested an explicit option to run service actions with
sudo.

The existing security constraints still apply: never build shell command
strings, never store sudo passwords, use public Homebrew CLI only, and keep
mutating actions explicit.

## Decision

Add an explicit "Run actions with sudo" mode for service actions. When enabled,
BrewDock runs the fixed allowlisted `brew services` action through:

```text
/usr/bin/sudo -n <resolved-brew-command> services <action> <formula>
```

The command is still executed with `Process.executableURL` and an argument
array. BrewDock uses `sudo -n` so it never blocks on a password prompt and never
collects or stores sudo credentials. If authorization is required, BrewDock
shows a message instructing the user to run `sudo -v` in Terminal and retry.

Sudo actions require confirmation in the dashboard. Menu bar quick actions do
not run sudo silently; users must open the dashboard for sudo actions.

## Alternatives Considered

- Keep root services unsupported — rejected because the requested local workflow
  needs an explicit sudo option for services whose process fails on permissions.
- Prompt for a sudo password in BrewDock — rejected because storing or handling
  sudo credentials in the app is outside the security boundary.
- AppleScript `do shell script ... with administrator privileges` — rejected
  because it requires building command strings and weakens the command boundary.
- Full `SMAppService` privileged helper now — deferred. It is still the better
  long-term packaging model, but the requested MVP path can be met with a
  non-interactive sudo action mode while preserving the no-password-storage
  rule.

## Consequences

- Positive: users can explicitly run root-level Homebrew service actions from
  the app when sudo authorization is already available.
- Positive: command construction remains auditable and shell-string-free.
- Negative: if sudo credentials are not cached, the action fails until the user
  runs `sudo -v` externally.
- Negative: this is not a full privileged-helper architecture.
- Follow-up needed: future packaged builds should still evaluate an
  `SMAppService` helper for a first-class macOS authorization flow.

## Register in the durable layer

```bash
scripts/bin/harness-cli decision add \
  --id 0003-explicit-sudo-service-actions \
  --title "Explicit sudo service actions" \
  --doc docs/decisions/0003-explicit-sudo-service-actions.md \
  --notes "Accepted during BD-002."
```
