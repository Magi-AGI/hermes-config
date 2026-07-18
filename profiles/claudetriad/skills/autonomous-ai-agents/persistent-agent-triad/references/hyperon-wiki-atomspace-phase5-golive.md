# Hyperon Wiki AtomSpace Phase 5 go-live triad lessons

Use this reference when running a Claude/Gemini/Codex triad for the Hyperon Wiki AtomSpace mirror production go-live or similar write-through mirror activation.

## Control-room posture

- Start read-only. Build local triad artifacts first; do not SSH to prod/dev, migrate, restart services, flip env vars, or edit repo/wiki until the user explicitly approves that packet.
- If the local repo is dirty/stale or belongs to a concurrent workstream, do not mutate it. Use `origin/main` snapshots (`git show origin/main:<path>`) or create a clean worktree/clone after approval.
- Record session IDs/thread IDs in the workstream `state.json` and preserve packets/reviews/resolutions.

## Required Phase 5 review packet topics

For AtomSpace mirror go-live, the first Claude packet should cover:

1. activation sequence and rollback/fail-closed states;
2. managed sidecar/drain/scheduler service design;
3. durability vs fast rebuild tradeoff;
4. observability/alerting wiring;
5. production safety gates;
6. next smallest safe packet.

Keep it explicitly read-only until reviewers close blockers.

## Activation ordering pitfall

If `ATOMSPACE_MIRRORING_ENABLED=false`, the save hook exits before the outbox writer. Env-last activation only works if a strict write-quiescent window spans from before bootstrap `a_start` through env activation. For live writes, set `ATOMSPACE_MIRRORING_ENABLED=true` on every write-capable process after all mirror migrations/mirror_state exist but before bootstrap snapshots `a_start`, while drain remains paused.

This does not by itself make reads safe; it only prevents missed writes.

## Readiness-gate pitfall

Do not assume the read API fully fail-closes just because the read-consistency port is gated. In this session, reviewers found that no-wait card reads and aggregate reads can bypass per-event readiness checks, while the production read client may bind independently of the mirroring env gate. Treat a mirror-wide `mirror_ready?` gate as a pre-go-live blocker unless source proves all read endpoints return `503 mirror_not_ready` until bootstrap/rebuild is complete and verified.

Tests should cover no-wait card reads, aggregate reads, quarantine/admin reads, bootstrap-in-progress, and sidecar crash/rebuild windows.

## Fast rebuild semantics

Fast rebuild with in-memory `PyListSpace` can be acceptable only as a coordinated fail-closed procedure, not bare `Restart=on-failure` into service:

1. sidecar crash/stop makes reads return not-ready;
2. drain stops/refuses to apply;
3. operator/health-gated rebuild asserts empty Space;
4. bootstrap or replay restores required atoms;
5. drift/readiness verification passes;
6. drain + reads resume.

Remember that bulk bootstrap may restore card/reference atoms but not delivered provenance/history atoms. Ask the user whether in-Space provenance must survive sidecar restart; if yes, the rebuild path needs delivered-outbox replay or persistence rather than bulk-load only.

## Managed service/socket checks

- Confirm actual process users via read-only inventory before drafting units.
- Socket mode alone is not enough if the run directory is `0700`; either deploy same-user or make run-dir mode/group configurable.
- Never use broad `pkill -f atomspace_mirror_sidecar`; manage by pidfile/systemd.
- A drain unit needs a real daemon entrypoint that boots Decko and calls the drain loop; a scheduler needs explicit invocation and a real alert sink, not just definitions in a mod initializer.

## Recommended sequence

When reviewers disagree between “inventory first” and “PR first,” reconcile as:

1. read-only SSH inventory to gather prod/dev facts (migrations, env, users, sockets, Python/hyperon, Gemfile/rufus, memory/disk, concurrent worktree state);
2. source-level PR/runbook off-prod for drain runner, scheduler/alerting, read readiness gate, fail-closed rebuild, socket topology, and chosen provenance durability path;
3. only then plan activation.
