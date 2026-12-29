# Story: BD-003 BrewDock UI Redesign and Explicit Exit

- **Id:** BD-003
- **Lane:** normal
- **Status:** done
- **Intake type:** change-request
- **Product docs affected:** docs/product/PRODUCT.md, docs/DESIGN.md
- **Decision record:** n/a

## User Story

As a developer using BrewDock as a daily macOS utility, I want a cleaner,
denser, more polished interface and an explicit way to quit the app, so that I
can manage services without stopping the process from the command line.

## Scope

In scope:

- Redesign the existing SwiftUI dashboard using Impeccable product-register and
  Taste anti-slop guidance adapted for native app UI.
- Improve sidebar, service list, detail panel, status treatment, empty/loading
  states, command output, and action layout.
- Add explicit Quit/Exit affordances in the toolbar, menu commands, and menu
  bar extra.
- Make menu bar "Open BrewDock" foreground the running dashboard window instead
  of creating duplicate dashboard windows.
- Add compact copy controls for service plist, command, working directory, and
  log path fields.

Out of scope:

- Root/sudo service support.
- New Homebrew commands.
- Native UI automation.

## Behavior / Acceptance Criteria

1. Given BrewDock is open, when the user chooses Quit/Exit from the app UI or
   menu bar extra, then the macOS app terminates without needing to stop it from
   the terminal.
2. Given services are listed, when the dashboard renders, then status,
   selection, favorites, and core metadata are easier to scan.
3. Given a service is selected, when the detail panel renders, then actions,
   metadata, latest output, and history are visually grouped without hiding key
   operational data.
4. Given the app is loading, empty, or filtered to no results, then the state is
   useful and visually consistent.
5. Given BrewDock is already running, when the user clicks Open BrewDock from
   the menu bar extra, then the existing dashboard window is shown and brought
   forward.
6. Given a service detail field contains a plist, command, working directory,
   or log path, then the user can copy that value directly.

## Validation (proof)

| proof       | expected | how                                                     |
| ----------- | -------- | ------------------------------------------------------- |
| unit        | yes      | existing Swift tests still pass                         |
| integration | yes      | `swift build` compiles the redesigned SwiftUI app       |
| e2e         | no       | no native UI automation in current harness              |
| platform    | no       | manual app smoke only                                   |

Verify command:

```bash
swift test
```

Evidence:

- 2026-06-16: `swift test` PASS — 13-test suite remains green after single
  dashboard window presenter and copy controls.
- 2026-06-16: `swift build` PASS — redesigned SwiftUI app compiles after
  switching the dashboard scene to a single `Window`.
- Not attempted: native UI automation and manual click-through smoke.
