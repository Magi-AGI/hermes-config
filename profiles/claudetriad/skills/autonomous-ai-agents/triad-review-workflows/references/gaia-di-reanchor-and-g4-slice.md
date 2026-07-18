# GAIA DI re-anchor and G4 AtomSpace slice lessons

Use this when a GAIA Differentiable Intelligence / Tencent Ignis implementation session has drifted into PR lifecycle work, parked PRs, or unrelated workstream notifications and needs to re-anchor on the Magi Archive blueprint before code.

## Re-anchor pattern

1. Start read-only. Read the handoff, current triad `state.json`, live repo status, PR metadata, and canonical Magi Archive cards before recommending code.
2. Reconcile task labels explicitly. In the ai-server DI workstream, prior local checkpoints may use labels like `T4 hardening`; do **not** conflate that with blueprint `T4 schema pin`. Similarly, adapter visibility boundary work is not full blueprint `T5 Elowyn adapter/id mapping`.
3. Park PR lifecycle work when instructed. If PR #5 or another follow-on PR is open/draft/green but explicitly parked, do not undraft, merge, retarget, rebase, comment, or otherwise mutate it while choosing the next implementation slice.
4. Preserve known local settings dirt such as `.claude/settings.local.json`; it is not part of the implementation slice and should not be staged/committed.
5. If a stored Claude session cannot resume (`No conversation found`), run a fresh **self-contained** Claude packet, record continuity loss in state, and continue the triad transparently. Do not silently claim persistent-session continuity.
6. Treat Gemini/agy quota exhaustion with no `TRIAD_REVIEW` as **no verdict**, not approval. Present a plain-text decision gate before starting code: wait for quota reset, waive for this specific low-risk slice, or substitute another reviewer lane.

## PR lifecycle before colliding adapter/schema work

If the selected next slice is G1/schema-pin or adapter work and a parked PR already owns `di/adapter/` files, do not start the colliding implementation branch on top of stale assumptions. Re-check live PR metadata, mergeability, checks, and workflow triggers; if the user explicitly authorizes the PR lifecycle work, route only that PR through ready/merge, use `--match-head-commit`, preserve audit branches unless deletion is requested, and verify the resulting `origin/main` plus post-merge workflow run before opening the new checkpoint. Record Gemini/agy quota waivers as no-verdict user waivers, not reviewer concurrence.

## Next-slice selection lesson

When choosing between G4 AtomSpace lane, G1 schema-pin, and CAI/verifier after T0-T4 scaffolding:

- Prefer **G4 AtomSpace lane skeleton** when PR #5 adapter work is parked and schema/adapter files are risky to touch. G4 can be cut from `origin/main`, add a new module, and avoid all PR #5 files.
- CAI/verifier can be tempting because it is the first obvious Ignis-style cognitive-loop wiring, but without G1 schema pin and full adapter/id mapping it risks becoming another stub layer. Treat it as a later slice unless the user explicitly prioritizes it.
- Schema pin / adapter work touches `di/adapter/`, so it can collide with parked adapter PRs. Do not begin it until the parked branch is resolved or a clean conflict plan is approved.

## G1 schema-pin acceptance lessons

For GAIA DI G1 schema-pin checkpoints, require the verifier/CLI itself — not only pytest helpers — to enforce the schema file-set and readiness assertions:

- `verify_pin`/CLI should fail if any root `*.proto` or root `*_pb2.py` is on disk but not pinned, or pinned but missing on disk. This closes the branch-collage gap in the actual gate future CI will run.
- Tie generated files to descriptor modules in both directions; a `*_pb2.py` with no descriptor module can be file-hash checked while silently skipping the descriptor/mixed-ref guard.
- Treat current-schema-vs-blueprint gaps as machine-checkable stale-gap probes. If `MoveOption`, `GetAvailableMoves`, or `Actions.heals` later appears, the verifier should fail and force the gap/readiness record to be updated.
- For oracle gaps like `GetAvailableMoves`, scan message names, service names, and service method names; do not assume the oracle will land only as a message type.
- Keep the honesty split explicit: G1 mechanism can be closed with coherent hashes/descriptors/symbols while strict evaluation readiness remains false because FRAG lacks the literal oracle/move/heal surface.
- Document CLI dependency assumptions (`protobuf` must be installed in the interpreter running `python -m di.adapter.schema_pin`) and use dependency-injected pytest commands for the broader DI subset.

