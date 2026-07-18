# GAIA DI incremental runtime checkpoints (T1–T4 + packaging)

Use this reference when continuing a Claude-led triad over a DI scaffold in `EARTHwise-Ventures/ai-server` or a similar incremental runtime architecture slice, especially when moving from untracked reviewed scaffold to a clean local packaging commit.

## Checkpoint structure that worked

- Keep each packet narrow and milestone-named (`T1 contracts`, `T2 RuntimeStateStore`, `T3 contexts/cache`).
- Treat earlier untracked checkpoint files as owned scaffold, not as committed baseline. Reviewer packets must include full contents for new/untracked files; `git diff` only shows tracked dirt and will miss load-bearing files.
- Keep `.claude/settings.local.json` explicitly out of scope: local/unstaged, do not normalize, revert, stage, or explain it as part of the implementation.
- Require Claude to write a checkpoint file, but independently verify with Hermes commands before reviewer dispatch.
- If Claude cannot run pytest because of permission/tool state, have Claude state that plainly and run the authoritative pytest from Hermes.

## Python/pytest command hygiene on Windows Git Bash

Use `env PYTHONPATH=. ...` in packets and verification snippets. Avoid bare `PYTHONPATH=. uvx ...` inside nested Windows/Git-Bash/agent command paths because wrappers can misparse it. Known-good gate shape:

```bash
env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest chat/tests/test_di_import_smoke.py chat/tests/test_di_contracts.py chat/tests/test_di_runtime_state_store.py chat/tests/test_di_context_cache.py -p no:cacheprovider -q
env PYTHONPATH=. python3 -m compileall -q di chat/tests/test_di_import_smoke.py chat/tests/test_di_contracts.py chat/tests/test_di_runtime_state_store.py chat/tests/test_di_context_cache.py
git diff --check
```

## Reviewer-packet evidence hygiene

- For untracked Python modules/tests, embed full file contents or an explicit untracked-file artifact bundle. Do not rely on `git diff --stat` or `git diff` alone.
- Run the reviewer packet generation command, then verify it contains successful pytest/compile/diff evidence rather than failed scaffolding or quoting artifacts.
- Gemini can include noisy terminal/schema warnings before the `TRIAD_REVIEW` block; extract and save a clean review block before feeding closure packets.
- Gemini may repeat the false “dataclass decorator became torch/_dataclass_impls.pyc” presentation artifact. Treat compileall + pytest + direct source read as decisive evidence; do not ask Claude to “fix” a non-defect.

## DI runtime design lessons from T1–T3

- Contracts layer: keep generated protobuf types outside DI core. `ActionProposal.payload` should be a DI `ProposalPayload`, not a `*_pb2` object. Maintain an AST import-boundary guard until it can be promoted to repo-wide CI.
- Replay gates: fail closed. A perspective trace must not read raw server-omniscient replay streams until explicitly filtered/visibility-validated events exist.
- RuntimeStateStore: preserve append-only semantics. Store deep copies on append, return deep-copied event snapshots, and deep-copy nested patch values when folding projections.
- Projection rollback is replay-to-offset only. Tombstones hide entities in projections without physical deletion, and later non-tombstone events recreate fresh entities without resurrecting old fields.
- Context/cache layer: subjective contexts can use per-entity copy-on-write over objective projections. Local tombstones hide one context only. Local recreation after tombstone should start fresh, not from the parent entity.
- Frontier-keyed recall cache keys should include query, context id, scope, mode, policy budget, and dependency frontier. Cache values should deep-copy on put/get.
- `ChangeEvent.invalidation_scope` can be specified as an override to patch keys; if this choice is made, pin it with a test where scope and patch keys differ.
- Conservative objective invalidation across subjective contexts is acceptable if it remains frontier-scoped and not a global flush. Record it as over-invalidation for safety, not as precise COW-aware invalidation.
- DI entity keys/frontier refs/budget keys were declared string-only from T3 onward. Add validation early in the next hardening slice rather than preserving non-string key identity.
- Listener hooks on append are sharp contracts: if a listener exception propagates after the event lands, add a pytest proving the event remains in log/projection and is not rolled back.

## T4 hardening and packaging lessons

