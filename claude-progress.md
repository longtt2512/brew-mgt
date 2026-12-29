# Progress Log

The single source of truth for where the project stands. **Every session reads
this first and updates it last.** Newest session entry on top.

## Current Verified State

- **Repository root:** the BrewDock project directory (`brew-mgt` repo).
- **Standard startup path:** `./init.sh` (builds harness CLI, inits DB, syncs
  features, runs baseline verification, prints start command).
- **Standard verification path:** `VERIFY_CMD` in `init.sh` — `swift test`.
- **Start command:** `swift run BrewDock`.
- **Current verified app state:** BrewDock SwiftUI/SwiftData app compiles;
  BD-003 UI redesign and explicit Quit/Exit actions are implemented; menu bar
  Open BrewDock restores the single running dashboard window; detail path/log
  rows have copy controls; action history displays the command line that was
  run; post-action feedback warns when a service still reports Error after
  refresh and points to log-path/permission guidance; BD-002 explicit sudo mode
  runs confirmed service actions through `/usr/bin/sudo -n` without storing
  passwords; BD-004 adds an explicit Diagnostics panel that reads only a
  bounded tail of the Homebrew-reported service log on demand, keeps snapshots
  in memory, and shows common failure hints; unit coverage remains green for
  resolver, parser, status mapping, action argument construction, SwiftData
  persistence, sudo routing, loaded-error start recovery, and log diagnostics.
- **Highest priority unfinished feature:** none in `feature_list.json`; a future
  privileged-helper packaging story would be new work.
- **Current blocker:** none for BD-001 through BD-004. Native UI automation,
  real `brew services` platform smoke, and real service-log smoke are not
  automated; backlog records exist.

## Session Record

### 2026-06-16 — Service diagnostics and on-demand log viewer

- **Goal:** Add an explicit diagnostics panel so a selected Homebrew service can
  load recent log output and surface common failure hints without persisting log
  contents.
- **Completed:** Added Decision 0004 and BD-004; introduced
  `ServiceLogSnapshot`, `ServiceLogHint`, `ServiceLogReader`, and
  `ServiceDiagnosticsView`; added Open Log, Reveal, and Copy Path controls via
  `NSWorkspace`; wired in-memory diagnostic snapshots/errors through
  `ServiceStore`; rendered diagnostics in the selected-service detail panel;
  added tests for bounded tail reading, permission/port hint detection, and
  relative-path rejection.
- **Verification run:** `swift build` PASS; `swift test` PASS (19 tests);
  `harness-cli story verify BD-004` PASS.
- **Known risks:** native UI automation and real-service log smoke were not run;
  diagnostics do not read root-protected logs through sudo and do not stream
  continuously.

### 2026-06-16 — Explicit sudo service actions

- **Goal:** Add an option to run Homebrew service actions with sudo for services
  that require elevated permissions.
- **Completed:** Added Decision 0003 and BD-002; introduced
  `BrewExecutionMode`; added `/usr/bin/sudo -n` invocation construction without
  shell strings; persisted a "Run actions with sudo" setting; added dashboard
  toggle and confirmation; kept menu bar quick actions from running sudo
  silently; added sudo/root routing tests.
- **Verification run:** `swift build` PASS; `swift test` PASS (17 tests).
- **Known risks:** real sudo/root service platform smoke not run; sudo mode
  requires cached authorization from `sudo -v` because BrewDock does not collect
  passwords.

### 2026-06-16 — Window restore, copy controls, service start recovery

- **Goal:** Fix menu bar Open BrewDock foregrounding/duplicate windows, make
  cloudflared-style loaded error services recover from Start, and add copy
  controls for service path/log fields.
- **Completed:** Switched dashboard from `WindowGroup` to a single `Window`;
  registered the dashboard `NSWindow` with a stable identifier; made menu bar
  Open BrewDock foreground an existing running window before requesting one;
  added copy buttons for plist/command/working-dir/log/error-log detail rows;
  routed Start on loaded errored user-level services through the existing
  restart command and recorded that command in history.
- **Verification run:** `swift build` PASS; `swift test` PASS (13 tests);
  `./init.sh` PASS; `swift run BrewDock` launch smoke saw one BrewDock window
  via System Events.
- **Known risks:** menu bar click-through remains manual; no real mutating
  Homebrew smoke was run.

### 2026-06-16 — Action history command lines

- **Goal:** Show the actual command BrewDock ran inside each action-history
  entry.
- **Completed:** Added optional `commandLine` storage to `ActionHistory`;
  record history from `BrewCommandResult.displayLine`; added a fallback for old
  history entries; rendered the command as selectable/copyable monospace text
  under each history row.
