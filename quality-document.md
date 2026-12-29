# Quality Document

A health snapshot of the **codebase itself**, graded over time. This is distinct
from `evaluator-rubric.md`:

- Evaluator rubric -> "Did the agent do good work this session?"
- Quality document -> "Is the project getting stronger or weaker over time?"

Grade each item **A-D**. Read this before a session to find the weakest area;
update it after significant sessions, before benchmark comparisons, after
cleanup passes, and when onboarding a new agent/model.

## Snapshot — 2026-06-16

### Product Domains

| domain | verification | agent legibility | test stability | key gaps | grade |
| ------ | ------------ | ---------------- | -------------- | -------- | ----- |
| services MVP | `swift test`, `swift build` | A | A | no automated UI/platform smoke | B |
| persistence | SwiftData in-memory test | A | A | no migration/versioning tests | B |
| dashboard UI | `swift build` | A | n/a | no UI automation/manual screenshot proof | B |
| menu bar | build only | B | n/a | no UI automation | B |
| diagnostics | `swift test`, `swift build` | A | A | no real service-log platform smoke | B |
| root service actions | `swift test`, `swift build` | B | A | no real sudo platform smoke; privileged helper not designed | C |

### Architectural Layers

| layer | boundary enforcement | agent legibility | grade |
| ----- | -------------------- | ---------------- | ----- |
| SwiftUI features | compile-time module boundary; no direct `Process` usage | A | B |
| app services | `ServiceStore`, `ServiceActionExecutor`, `RefreshCoordinator` | A | B |
| local diagnostics | `ServiceLogReader` bounded file reads via `ServiceStore` | A | B |
| Homebrew client port | `HomebrewClient` protocol | A | A |
| command runner | single `Process` execution path with argument arrays | A | A |
| SwiftData storage | explicit container/models | A | B |

BD-001 through BD-004 are materially stronger than the bootstrap state: app code
exists, the baseline verifier is mechanical, high-risk Homebrew execution is
centralized, sudo action mode is explicit, and log diagnostics are bounded and
non-persistent. The remaining quality gap is automated evidence for native UI
flows, real Homebrew platform behavior, and real service-log diagnostics.

## Harness Simplification Tie-In

Every harness component encodes an assumption about what the model cannot do. As
models improve, assumptions go stale. To test whether a component still earns
its place: snapshot this document, remove one component, run the benchmark task
suite, snapshot again. If grades did not drop, the component was overhead; if
they dropped, restore it. Record each experiment here.

| date | component removed | grade delta | kept? |
| ---- | ----------------- | ----------- | ----- |
|      |                   |             |       |
