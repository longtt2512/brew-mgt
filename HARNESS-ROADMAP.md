# HARNESS-ROADMAP.md

> Copy file này sang session mới hoặc repo mới để agent bắt đầu build standalone harness.
> Written: 2026-12-29. Owner: Long Truong.

---

## Mục tiêu

Build một **standalone Harness Engineering repo** — không gắn với BrewDock hay
bất kỳ product app nào — theo hai phase:

1. **Harness Engineering chuẩn**: agent-first operating model đầy đủ, mọi
   tool/template/durable layer từ đầu, có thể áp dụng cho bất kỳ project nào.
2. **Graph Engineering**: harness tiến hóa thành đồ thị — features, decisions,
   traces, và dependencies trở thành nodes/edges có thể query, visualize, và
   reason over.

---

## Phase 1 — Harness Engineering chuẩn

### Những gì BrewDock PoC đã làm đúng (giữ lại)

| Thành phần | Mô tả |
|---|---|
| `AGENTS.md` entrypoint | Universal shim, đọc đầu tiên mọi session, stable |
| Feature intake + risk lanes | `tiny/normal/high-risk`, classify trước khi code |
| `feature_list.json` | Human/agent-editable source of truth, evidence bắt buộc |
| SQLite durable layer + Rust CLI | `harness-cli` cho intake, stories, decisions, traces, backlog |
| Decision records | Markdown file + DB record, bắt buộc cho high-risk |
| Traces | Mỗi task phải record trace sau khi done |
| Growth-from-friction | `backlog add` khi gặp friction thay vì im lặng |
| Task loop có checkpoints | classify → record → verify → trace (không bỏ bước) |
| Validation ladder | quick → integration → e2e → platform |

### Những gì cần sửa/thêm trong harness mới

#### 1. Validation thực sự ở tầng `e2e` và `platform`
- BrewDock để hai tầng này là "future/manual". Harness mới phải có ít nhất
  một smoke script tự động cho `e2e` (không cần full UI automation).
- Thêm `smoke-local.sh` chạy được trong CI: build + launch + probe.

#### 2. `init.sh` fail-fast thực sự
```bash
set -euo pipefail
# Kiểm tra harness-cli trước khi làm bất cứ gì
./scripts/bin/harness-cli --version || {
  echo "harness-cli not built. Run scripts/build-cli.sh first."
  exit 1
}
```

#### 3. Traces luôn được record — verify trong `init.sh`
```bash
# In ra 3 traces gần nhất khi khởi động
scripts/bin/harness-cli query traces --last 3
```

#### 4. Harness version label
- Thêm `HARNESS_VERSION=v0.1` vào `AGENTS.md` header.
- Tăng mỗi khi có structural change (task loop, schema, risk rules).

#### 5. Prune legacy/stale rows
- Schema nên có `archived_at` column cho stories/decisions.
- `harness-cli story archive --id <id>` thay vì chỉ `--status blocked`.

#### 6. Session health check script
Thay vì chỉ `init.sh`, thêm `session-health.sh`:
```bash
#!/bin/bash
# Checks: harness-cli alive, DB schema version, feature_list sync, baseline verify
```

---

## Phase 2 — Graph Engineering

### Concept

Graph Engineering = harness state được model hóa và query như một đồ thị:
- **Nodes**: features, decisions, traces, stories, intakes, backlog items
- **Edges**: "feature X requires decision Y", "trace T advanced story S",
  "story A blocks story B", "decision D supersedes D2"
- **Queries**: "show me the dependency path to pass BD-008", "what decisions
  are undocumented high-risk features relying on?", "find the critical path
  to MVP complete"

### Lý do graph thay vì relational

SQLite hiện tại đủ cho tracking nhưng không cho reasoning. Graph cho phép:
- **Impact analysis**: "nếu tôi thay đổi decision X, những gì bị ảnh hưởng?"
- **Dependency tracing**: tự động detect circular deps giữa features
- **Coverage gaps**: "features nào không có decision record backing?"
- **Agent navigation**: agent có thể traverse graph thay vì đọc toàn bộ docs

### Tech stack đề xuất

| Layer | Option A (đơn giản) | Option B (production) |
|---|---|---|
| Graph storage | SQLite + adjacency table | DuckDB hoặc embedded graph (kuzudb) |
| Query | SQL with recursive CTE | Cypher-like DSL hoặc custom |
| Visualization | Mermaid export từ CLI | D3.js web UI |
| Agent interface | `harness-cli graph query` | MCP server |

**Khởi đầu với Option A**: thêm `edges` table vào schema hiện tại.

```sql
CREATE TABLE edges (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    from_type  TEXT NOT NULL,  -- 'story' | 'decision' | 'trace' | 'intake'
    from_id    TEXT NOT NULL,
    edge_type  TEXT NOT NULL,  -- 'requires' | 'blocks' | 'supersedes' | 'advances' | 'records'
    to_type    TEXT NOT NULL,
    to_id      TEXT NOT NULL,
    created_at TEXT NOT NULL
);
```

Và CLI commands:
```bash
harness-cli graph add-edge --from story:BD-006 --edge requires --to decision:0001
harness-cli graph query --from story:BD-008 --depth 2
harness-cli graph export --format mermaid
```

---

## Checklist để bắt đầu repo harness mới

```bash
# 1. Init repo
mkdir my-harness && cd my-harness && git init

# 2. Copy structure từ brew-mgt (các file quan trọng)
# - AGENTS.md (stripped of BrewDock-specific refs)
# - CLAUDE.md
# - feature_list.json (empty: { "features": [] })
# - init.sh (với fail-fast)
# - claude-progress.md, session-handoff.md, clean-state-checklist.md
# - docs/HARNESS.md, docs/FEATURE_INTAKE.md, docs/ARCHITECTURE.md
# - docs/TEST_MATRIX.md
# - docs/templates/
# - scripts/ (toàn bộ Rust CLI + schema)
# - Cargo.toml, Cargo.lock

# 3. Build CLI
scripts/build-cli.sh
scripts/bin/harness-cli init

# 4. Sync features (rỗng ban đầu)
scripts/bin/harness-cli feature sync

# 5. Add first feature: harness-itself
# feature: "graph-layer" — add edges table và graph CLI
```

---

## Những điều cần tránh (lessons from BrewDock PoC)

1. **Đừng tie harness logic vào product app** — harness phải work ngay cả khi
   không có product nào. BrewDock mixing `swift test` làm verify command là ổn
   cho PoC nhưng không scalable.

2. **Đừng để traces bị optional** — nếu task loop không enforce trace, durable
   history rỗng. Thêm assertion vào `init.sh`: "warn nếu last trace > 2 days ago."

3. **Đừng để `feature sync` là thứ duy nhất gắn JSON và DB** — cần `story
   verify-all` chạy trong CI để phát hiện drift giữa JSON và DB.

4. **Đừng bỏ qua legacy rows** — BrewDock có `US-*` rows bị blocked từ 2026-06,
   chưa được archive. Harness mới cần `archive` command từ đầu.

5. **Đừng gọi `passing` khi chỉ có unit proof** — platform proof cần được rõ
   ràng là `no` và có timeline cụ thể để run.

---

## References

- OpenAI Harness Engineering: https://openai.com/index/harness-engineering/
- Learn Harness Engineering: https://walkinglabs.github.io/learn-harness-engineering/en/
- repository-harness: https://github.com/hoangnb24/repository-harness
- KuzuDB (embedded graph): https://kuzudb.com/
- DuckDB (analytical SQL): https://duckdb.org/