- T4 opening hardening should stay narrow before broader schema/generated-binding work: string-only DI entity keys, frontier refs, budget keys, objective patch keys, and listener-exception characterization. Do not let it drift into protobuf regeneration, adapter work, CAI/Hyperon integration, MORK/DAS/Rocks, or hidden-information enforcement.
- Treat objective `ChangeEvent.patch` keys as a pre-append boundary, not a cache-listener concern. Add an `assert_patch_keys(event)`-style guard before copying/appending, and pin atomic rejection with tests proving log, offset, projection, and listeners remain unchanged. Also test direct projection paths (`fold()` / `apply_event()`) so callers cannot bypass the guard.
- If listener exceptions are intentional append semantics, characterize them explicitly: event lands first, projection/log remain updated, the exception propagates, later listeners short-circuit, and removing the failing listener leaves the store usable.
- For policy-budget/frontier/entity key discipline, reject non-string mapping keys/refs with `ContractValidationError`; accept `str` subclasses if that is the chosen contract. Budget scalar values can remain unconstrained if the checkpoint says only mapping keys are in scope.
- Do not overclaim T4 as visibility enforcement. Carry `OWNER_ONLY -> OWNED` retagging, perspective-filtered observation construction, and hidden-information fail-closed tests into the T5 adapter-visibility checkpoint.
- After several untracked reviewed checkpoints, run a distinct **packaging/commit gate** before opening broader work. Have Claude create a feature branch and commit exactly the reviewed scaffold paths, excluding `.claude/settings.local.json`; Hermes then independently verifies `git show --name-status HEAD`, `git show --name-only -- .claude/settings.local.json` is empty, no staged/untracked files remain, compileall passes, and pytest still passes.
- Packaging commits should be reviewed for membership/exclusion hygiene, not full implementation logic if the implementation was already triad-reviewed. Ask reviewers specifically whether the commit contains only intended scaffold paths, whether local settings were excluded, and whether it is safe to report local packaging complete. Push/PR remains a separate explicit user gate.

## T5 adapter visibility boundary lessons

