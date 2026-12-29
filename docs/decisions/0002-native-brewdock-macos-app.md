# Decision 0002: Native BrewDock macOS App

- **Id:** 0002-native-brewdock-macos-app
- **Status:** accepted
- **Date:** 2026-06-16
- **Lane:** high-risk
- **Related stories:** BD-001

## Context

The repository originally described a Java/Spring Boot local service for
Homebrew management. The new product direction is BrewDock: a native macOS app
for managing Homebrew services on a personal MacBook. The MVP includes
mutating `brew services` actions, so the execution boundary, product surface,
and validation expectations all change.

Constraints from the product request:

- Use SwiftUI, SwiftData, and async/await.
- Use only the public Homebrew CLI.
- Do not call Homebrew Ruby internals or private APIs.
- Do not use Electron, Tauri, React, Node, or a backend server.
- Do not require sudo/root support in the MVP.
- Manage user-level Homebrew services only.
- Support Apple Silicon and Intel Homebrew paths.
- Never build shell command strings; use `Process` with `executableURL` and an
  argument array.

## Decision

Build BrewDock as a native macOS SwiftUI app in this repository. Use SwiftData
for favorites, settings, and action history. All Homebrew interaction must pass
through a single Homebrew client boundary backed by a command runner that calls
the public `brew` CLI with fixed argument arrays.

The initial MVP supports read operations and explicit user-level service
actions: `start`, `stop`, `stop --keep`, `restart`, `kill`, and `cleanup`.
Root-level services and sudo flows were out of scope for this decision.
Decision 0003 supersedes that portion by adding an explicit non-interactive
sudo action mode.

## Alternatives Considered

- Keep the Spring Boot REST service direction. Rejected because the current
  product request explicitly requires a native macOS SwiftUI app with no
  backend server.
- Build a web or Electron/Tauri UI. Rejected because the product constraints
  prohibit Electron, Tauri, React, Node, and backend-server architecture.
- Add sudo/root service management in the MVP. Rejected because it widens the
  permission surface; a later phase should use a privileged helper with
  `SMAppService`. Superseded in part by Decision 0003, which allows
  non-interactive `sudo -n` without storing passwords.

## Consequences

- Positive: BrewDock is local, native, and directly aligned with macOS utility
  expectations.
- Positive: The dangerous boundary remains auditable through one Homebrew
  client/runner path and fixed command arguments.
- Negative / trade-offs: SwiftData requires macOS 14+, and the Swift Package
  app layout is intentionally minimal rather than a full generated Xcode
  project.
- Follow-up needed: A future high-risk decision is still required before adding
  a packaged privileged helper for root-level services.

## Register in the durable layer

```bash
scripts/bin/harness-cli decision add \
  --id 0002-native-brewdock-macos-app \
  --title "Native BrewDock macOS App" \
  --doc docs/decisions/0002-native-brewdock-macos-app.md \
  --notes "Accepted during BD-001."
```
