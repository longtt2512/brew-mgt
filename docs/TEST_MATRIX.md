# Test Matrix

The behavior-to-proof control panel. Each product behavior maps to the proof
that shows it works. The **durable source of truth** is the SQLite database —
query it with:

```bash
scripts/bin/harness-cli query matrix            # human-readable yes/no
scripts/bin/harness-cli query matrix --numeric  # 1/0, for copying into story update
```

This markdown table is the human-readable seed. Keep it roughly in sync, but
when they disagree the CLI output (backed by `harness.db`) wins.

## Proof Columns

- **unit** — Swift tests for parser, status mapping, path detection, command
  construction, and persistence models.
- **integration** — app target builds and Homebrew client boundaries compile
  against fixtures/mocks.
- **e2e** — UI automation of the native app.
- **platform** — smoke check against real `brew` on a controlled machine.

`1`/`yes` = proof exists and passed. `0`/`no` = not yet.

## Seeded Behaviors

| Story  | Behavior                                      | Lane      | unit | integration | e2e | platform |
| ------ | --------------------------------------------- | --------- | ---- | ----------- | --- | -------- |
| BD-001 | BrewDock MVP for user-level Homebrew services | high-risk | yes  | yes         | no  | no       |
| BD-002 | Explicit sudo service actions               | high-risk | yes  | yes         | no  | no       |
| BD-003 | Redesign BrewDock UI and add explicit exit    | normal    | yes  | yes         | no  | no       |
| BD-004 | On-demand service diagnostics log viewer     | high-risk | yes  | yes         | no  | no       |

As stories are implemented, update the durable record:

```bash
scripts/bin/harness-cli story update --id BD-001 --unit 1 --integration 1 --e2e 0 --platform 0
```

Do not mark `platform` proofs as passing in CI — they require a real machine
with Homebrew and belong to the `test:platform` lane.
