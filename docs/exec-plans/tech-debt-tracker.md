# Tech Debt Tracker

Known shortcuts, their cost, and the repayment plan. Add an entry whenever a
decision trades long-term cleanliness for short-term progress. Review before
benchmark runs and cleanup passes.

| id | item | why taken | cost / risk | repayment plan | status |
| -- | ---- | --------- | ----------- | -------------- | ------ |
| TD-001 | No app code; validation ladder is aspirational | Harness-first bootstrap | Cannot mechanically prove product behavior yet | BrewDock SwiftPM app scaffolded; `swift test` wired into `init.sh` | done |
| TD-002 | Harness CLI not built/compiled in CI | No Rust toolchain at authoring time | CLI could fail to build | Run `scripts/build-cli.sh`; add a CI job | open |
| TD-003 | Phase-5 CLI commands (audit/propose/intervention) not implemented | Scope of v0 | No automated drift/intervention tracking | Implement when friction justifies it (see HARNESS_BACKLOG) | open |
| TD-004 | No native UI automation or real-brew platform smoke in the automated suite | MVP scope keeps host mutations manual | Visual regressions and Homebrew-version differences require manual checks | Add UI automation and controlled `brew services` platform smoke in a future validation story | open |

Close an item by setting status to `done` and noting the commit/plan that repaid
it.