## G4 AtomSpace skeleton acceptance shape

A safe first G4 code checkpoint should be narrow:

- Branch from `origin/main`, not from a parked PR branch.
- Add a stdlib-only `di/hyperon_lane.py` or equivalent.
- Keep `HYPERON_LANE_ENABLED` default OFF and import no Hyperon/MAGUS/HERMES stack at module import.
- Do not export the lane from `di/__init__.py`; DI core modules should not import it at module scope.
- Provide inert, read-only exports only. No action authority, legality authority, goal-control authority, persistence, or production AtomSpace integration.
- Use an immutable/reference-free fact shape, e.g. frozen `LaneFact(predicate: str, subject: str, args: tuple[str, ...])`.
- Use an allowlist, not a denylist, for exported data. Payload-bearing `Any` fields on `ChangeEvent`, `OutcomeSignal`, and `AttributionTrace` can contain hidden information; do not serialize them. Export only safe scalar/identifier fields and evidence `(ref_id, visibility)` pairs.
- Include a typed loud failure path when callers explicitly require the lane while disabled/unavailable.

## Blocking verifications for G4

- Branch provenance: prove branch is cut from `origin/main` and not parked PR branch.
- No PR-overlap: `git diff --name-status origin/main...HEAD` must be disjoint from parked PR files.
- Import isolation: importing `di` and `di.hyperon_lane` with flag off loads no `hyperon`, `magus`, or `hermes` modules.
- Static import graph: no DI core module imports `di.hyperon_lane` at module scope; `di/__init__.py` stays non-reexporting unless explicitly reviewed.
- Disabled-lane no-op: default-off calls return inert results without side effects.
- Required-lane loud failure: explicit require path raises one typed actionable exception.
- Authority/privacy boundary: accepted inputs limited to `ChangeEvent`, `AttributionTrace`, `OutcomeSignal`; unsupported objects reject; secret sentinels in untyped payload fields never appear in exported facts; lane outputs cannot influence proposals, legality, goals, or store state.
- Determinism/no aliasing: identical inputs produce identical immutable fact tuples; mutating source contracts after export cannot alter prior exports.
- Full existing DI suite plus new G4 tests passes with lane disabled.

## Checkpoint 023 closure lessons

When reviewing a G4 AtomSpace lane skeleton, test fidelity matters as much as implementation shape:

- Import-isolation tests must include a true cold-import path (for example a subprocess with `PYTHONPATH` pointed at the repo) because a test module that imports `di.hyperon_lane` at collection time makes later `sys.modules` delta assertions vacuous. Add an AST guard over `di/hyperon_lane.py` itself that rejects `hyperon`/`magus`/`hermes` imports at any scope, including deferred function imports.
- No-alias tests must mutate the actual source object after export, not a copied container. Bind mutable lists/dicts by name and assert the source really changed before asserting exported `LaneFact` tuples stayed unchanged.
- Treat every untyped payload-ish field as non-exported unless explicitly allowlisted. For `AttributionTrace`, include `links` alongside `observation`/`intent`/`verifier`/`outcome` in sentinel-secret coverage and documentation.
- Normalize and validate malformed field components before sorting or iteration that can raise raw Python errors. For `OutcomeSignal.resource_spend`, validate keys/values into lane-owned `LaneExportRejectedError` before sorting normalized pairs.
- Carry forward consumer discipline: exporting hidden evidence refs with visibility tags intact is acceptable for a non-authoritative practice lane, but the first consumer must prove it preserves/enforces those tags and does not use facts as action/legal/verifier/goal/store authority.
