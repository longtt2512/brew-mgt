# Architecture

This document records architecture boundaries and discovery rules for BrewDock,
the native macOS Homebrew services utility.

## Discovery Rules

Before changing or adding code, an agent must:

1. Read `docs/product/PRODUCT.md` and the relevant story packet.
2. Identify which layer the change belongs to (see Layers below).
3. Confirm no existing boundary is crossed without a decision record.
4. Check `scripts/bin/harness-cli query matrix` for the proof expectations.

If the codebase does not yet exist for the area in question, scaffolding it is
itself a **high-risk** step (it locks in stack choices) and needs a decision
record.

## Stack

- **Language/Runtime:** Swift 6 toolchain, targeting macOS 14+ for SwiftData.
- **UI:** SwiftUI.
- **Persistence:** SwiftData for local preferences, favorites, and action
  history. The harness DB remains separate and is not an app store.
- **Build:** Swift Package Manager for the MVP.
- **Packaging:** native macOS app executable run locally on the Mac where
  Homebrew is installed.

This direction is locked by
`docs/decisions/0002-native-brewdock-macos-app.md`.

## Layers and Boundaries

```text
+-------------------------------------------------------------+
|  SwiftUI features (Dashboard, MenuBar, Actions)             |
|    - no direct Process usage                                |
+-------------------------------------------------------------+
|  App services (ServiceStore, ActionExecutor, RefreshCoord.) |
|    - orchestration, state, SwiftData history/preferences    |
|    - on-demand local diagnostics via bounded file reads     |
+-------------------------------------------------------------+
|  Port: HomebrewClient (protocol)                            |
|    - the ONLY contract through which the app reaches brew   |
+-------------------------------------------------------------+
|  Adapter: DefaultHomebrewClient + BrewCommandRunner         |
|    - the ONLY place that creates Process instances          |
+-------------------------------------------------------------+
```

### Hard boundaries

- **All Homebrew interaction goes through one port** (`HomebrewClient`) and one
  runner (`BrewCommandRunner`). No SwiftUI view or app service creates a
  `Process` directly. This keeps the dangerous surface auditable and mockable in
  tests.
- **No destructive `brew` action without an explicit, lane-checked use case.**
  Mutating operations (`services start/stop/restart/kill/cleanup`) are
  high-risk and must be opt-in, never implicit.
- **Views never call the adapter directly** — only the app service layer.
- **No arbitrary command execution.** The runner builds `brew` argument arrays
  from fixed enum cases; it never interpolates user strings into a shell string.
- **Prefer `--json` output** from `brew` and parse structured JSON; do not
  scrape human-readable output where a JSON form exists.
- **Sudo/root actions are explicit.** Root-owned services require the dashboard
  sudo mode, confirmation, and the same fixed command allowlist. Sudo mode uses
  `/usr/bin/sudo -n` through `Process` argument arrays and never stores
  credentials.
- **Diagnostics are not command execution.** Service log diagnostics use
  `ServiceLogReader` and Foundation file APIs only after a user action. The
  reader accepts Homebrew-reported absolute log paths, reads a bounded tail, and
  does not persist log contents.

## Testing Strategy (when code exists)

- Parser and service layer tested against fixtures and mocked clients.
- Command construction tested without executing real Homebrew mutations.
- Real-`brew` smoke checks belong to the `test:platform` lane and run only on a
  controlled machine, never in unit/CI by default.

## Change Policy

Changing any hard boundary above (the single-port rule, the allowlist, the
destructive-action lane, diagnostics file-reading scope, or sudo/root policy)
requires a `high-risk` intake and a decision record.
