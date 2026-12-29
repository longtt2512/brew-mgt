# Design

UI and code design conventions for BrewDock.

## UI Design

- Native macOS utility feel: compact table, sidebar filters, toolbar actions,
  detail panel, and menu bar extra.
- SwiftUI views do not create `Process` instances or build Homebrew arguments.
- Keep destructive actions explicit. Kill requires confirmation.
- Empty and error states should be direct and useful.
- Provide an explicit Quit/Exit affordance in the app chrome and menu bar.
- Diagnostics belong in the selected-service inspector, below core service
  details, and must look like an explicit tool rather than passive telemetry.

## Code Design

- **Layering** per `docs/ARCHITECTURE.md`: SwiftUI features → app services →
  `HomebrewClient` → `BrewCommandRunner`.
- **One Homebrew boundary.** Only the runner executes `Process`.
- **Structured parsing.** Use JSON parsing, not human-readable output scraping.
- **Small models.** `BrewService` and `BrewServiceInfo` are domain structs;
  SwiftData classes store only preferences/history/settings.
- **Async all the way.** Homebrew operations are async and coordinated to avoid
  overlap with auto-refresh.
- **Diagnostics stay ephemeral.** Log snapshots are loaded on demand and held in
  memory; SwiftData stores preferences and action history, not log contents.

## Naming

- Feature folders mirror the app surface: Dashboard, MenuBar, Actions.
- Core folders mirror responsibilities: Homebrew, Services, Models, Storage.
- Test names state behavior: `parsesServicesListJsonDefensively`,
  `fallsBackToUsrBinEnvBrew`.

## Conventions

- `swift test` is the baseline verification command.
- Comments and identifiers in English.
- Add comments only where behavior is not self-explanatory.
