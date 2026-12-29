# BrewDock

BrewDock is a native macOS app for managing Homebrew services and packages on your Mac. Built with SwiftUI and SwiftData, it gives you a clean interface to monitor service status, upgrade or uninstall formulae and casks, detect orphaned packages, and perform all Homebrew operations without touching the terminal.

![Platform](https://img.shields.io/badge/platform-macOS%2014%2B-blue)
![Swift](https://img.shields.io/badge/swift-6.0-orange)
![Version](https://img.shields.io/badge/version-1.0-green)

---

## Features

### Services
- List all Homebrew services with live status (Running, Stopped, Error)
- Start, Stop, Restart, Kill, and Cleanup services
- Upgrade or uninstall a service's formula directly from the UI
- Run any action with sudo (non-interactive, never stores passwords)
- Star favorites and persist them across sessions
- On-demand log diagnostics (reads the tail of `log_path` or `error_log_path`)
- Full action history per service stored locally with SwiftData
- Auto-refresh on a configurable interval
- Restore the window from the menu bar icon

### Packages
- List all installed formulae and casks with installed version, latest version, and disk size
- Filter by All, Formulae, Casks, Outdated, Pinned, or Orphans
- Upgrade, Uninstall, Pin, and Unpin any package
- Detect orphaned packages via `brew autoremove --dry-run`
- Inline action buttons on every row (upgrade, reveal in Finder, uninstall)
- Detail panel with dependencies, dependents warning, and orphan status
- Sort the package list by any column

### General
- Native NavigationSplitView with animated mode switching (Services ↔ Packages)
- Sidebar with pinned mode switcher — always visible, never hidden in a toolbar
- **Appearance control** — switch between System, Light, and Dark mode from the sidebar; preference persists across launches
- Version shown in the window title bar (visible in Mission Control and Cmd+Tab)
- Resizable window with a minimum size that keeps the layout intact
- Keyboard shortcut `Cmd+R` to refresh
- No Electron, Node, web UI, backend server, or REST API — pure Swift

---

## Requirements

- macOS 14 or newer
- Swift 6 toolchain (Xcode 15.3+ or swift.org toolchain)
- Homebrew installed at one of:
  - `/opt/homebrew/bin/brew` (Apple Silicon)
  - `/usr/local/bin/brew` (Intel)
  - Discoverable via `/usr/bin/env brew`

---

## Run from Source

```bash
# Clone and start the app
git clone git@github.com:longtt2512/brew-mgt.git
cd brew-mgt
swift build
.build/debug/BrewDock
```

Run tests:

```bash
swift test
```

---

## Build a Release DMG

```bash
./scripts/build-dmg.sh 1.0
```

This compiles a release binary, assembles `BrewDock.app`, signs it ad-hoc, and packages it into `dist/BrewDock-1.0.dmg` with a drag-to-Applications layout.

> **First launch note:** Because the app uses ad-hoc signing without an Apple Developer certificate, macOS will block it on first open. Go to **System Settings → Privacy & Security → Open Anyway** to allow it.

---

## Homebrew Commands Used

BrewDock uses only the public Homebrew CLI. Commands are executed with `Process.executableURL` and an argument array — no shell string interpolation.

**Services:**
```
brew services list --json
brew services info --all --json
brew services start|stop|restart|kill <formula>
brew services stop --keep <formula>
brew services cleanup
/usr/bin/sudo -n <brew> services start|stop|restart|kill <formula>
```

**Packages:**
```
brew info --json=v2 --installed
brew list --cask --versions
brew outdated --json
brew upgrade <formula|cask>
brew uninstall <formula|cask>
brew pin <formula>
brew unpin <formula>
brew uses --installed <formula>
brew autoremove --dry-run
du -sk <path>   (disk size)
```

---

## Security Notes

- BrewDock never prompts for or stores sudo passwords. If a service action requires sudo authorization, run `sudo -v` in Terminal first, then retry.
- Sudo mode runs `/usr/bin/sudo -n brew …` — the `-n` flag causes it to fail immediately rather than prompt if no cached credentials exist.
- Package upgrade and uninstall always run in user mode regardless of the sudo toggle, because `sudo brew upgrade` is not supported by Homebrew.
- Log diagnostics read a bounded tail of a Homebrew-reported log path on demand. Log contents are never stored.

---

## Repository Layout

```text
BrewDock/
  App/               Entry point, app settings, version, window presenter
  Features/
    Dashboard/       Main window, sidebar filters, service list and detail
    Packages/        Package list, detail, and filter views
    Actions/         Service action buttons
    MenuBar/         Menu bar extra
  Core/
    Homebrew/        Brew path resolver, command runner, parsers, clients
    Services/        ServiceStore, action executor, refresh coordinator
    Packages/        PackageStore
  Models/            Domain models (BrewService, BrewPackage, actions)
  Storage/           SwiftData container
Tests/BrewDockTests/ Unit tests (28 tests)
docs/                Architecture, product specs, stories, decision records
scripts/
  build-dmg.sh       Release build → .app + .dmg
  build-cli.sh       Harness CLI build
dist/                Build output (git-ignored)
```

---

## For AI Agents

Start at [`AGENTS.md`](./AGENTS.md). The required session start path is `./init.sh`, followed by reading `claude-progress.md`, `session-handoff.md`, and `feature_list.json`.