- **Verification run:** `swift build` PASS; `swift test` PASS (13 tests).

### 2026-06-16 — Permission-denied service error feedback

- **Goal:** Make cloudflared-style failures clearer when `brew services`
  command completion is followed by `Permission denied` in the service log.
- **Completed:** Added shared permission-denied/root guidance; after successful
  command execution, refresh now checks whether the target service still reports
  Error and shows log-path guidance instead of a misleading success message;
  the detail error panel now appears for any Error service and includes a
  copyable log path when Homebrew reports one.
- **Verification run:** `swift build` PASS; `swift test` PASS (13 tests).

### 2026-06-16 — UI redesign + explicit Quit action

- **Goal:** Redesign BrewDock's native SwiftUI interface using Impeccable/Taste
  guidance and add a user-visible Exit/Quit function.
- **Completed:** Added Impeccable context under `.agents/context/`; created
  BD-003 story; introduced restrained native theme helpers; redesigned sidebar,
  service summary strip, service table treatment, detail inspector panels,
  action buttons, command output, and history presentation; added Quit in the
  toolbar, app command menu, and menu bar extra.
- **Verification run:** `swift test` PASS (12 tests); `swift build` PASS;
  `harness-cli story verify BD-003` PASS; `./init.sh` PASS.
- **Evidence recorded:** `feature_list.json`, `docs/stories/BD-003-ui-redesign-and-exit.md`,
  `docs/TEST_MATRIX.md`, and durable story status mark BD-003 passing with
  unit/integration proof.
- **Known risks:** native UI automation/manual click-through smoke not run.
- **Next best action:** manual `swift run BrewDock` smoke for layout and Quit
  behavior, or add native UI automation.

### 2026-06-16 — BrewDock native macOS MVP

- **Goal:** Build the BrewDock MVP: native SwiftUI app for user-level Homebrew
  services using SwiftData, async/await, and public Homebrew CLI commands only.
- **Completed:** Added SwiftPM app scaffold; SwiftUI dashboard/sidebar/table/
  detail UI; menu bar extra; SwiftData models for favorites/settings/history;
  Homebrew path resolver; command runner using `Process.executableURL` plus
  argument arrays; Homebrew client/parser; refresh/action coordination; root
  service guard; README and product/harness docs updated for the native app.
- **Decision:** accepted `0002-native-brewdock-macos-app`, superseding the old
  Spring Boot service direction for the active product.
- **Verification run:** `swift test` PASS (12 tests); `swift build` PASS.
- **Evidence recorded:** `feature_list.json`, `docs/stories/BD-001-brewdock-mvp.md`,
  and durable story status mark BD-001 passing with unit/integration proof.
- **Known risks:** no native UI automation yet; no real Homebrew platform smoke
  run in this session; root/sudo services were unsupported at this MVP point
  and later addressed by BD-002.
- **Next best action:** run a manual controlled-machine smoke of
  `swift run BrewDock` against real `brew services`, or start BD-002 only after
  a new privileged-helper decision/plan.

### 2026-06-15 — Harness bootstrap (comprehensive)

- **Goal:** Stand up a comprehensive Harness Engineering structure for brew-mgt
  that works for both Claude Code and Codex.
- **Completed:** Agent entrypoints (`AGENTS.md`/`CLAUDE.md`); harness policy docs
  (`docs/HARNESS.md`, `FEATURE_INTAKE.md`, `ARCHITECTURE.md`, `TEST_MATRIX.md`,
  `TRACE_SPEC.md`, `HARNESS_BACKLOG.md`); templates; product contract under
  `docs/product/`; seed stories; decision 0001; Rust `harness-cli` + SQLite;
  minimal pack (`init.sh`, this log, `feature_list.json`); full template pack
  (handoff, clean-state checklist, evaluator rubric, quality document); OpenAI
  Advanced Pack (exec-plans, design-docs, references, RELIABILITY/SECURITY,
  PLANS, PRODUCT_SENSE, SOPs); `feature sync` CLI command.
- **Verification run:** none mechanical (no app, and Rust toolchain not present
  in the authoring sandbox). SQL is standard SQLite DDL; Rust reviewed by hand.
- **Evidence recorded:** n/a (no passing app tests yet).
- **Commits:** files staged; commit to be made on the developer machine.
- **Known risks:** the Rust CLI has not yet been compiled; run
  `scripts/build-cli.sh` to confirm it builds.
- **Next best action:** run `./init.sh`, then either scaffold the Spring Boot
  project (high-risk; write a decision record) or pick up `US-001`.
