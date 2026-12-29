# Story: BD-005 Installed package inventory (formulae + casks)

- **Id:** BD-005
- **Lane:** normal
- **Status:** done
- **Intake type:** spec-slice
- **Product docs affected:** docs/product/PRODUCT.md
- **Decision record:** none (read-only inventory, no new execution boundary)

## User Story

As a developer with many Homebrew installs, I want a native list of every
installed formula and cask with versions, so that I can see what is actually
on my machine before deciding what to remove or upgrade.

## Scope

In scope: Packages mode in the dashboard (sidebar filters, summary strip,
table list, detail view), `BrewPackage` model, defensive parsers for
`brew info --json=v2 --installed` and `brew list --cask --versions`,
`PackageStore`, `HomebrewPackageClient` boundary, lazy dependents loading.

Out of scope: SwiftData persistence of packages, UI automation, disk-size
computation, real mutating platform smoke.

## Behavior / Acceptance Criteria

1. Given installed formulae, when Packages mode loads, then the table lists
   every formula with installed version and status badge.
2. Given installed casks, when Packages mode loads, then casks appear with
   kind badge and installed version parsed from `--versions` text.
3. Given missing/null JSON fields, when parsing, then records are tolerated
   (defaults) rather than crashing.
4. Given filters (All/Formulae/Casks/Outdated/Pinned/Orphans) and search,
   when used, then the visible list narrows accordingly.

## Validation (proof)

| proof        | expected | how                                                       |
| ------------ | -------- | ---------------------------------------------------------- |
| unit         | yes      | parsesInstalledFormulaeJson, parsesCaskVersionsText tests   |
| integration  | yes      | swift build compiles store/client/UI                      |
| e2e          | no       | native UI automation not implemented                      |
| platform     | no       | manual real-brew smoke pending on controlled machine      |

Verify command: `swift test`

## Notes / Risks

- `brew info --json=v2 --installed` shape varies slightly across brew
  versions; parser defaults missing fields instead of throwing.

## Durable layer

Registered via `harness-cli story add/update`; mirrored by `feature sync`.
