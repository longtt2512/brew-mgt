# Story: BD-008 Orphan detection via brew autoremove dry-run

- **Id:** BD-008
- **Lane:** normal
- **Status:** done
- **Intake type:** spec-slice
- **Product docs affected:** docs/product/PRODUCT.md
- **Decision record:** none (dry-run, read-only detection; removal stays per BD-007 Uninstall)

## User Story

As a developer wanting to reclaim disk space, I want to find which
Homebrew packages are unneeded (no dependents) with a single click, so I
know what is safe to remove.

## Scope

In scope: "Detect Orphans" toolbar button in Packages mode, `brew
autoremove --dry-run` runner, `BrewPackageParser.parseOrphans`, Orphans
sidebar filter, per-package orphan notice panel in detail view.

Out of scope: running actual `brew autoremove` (user removes via Uninstall
per package), persistent orphan state across app launches.

## Behavior / Acceptance Criteria

1. Given "Detect Orphans" is tapped, then `brew autoremove --dry-run`
   output is parsed and orphan names are set in PackageStore.
2. Given orphans detected, then feedback shows the count and names; the
   Orphans filter count updates accordingly.
3. Given output with "Nothing to autoremove", then orphanNames is empty
   and feedback confirms no orphans.

## Validation (proof)

| proof        | expected | how                                                    |
| ------------ | -------- | ------------------------------------------------------- |
| unit         | yes      | parsesOrphanAutoremoveDryRun, parsesOrphansEmptyCases   |
| integration  | yes      | swift build compiles orphan toolbar/store/filter path   |
| e2e          | no       | not implemented                                         |
| platform     | no       | manual dry-run smoke pending on controlled machine      |

Verify command: `swift test`

## Durable layer

Registered via `harness-cli story add/update`; mirrored by `feature sync`.
