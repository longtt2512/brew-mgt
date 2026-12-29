# Product Contract: BrewDock

The current product contract for BrewDock, a native macOS utility for managing
Homebrew services. This is the living description of *what the product does*.
Product docs plus executable tests are the contract.

## Purpose

`BrewDock` gives a developer one place to inspect and manage user-level
Homebrew services on their personal MacBook. It wraps the public `brew services`
CLI in a native SwiftUI app, turning routine terminal commands into an
inspectable workflow with local action history.

## Users

- **Primary:** a developer on macOS who runs Homebrew services and wants a
  compact native utility for service status, favorites, and explicit actions.

## Capabilities

### Read

- **Services list** — list `brew services` with status, user, plist/file path,
  pid, exit code, error text, timestamps when Homebrew provides them, favorite
  state, and last refresh time. *(BD-001)*
- **Services info** — parse `brew services info --all --json` and enrich the
  selected service details where fields are available. *(BD-001)*
- **Local history** — show action history stored in SwiftData, including the
  command line BrewDock ran for each action. *(BD-001)*
- **Service diagnostics** — when the user explicitly requests it, load a
  bounded tail of the Homebrew-reported service log path, show common failure
  hints, and provide Open/Reveal/Copy controls for the path. Log contents are
  not stored. *(BD-004)*
- **Explicit app exit** — provide native Quit/Exit affordances in the app/menu
  UI so users do not need to stop the SwiftPM process manually. *(BD-003)*
- **Dashboard restore** — the menu bar "Open BrewDock" action restores and
  foregrounds the running dashboard window instead of creating duplicate
  dashboard windows. *(BD-003)*

### Mutating

- **Service actions** — explicitly start, stop, stop with keep, restart, kill,
  or cleanup Homebrew services. *(BD-001, BD-002)*
- **Sudo action mode** — optionally run selected service actions through
  `/usr/bin/sudo -n` with the resolved public Homebrew CLI, argument arrays, and
  confirmation. BrewDock never stores sudo passwords. *(BD-002)*
- **Errored loaded services** — when a user-level service is already loaded by
  launchd but is in an error state, Start may recover it with the existing
  `brew services restart <formula>` command and record the actual command run.
  *(BD-001)*
- **Post-action error feedback** — if a command completes but Homebrew still
  reports the service in error after refresh, show log-path guidance and
  permission/sudo guidance. *(BD-001, BD-002)*
- **Root-level services** — require explicit sudo mode; otherwise show a clear
  "Sudo Required" message. *(BD-002)*

## Product Rules / Invariants

1. **No destructive Homebrew action happens implicitly.** Every mutation is an
   explicit, named use case requested by the user.
2. **The app reaches Homebrew through exactly one client/runner boundary** (see
   `docs/ARCHITECTURE.md`); no arbitrary shell execution.
3. **Never build shell command strings.** Use `Process.executableURL` and an
   argument array.
4. **Use only the public Homebrew CLI.** Do not call Homebrew Ruby internals or
   private APIs.
5. **Prefer structured `brew --json` output**; surface raw `brew` errors to the
   caller rather than swallowing them.
6. **The app is local-first** — it assumes `brew` is installed on the Mac where
   it runs.
7. **BrewDock never prompts for or stores sudo credentials.** Sudo mode uses
   `/usr/bin/sudo -n` and fails with guidance if authorization is not already
   available.
8. **Service logs are user-initiated diagnostics only.** BrewDock does not
   auto-read, stream, or persist log contents; it reads only a bounded tail of a
   Homebrew-reported absolute log path after the user asks.

## Public Surface

BrewDock uses these Homebrew commands:

```text
brew services list --json
brew services info --all --json
brew services start <formula>
brew services stop <formula>
brew services stop --keep <formula>
brew services restart <formula>
brew services kill <formula>
brew services cleanup
/usr/bin/sudo -n <brew> services start|stop|restart|kill <formula>
```

Diagnostics also use local Foundation file APIs to read the tail of
Homebrew-reported `log_path` or `error_log_path` values. This is not a shell
command and is not persisted.

## Out of Scope (v0)

- Managing formulae/cask inventory outside `brew services`.
- Upgrades, uninstalls, pin/unpin, or bulk package lifecycle actions.
- Interactive sudo password prompts or stored sudo credentials.
- Automatic log streaming, arbitrary path log readers, or persisted log
  contents.
- Remote/multi-host management.
- Web UI, REST API, backend server, Electron/Tauri/React/Node.
- Storing secrets or sudo passwords.

## Source of Truth

This doc is intent. The behavior-to-proof mapping is in `docs/TEST_MATRIX.md`
(durable copy in `harness.db`). Changes to the public surface or the product
rules above are `high-risk` and require a decision record.