- Treat `filtered_events` as a hard visibility boundary, not as a caller-asserts-safe escape hatch. For T5, raw/opaque dict/list/string/object payloads must not become `PerspectiveTrace(filtering_pending=False)`; require visibility-declaring envelopes and reject opaque payloads with `ContractValidationError`.
- The useful split is: unverifiable/opaque shape -> `ContractValidationError`; declared-but-illegal visibility (`OWNER_ONLY`, `OPPONENT_HIDDEN`, other actor's `OWNED`) -> `HiddenInformationError`. Pin both paths with tests so “unknown” and “known hidden” do not blur together.
- Adapter filtering should drop expected omniscient secrets (`OPPONENT_HIDDEN` and other actors’ owner-scoped events), but trace construction from allegedly filtered events should raise on those tags. Drop-vs-raise asymmetry is correct because filtering and already-filtered admission have different contracts.
- `OWNER_ONLY -> OWNED` retagging belongs in the adapter, not DI core. The core should continue to admit only `OWNED`/`BROADCAST`; the adapter normalizes an actor’s own owner-only replay events before they reach the core.
- Owner-scoped events should require a non-empty `owner_id` at envelope construction. Unattributable owner-scoped data is a leak shape; make it unrepresentable rather than guessing at filter time.
- If adding a T5 test file while it is untracked, include it via a no-index diff bundle or full source in reviewer packets. `git diff` alone will miss new untracked tests.
- Payload no-aliasing has two levels: construction-time deep-copy prevents caller mutation after envelope creation, but read-side trace payload mutability may remain. If reviewers ask for full T2-style no-alias parity, deep-copy when building `PerspectiveTrace` or make payloads recursively immutable.
- Keep docs and enforcement aligned on whether trace admission accepts only `ReplayEvent` or duck-types any object with `.visibility`. Duck-typing fails closed and catches e.g. hidden `EvidenceRef`, but docs saying “ReplayEvent envelopes only” should either be softened or the code tightened.
- Drop counts/audit metadata can remain nonblocking for the pure boundary checkpoint, but should be added before wiring real replay classification so empty views and misclassification are debuggable.
- Under a Gemini/agy quota waiver, record explicitly that Gemini did not review the checkpoint. If Codex finds a security/privacy blocker, rerun closure after Claude fixes it and recommend a Gemini second pass when quota returns.
- If T5 is packaged while the T0–T4 PR is still open, create a separate branch stacked on `feat/di-t0-t4-scaffold` and open the T5 PR with base `feat/di-t0-t4-scaffold`, not `main`; otherwise the PR diff will show all T0–T4 files plus T5. Open as draft if it is dependency-gated on PR #4, then retarget to `main`/undraft after #4 lands.

## G4 AtomSpace lane re-anchor lessons

- When a session has drifted into PR lifecycle work, re-anchor read-only against the handoff, Magi Archive blueprint cards, `state.json`, `git status`, and live PR metadata before selecting code. Do not continue parked PR lifecycle tasks just because a PR is green.
- Keep blueprint task labels distinct from local checkpoint labels: the prior `T4 hardening` checkpoint is not blueprint `T4 schema pin`; the adapter visibility boundary is not full blueprint `T5 Elowyn adapter/id mapping`.
- If PR #5-style adapter work is parked, prefer a G4 AtomSpace skeleton from `origin/main` over schema/adapter work that touches `di/adapter/` and risks branch collision.
- Branch provenance is load-bearing for G4: cut from `origin/main`, then require `git diff --name-status origin/main...HEAD` to be disjoint from parked PR files before review.
- A safe G4 skeleton is stdlib-only, default-off, stub-backed, and not imported by DI core. Do not export it from `di/__init__.py` unless that is explicitly reviewed.
- Export facts through immutable/reference-free value objects (for example frozen `LaneFact(predicate, subject, args)`) and an allowlist of scalar/identifier fields. Do not serialize untyped `Any` payloads such as `ChangeEvent.patch`, `OutcomeSignal.match_end_result`, or `AttributionTrace.observation/intent/verifier/outcome`; use sentinel-secret tests to prove they cannot leak.
- Gemini/agy quota exhaustion with no `TRIAD_REVIEW` remains a no-verdict. For low-blast-radius default-off slices, present an explicit user gate to wait, waive for the specific slice, or substitute another reviewer; do not turn a waiver into standing policy for later schema/adapter/CAI slices.
- Checkpoint 023 G4 test-fidelity lessons: cold-import checks need a subprocess because collection-time imports make `sys.modules` delta tests vacuous; add an AST guard over `di/hyperon_lane.py` for Hyperon/MAGUS/HERMES imports at any scope. No-alias tests must mutate the actual source object after export. Include every untyped payload-ish field in sentinel coverage (`AttributionTrace.links` as well as observation/intent/verifier/outcome). Validate malformed `OutcomeSignal.resource_spend` keys/values before sorting so errors stay inside the lane taxonomy. Keep hidden-evidence visibility-tag enforcement as a required gate for the first future G4 consumer.

## G1 schema-pin / PR-collision lessons

- When G1/schema-pin work would touch `di/adapter/` while a parked adapter PR exists, resolve the PR lifecycle first if the user authorizes it. Undraft/merge only that PR, guard the merge with `--match-head-commit`, preserve unrelated local dirt, and verify the post-merge `main` SHA before cutting the G1 branch.
- Treat deployment-bearing merges as part of the checkpoint evidence. PR checks can have deploy jobs skipped while the `main` push run executes dev/prod deploy jobs; after merging, monitor the triggered run to terminal state and record each job conclusion without manual deploy/restart/SSH.
- For G1 schema-pin, distinguish **mechanism closure** from **strict evaluation readiness**. If current checked protos lack literal blueprint targets such as `MoveOption`, `GetAvailableMoves`, or complete heal enumeration, implement hash/descriptor/type-field verifier machinery but report strict readiness gaps instead of inventing placeholders or claiming full G1/G2/G3 readiness.
- Existing ai-server non-DI modules import top-level `*_pb2` files. A G1 import-boundary check should keep generated protobuf imports out of DI core and allow `di/adapter` as the protobuf boundary; do not broaden it repo-wide unless the existing app call sites are migrated or explicitly in scope.
- Put G1 schema-pin file coverage in the verifier/CLI, not just tests: root `*.proto`, root `*_pb2.py`, and `generated_files` ↔ `descriptor_modules` equality should fail the actual gate on unpinned/missing files.
- Model strict-readiness gaps as stale-gap probes in the verifier. Probe `GetAvailableMoves` across message names, service names, and service method names, and probe `Actions.heals` as a field, so future FRAG changes turn stale gap records red instead of leaving `evaluation_ready=false` evidence to rot.
- Report G1 closure precisely: coherent pin/mechanism closed can coexist with strict readiness open when `MoveOption`, `GetAvailableMoves`, or heal enumeration are absent. Do not let code or final reports imply engine-authoritative legality until FRAG exposes the oracle.
- Before pushing schema-pin branches, rerun the DI subset in a dependency-injected environment (`env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf ...`); reviewers may not be able to reproduce pytest if their sandbox lacks `websocket-client` or `uvx` network/cache access.

## Closure pattern

When reviewers return no blockers but nonblocking hardening items:

1. Send Claude a no-tools final closure packet with Hermes verification and clean review blocks.
2. Ask Claude to classify each note as resolved-by-design, deferred hardening, or next-checkpoint requirement.
3. Update `state.json` with:
   - `complete_reviewed_no_blockers`;
   - files created/modified;
   - exact test command and pass count;
   - reviewer verdicts;
   - next checkpoint opening tasks.
4. For the user-facing report, keep it concise: built files, tests, triad result, git status, next gate.
