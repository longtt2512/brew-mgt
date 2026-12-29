# Story: BD-007 Safe uninstall with dependents check

- **Id:** BD-007
- **Lane:** high-risk (destructive brew action)
- **Status:** done
- **Intake type:** spec-slice
- **Product docs affected:** docs/product/PRODUCT.md
- **Decision record:** covered by Decision 0001 execution boundary.

## User Story

As a developer cleaning up Homebrew, I want to uninstall a package only
after seeing which other packages depend on it, so I never accidentally
break my environment.

## Scope

In scope: Uninstall button with destructive confirmation, lazy-load of
`brew uses --installed <name>` per selected formula, dependents warning
panel, `canSafelyUninstall` derived flag, cask uninstall with `--cask`.

Out of scope: `--ignore-dependencies` flag (never exposed), bulk uninstall.

## Behavior / Acceptance Criteria

1. Given a formula with dependents, when selected, then BrewDock loads
   `brew uses --installed <name>` and displays a warning panel.
2. Given dependents exist, when Uninstall is confirmed, then the
   confirmation message names them.
3. Given a cask, when Uninstall is confirmed, then BrewDock runs
   `brew uninstall --cask <name>`.

## Validation (proof)

| proof        | expected | how                                               |
| ------------ | -------- | -------------------------------------------------- |
| unit         | yes      | parsesDependentsLines, canSafelyUninstall tests     |
| integration  | yes      | swift build compiles uninstall + confirmation UI   |
| e2e          | no       | not implemented                                   |
| platform     | no       | manual real uninstall smoke pending               |

Verify command: `swift test`

## Durable layer

Registered via `harness-cli story add/update`; mirrored by `feature sync`.
