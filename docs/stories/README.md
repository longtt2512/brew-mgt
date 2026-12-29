# Stories

Story packets — story-sized units of work derived from `docs/product/`. Create
new ones from `docs/templates/story.md` and register them in the durable layer
with `scripts/bin/harness-cli story add`.

## Active backlog

| id     | title                              | lane      | status   |
| ------ | ---------------------------------- | --------- | -------- |
| BD-001 | BrewDock MVP for Homebrew services | high-risk | done |
| BD-002 | Explicit sudo service actions | high-risk | done |
| BD-003 | Redesign BrewDock UI and add explicit exit | normal | done |
| BD-004 | On-demand service diagnostics log viewer | high-risk | done |

Legacy `US-*` story packets document the superseded Spring Boot service
direction. Keep them for historical context unless a cleanup story removes or
archives them. Status here is a convenience view; the durable status lives in
`harness.db` (`harness-cli query matrix` / `story`).
