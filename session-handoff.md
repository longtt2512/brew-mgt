# Session Handoff

A compact handoff note between sessions. Fill this out at the **end** of every
session so the next session (or the next agent/model) can pick up using repo
artifacts alone — never chat history. Overwrite with the latest handoff; the
durable history lives in `claude-progress.md` and `harness-cli` traces.

## Currently verified

- What is confirmed working: BrewDock SwiftPM app builds; core unit suite
  covers brew path resolution, service JSON parsing, status mapping, service
  action argument construction, SwiftData persistence, and loaded-error start
  recovery. Action history stores and displays the command line BrewDock ran.
  When a service remains Error after a completed command, feedback points to the
  service log path and permission/sudo guidance. BD-002 adds explicit dashboard
  sudo mode using `/usr/bin/sudo -n` with no password storage.
  BD-003 redesigned the native dashboard, added explicit Quit/Exit actions,
  single-window menu bar restore, and copy controls for service path/log fields.
  BD-004 adds an on-demand Diagnostics panel that reads only a bounded tail of
  the Homebrew-reported log path, shows common failure hints, and keeps log
  snapshots in memory only.
- Verification run to confirm it: `swift test` PASS (19 tests), `swift build`
  PASS, `harness-cli story verify BD-004` PASS, and `./init.sh` PASS on
  2026-06-16. Earlier `swift run BrewDock` launch smoke saw one BrewDock window
  visible to System Events.

## Changes this session

- Product pivot recorded via decision
  `docs/decisions/0002-native-brewdock-macos-app.md`.
- BD-001 story added and marked passing with evidence.
- Native BrewDock app scaffolded under `BrewDock/` with SwiftUI dashboard,
  detail panel, action buttons, menu bar extra, SwiftData storage, Homebrew
  runner/client/parser, and refresh/action coordination.
- README, product contract, architecture, security/reliability/design docs,
  templates, and harness validation notes updated for SwiftUI/SwiftData.
- BD-003 added and completed: redesigned sidebar/list/detail/action surfaces and
  added Quit in the toolbar, command menu, and menu bar extra.
- Impeccable context files added under `.agents/context/` so the installed
  Impeccable skill can read product/register context.
- Follow-up fix: dashboard scene now uses a single `Window`; menu bar Open
  BrewDock foregrounds the registered running dashboard window instead of
  opening duplicate windows; detail rows expose copy buttons for plist,
  command, working directory, and log paths; Start on a loaded errored service
  executes the existing restart command for recovery.
- Follow-up fix: action-history rows now show selectable/copyable command lines
  using `BrewCommandResult.displayLine`, with a `brew services ...` fallback for
  older entries.
- Follow-up fix: Error services now show a detail warning even without a JSON
  error string, include copyable log path when available, and post-action
  feedback no longer says success if refresh still reports Error.
- BD-002 completed: added explicit sudo action mode, confirmation, non-shell
  `/usr/bin/sudo -n` invocation construction, root-service gating, and tests.
- BD-004 completed: added explicit service diagnostics log viewer, in-memory
  log snapshots, common failure hints, Open/Reveal/Copy path controls, story and
  decision record, and tests for bounded log reading/path validation.

## Still broken or unverified

- Native UI automation is not implemented.
- Menu bar click-through was not automated; real `brew services` mutating
  platform smoke should only run on a controlled Mac where service mutations are
  acceptable.
- Real sudo/root service platform smoke has not been run; sudo mode requires
  cached authorization from `sudo -v` because BrewDock does not collect
  passwords.
- Real service-log diagnostics smoke has not been run; Diagnostics intentionally
  does not read root-protected logs through sudo and does not stream logs.
- Durable harness DB still retains legacy `US-*` rows; they were marked
  `blocked` as superseded, and backlog #2 records the pruning friction.

## Next best action

- Run `./init.sh` to confirm the baseline.
- Optionally run `swift run BrewDock` for manual UI smoke.
- No unfinished feature is currently listed in `feature_list.json`; a packaged
  privileged-helper replacement for sudo mode would be a new high-risk story.
- A smaller next task could add native UI automation for the existing MVP.
- Manual smoke checklist: run `swift run BrewDock`, confirm menu-bar Open
  BrewDock foregrounds the existing window without duplicates, toolbar Quit,
  menu-bar Quit, refresh, service selection, copy buttons, detail panel layout,
  and Diagnostics Load/Open/Reveal/Copy behavior on a service with a log path.

## Commands

```bash
./init.sh                                   # startup
scripts/build-cli.sh                        # build the harness CLI
scripts/bin/harness-cli feature sync        # mirror feature_list.json -> DB
scripts/bin/harness-cli query matrix        # proof status
swift test                                  # baseline verification
swift build                                 # build app target
swift run BrewDock                          # launch app
```
