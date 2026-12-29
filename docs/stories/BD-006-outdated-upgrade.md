# Story: BD-006 Outdated detection and explicit upgrade/pin/unpin

- **Id:** BD-006
- **Lane:** high-risk (mutating brew state)
- **Status:** done
- **Intake type:** spec-slice
- **Product docs affected:** docs/product/PRODUCT.md
- **Decision record:** covered by Decision 0001 execution boundary (explicit
  allowlisted brew commands, argument arrays, no shell strings). No new
  boundary introduced.

## User Story

As a developer, I want to see which installed packages are outdated and
explicitly upgrade one, or pin/unpin a formula to freeze upgrades, so that
version drift on my machine stays under control.

## Scope

In scope: merge `brew outdated --json` into inventory (outdated names +
current_version), Outdated badge and Available column, Upgrade/Pin/Unpin
buttons in package detail with confirmation for mutating upgrade path.

Out of scope: bulk upgrade-all, scheduled upgrades, cask pin/unpin (brew
limitation), SwiftData history for package actions.

## Behavior / Acceptance Criteria

1. Given a formula older than current, when inventory loads, then the row
   shows an Outdated badge and the Available version column.
2. Given an outdated package, when Upgrade is confirmed, then BrewDock runs
   `brew upgrade <name>` (or `brew upgrade --cask <name>`) and refreshes.
3. Given a formula, when Pin is chosen, then `brew pin <name>` runs and the
   Pinned badge/status appears after refresh.

## Validation (proof)

| proof        | expected | how                                                        |
| ------------ | -------- | ----------------------------------------------------------- |
| unit         | yes      | mergesOutdatedInfoIntoFormulae, parsesOutdatedCasksAndFormulae, buildsPackageActionArguments |
| integration  | yes      | swift build compiles action UI/store paths                  |
| e2e          | no       | not implemented                                             |
| platform     | no       | manual real upgrade/pin smoke pending                       |

Verify command: `swift test`

## Notes / Risks

- Pin/Unpin intentionally hidden for casks (brew pin targets formulae only).

## Durable layer

Registered via `harness-cli story add/update`; mirrored by `feature sync`.
