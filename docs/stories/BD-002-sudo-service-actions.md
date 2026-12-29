# Story: BD-002 Explicit Sudo Service Actions

- **Id:** BD-002
- **Lane:** high-risk
- **Status:** done
- **Intake type:** change-request
- **Product docs affected:** docs/product/PRODUCT.md, docs/SECURITY.md
- **Decision record:** docs/decisions/0003-explicit-sudo-service-actions.md

## User Story

As a developer managing Homebrew services on my Mac, I want an explicit sudo
option for service actions, so that services requiring root permissions can be
started or restarted without leaving BrewDock.

## Scope

In scope:

- Add a dashboard toggle for running service actions with sudo.
- Execute sudo actions through `/usr/bin/sudo -n` plus the resolved Homebrew
  executable and fixed action argument arrays.
- Never build shell command strings.
- Never prompt for, collect, or store sudo passwords.
- Show clear feedback when sudo authorization is required.
- Confirm sudo actions before running them.
- Prevent menu bar quick actions from running sudo silently.

Out of scope:

- Storing sudo passwords.
- Interactive password prompts inside BrewDock.
- AppleScript shell command execution.
- Full `SMAppService` privileged helper packaging.

## Behavior / Acceptance Criteria

1. Given sudo mode is enabled, when a user confirms a service action, then
   BrewDock runs `/usr/bin/sudo -n <brew> services ...` using `Process` and an
   argument array.
2. Given a root-owned service is selected and sudo mode is off, when an action is
   requested, then BrewDock shows a "Sudo Required" message and does not run the
   command.
3. Given sudo authorization is not available, when the action runs, then
   BrewDock shows guidance to run `sudo -v` in Terminal and retry.
4. Given sudo mode is enabled, when the user opens menu bar quick actions, then
   those actions do not run sudo silently.
5. Given a service still reports Error after a sudo action, then BrewDock points
   to the service log and permission/configuration guidance.

## Validation (proof)

| proof       | expected | how                                                |
| ----------- | -------- | -------------------------------------------------- |
| unit        | yes      | sudo invocation construction and store routing     |
| integration | yes      | Swift build compiles UI/store/Homebrew boundaries  |
| e2e         | no       | no native UI automation in current harness         |
| platform    | no       | real sudo service smoke is manual, controlled only |

Verify command:

```bash
swift test
```

Evidence:

- 2026-06-16: `swift test` PASS — 17 tests covering sudo invocation
  construction, root-owned service gating, sudo-mode routing, and existing MVP
  behavior.
- 2026-06-16: `swift build` PASS — app target compiles with sudo mode UI and
  Homebrew execution boundary changes.
