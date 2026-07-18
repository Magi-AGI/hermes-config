# Compaction queue / root-scoped coordinator review pattern

Use this reference when a Hermes implementation plan introduces a cross-session or cross-profile coordinator, especially a SQLite semaphore/queue for compaction, kanban, gateway, desktop backend-pool, or other multi-profile worker herds.

## Core lesson

Do not treat a similarly named existing database as a shared coordinator until Gate 0 proves the exact path identity across every participating process. In Hermes, profile-local `state.db` is anchored to the active/profile `HERMES_HOME`; desktop/gateway and kanban worker paths can intentionally switch `HERMES_HOME` per profile. A semaphore in profile-local `state.db` can silently become “one slot per profile,” making `max_concurrent=1` look healthy while failing to bound the herd.

For cross-profile local coordination, prefer a root-scoped coordinator path following the kanban board precedent:

- resolve through `get_default_hermes_root()` or the project’s equivalent root helper;
- use a dedicated coordinator DB when lifecycle/schema concerns differ from the existing root DB;
- allow a path override only for tests/unusual deployments, not behavior tuning;
- resolve the path at call time, not at import time.

## Gate 0 proof checklist

Before implementing queue behavior or call-site wiring, require a path-helper-only phase and an executable Gate 0 proof:

1. Add only root-path helpers, e.g. `compaction_home()` / `compaction_db_path()`.
2. Run real subprocesses, not threads or mocks, under one temp root with divergent profile homes:
   - `HERMES_HOME=<root>`
   - `HERMES_HOME=<root>/profiles/a`
   - `HERMES_HOME=<root>/profiles/b`
3. Assert all coordinator paths are identical and equal to the root-scoped DB.
4. Assert profile-local `state.db` paths differ. This contrast is the regression assertion.
5. Add call-time resolution tests: import under root/profile A, then change `HERMES_HOME` or the coordinator path override to root B before calling the helper. A cached path must fail.
6. Assert helper import/path resolution creates no DB, WAL, or SHM files.
7. Negative-control the test by temporarily reverting to the rejected profile-local substrate; the test must fail. Remove all negative-control residue and grep for it before checkpointing.

## Slot primitive review checklist

For leased semaphore primitives:

- Keep typed outcomes distinct: `ACQUIRED`, `DENIED`, `COORDINATOR_ERROR`.
- `DENIED` only means a successful transaction observed live slot count at/above max.
- Any `sqlite3.Error`, unexpected exception, malformed config value, or version skew should become `COORDINATOR_ERROR`, never `DENIED`, so callers can fail open rather than freeze compaction forever.
- Use an atomic write transaction (`BEGIN IMMEDIATE` or equivalent) around reclaim/count/insert so two contenders cannot both count zero and insert.
- Add real cross-profile multi-process concurrency tests with `max_concurrent=1` and assert non-overlapping hold intervals, not just “each holder saw count 1.” A profile-scoped bug can pass count-only assertions.
- Add first-use/schema contention tests where multiple processes race an empty coordinator root.
- Diagnostic reads should be side-effect free on missing DBs. Missing DB can mean healthy empty load; malformed existing DB should return an error shape, not false healthy zero.
- If schema version constants exist, stamp/read actual metadata or remove the constant.

## Config / rollout checklist

- Keep feature defaults dark until rollout is explicitly user-approved: e.g. `enabled: false`.
- Route/path override env vars are distinct from behavior tunables. Behavior tunables belong in config, not `HERMES_*` env vars unless the project’s conventions say otherwise.
- Update stale tests/comments from “config absent” to “config present but default-dark/no activation.”
- Add no-caller/no-wiring guards using AST/import/call checks, not brittle substring searches. Prose and docs may legitimately mention symbols.
- When reviewers return `approve_with_notes`, resolve cheap ambiguity before committing if it prevents drift in the next phase.

## Runtime wiring checklist

When the dark coordinator is wired into a runtime path:

- Place admission after any narrower per-session lock, but before the first external side effect. For compaction this means before `memory_manager.on_pre_compress`, status emission, summarizer calls, archive/rotation, or message mutation.
- Treat `DENIED` as a true no-op: messages unchanged, no pre-compress hook, no user-facing “compacting/compressing” status, no rotation/archive, and normal turn/tool flow continues. If callers previously announced compaction before invoking the runtime helper, move that status inside the helper after admission or teach callers to respect a published “deferred” decision.
- Treat `COORDINATOR_ERROR` and version-skew/import `AttributeError` as fail-open: compact unbounded rather than freezing future compaction. Keep this distinct from `DENIED` in both behavior and metrics.
- Add explicit escape hatches for fit-failure pressure and progress insurance. Hard-wall bypass should use the actual context budget variable, not the ordinary compaction threshold; wait-cap bypass should happen only on the next natural re-check after the pending duration exceeds the cap, not via a background wakeup.
- Start lease refresh only while work is actually running, bound refresher tolerance to at most one TTL, and release slots in the same outer finally/cleanup path as the per-session lock.
- Add static and runtime tests for user-visible status truth: no pre-call “compressing/compacting” from caller branches that can later be `DENIED`; first denial is silent; delayed queued notices must not contain the status marker that the gateway maps to “compacting.”

## Observability / diagnostics checklist

For default-dark coordinator features, observability is useful but must not become an activation path:

- Use the project’s existing lightweight metrics sink before adding an external dependency. In Hermes compaction work this was `agent/compaction_metrics.py` with in-process counters/gauges/observations.
- Disabled/default-off paths should record no queue metrics and should not import or open the coordinator. Metrics should describe a queue that actually ran, not a feature that is merely configured.
- Record slot load gauges from committed transaction results (`SlotResult.slots_in_use/max_concurrent`) rather than polling the DB just to fill a gauge.
- Keep `DENIED` counters separate from fail-open counters. `DENIED` means the queue successfully observed capacity; `failopen{reason=coordinator_error}` means the queue is not enforcing the bound and should be alertable.
- Record wait seconds before clearing pending state on wait-cap bypass, and count reclaimed expired slots by amount, not just once.
- Read-only diagnostics may inspect slot load, but must not create the coordinator DB on a cold root and must not report a corrupt/unreadable DB as healthy zero. Return a normalized `{ok, error, slots_in_use, slots_max, holders}` shape instead of raising in UI/CLI paths.
- When adding such diagnostics, update stale “only compaction path may import the coordinator” tests narrowly: allow the diagnostics module to call only the read-only load helper, while mutating primitives (`try_acquire`, `refresh`, `release`) remain confined to the coordinator and runtime compaction path.

## Reviewer packet pitfalls

- Include untracked files explicitly; plain `git diff` omits new coordinator modules/tests.
- If a reviewer reports a packet path outside its sandbox/workspace, inline or bundle the diff and verification evidence.
- Treat checkpoint self-reports as untrusted until Hermes reruns verification. If a child agent reports that tests were gated by permissions, do not ask the user to decide until Hermes has tried the same command directly from the control room; the parent session may have permission/environment access that the child did not.
- If Claude exits at max turns after edits, inspect partial state and run tests before deciding whether to continue, checkpoint-only, or rollback.
