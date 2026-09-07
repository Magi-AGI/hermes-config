# GAIA DI schema and harness reconciliation

Consolidated from the GAIA Differentiable Intelligence / Tencent Ignis / Elowyn checkpoints (spec
reconciliation through CP023/CP029/CP030). Use for protobuf/game-harness DI work: reconciling a
spec against live upstream schema, pinning a schema, wiring an engine oracle adapter, or building
an early AtomSpace/Hyperon-adjacent lane inside DI.

## Architecture-reconciliation pattern

1. Create a private checkpoint packet first; don't mutate canonical wiki/spec cards while evidence
   is still being reconciled.
2. Produce a structured `TRIAD_CHECKPOINT` with separate sections for verified repo findings, spec
   reconciliation, risks, implementation-plan adjustments, reviewer focus, and open user decisions.
3. Route the same checkpoint to both reviewers with an explicit adversarial schema; treat `block`/
   `changes_required` as controlling until revised.
4. Preserve every packet/review/revision under the workstream checkpoint directory so compaction
   doesn't erase the source chain.

## Durable schema/data pitfalls

- **Generated code can drift ahead of the bundled proto source.** Don't call a bundled proto set
  the "single schema source" if live repo evidence shows a later branch/ref's generated client/
  server code has fields missing from that set — state which branch/ref owns each schema addition
  and require regeneration/pinning before integration.
- **Similarly-named messages can carry different fields.** `PlayerStateInGame` and `PlayerState`
  overlapped but differed enough to cause a blocking reviewer issue when conflated — distinguish
  live-observation messages from replay/bootstrap messages by field set, not by name resemblance.
- **Replay/history logs are not automatically safe training data.** Raw logs may contain owner-only
  or hidden-hand payloads; treat them as privileged audit streams until recipient metadata or
  perspective filtering proves they are safe per-agent observations. Distinguish MDP vs POMDP
  explicitly: server-omniscient replays support full-state deterministic replay/training,
  client-perspective logs are partial-observability traces — spec language must name which one is
  being used. A `source_class` enum alone is a weak boundary; add real gate functions such as
  `require_server_omniscient(ctx)` for full-state reconstruction and `to_perspective_trace(ctx,
  actor_id)` for POMDP observations, and test that raw privileged replay cannot directly build
  per-agent training traces. To classify a `GetReplay`/history response, inspect both the protobuf
  response shape and the local/server history-construction path — fields like both players' decks
  plus a repeated base64 `ServerMessage` stream suggest privileged replay; history appended before
  recipient filtering indicates hidden-info risk. If the remote endpoint wasn't actually exercised,
  write "target `server_omniscient_audit` when available; production endpoint visibility remains
  unverified until a real response is decoded and classified," not "verified omniscient."
- **Seed alone doesn't prove determinism.** For Unity/game replays, require explicit draw/RNG
  results or an equivalent committed event stream in addition to seed/deck/schema hashes if
  deterministic AtomSpace replay is claimed.
- **A legal-move oracle is authoritative only for the action classes it actually populates.** If a
  list/model exists but collection is disabled for a class (e.g. heals), gate the V1 action space or
  add an explicit risk rather than assuming the class is covered. If the user says an incomplete
  action lane should be a *prerequisite*, revise gates so non-population is a blocking
  evaluation-readiness item, not a silently-accepted V1 exclusion.
- **Maturity labels need runtime evidence.** Source-level bridge code plus stub-backed tests
  justify "prototype bridge," not "working production integration," unless a live run was actually
  exercised.
- **Ownership/IP framing must stay precise for external components** — e.g. "AIRIS remains
  [external author]-origin work; FRAG owns Elowyn harness primitives; Magi integrates them." Avoid
  phrasing implying Magi/FRAG owns an external cognitive component.
- **Reference-repo freshness changes maturity nuance without necessarily changing architecture.**
  When asked for the latest upstream/external state, pull the explicit reference repos and compare
  the integrated copy to upstream, distinguishing (a) upstream improvements possibly already
  adapted in the app repo from (b) upstream commit messages that still limit maturity (e.g. "tasks
  non-functional"). Feed this nuance into the reconciliation note; if new reference commits arrive
  after a revised checkpoint, route a concise pull-note plus the revised checkpoint through closure
  review again before advancing from "accepted" to public patching — don't reopen already-accepted
  schema/replay conclusions unnecessarily.
- **"Latest negotiated schema" is a reference target, not a branch collage.** When told to use "the
  latest X/Y-negotiated schema," inspect the newest coherent branch/ref carrying the needed
  contract families, but gate implementation on pinning **one** coherent proto/generated set — don't
  silently combine fields from `dev`, feature branches, and generated snapshots as if they were one
  schema. Phrase draft specs as contract families and schema gates when the source schema is
  expected to keep changing.
- **An early Hyperon/AtomSpace lane can exist without being load-bearing.** Split the gate: an
  architecture/proposal acceptance gate for a thin access lane, and separate Arena-smoke/evaluation
  gates that run with Hyperon disabled/stubbed. Require a kill switch defaulting OFF when the
  Hyperon/MAGUS/HERMES stack is absent.

## Implementation blueprint after spec/card reconciliation

The durable layering for this workstream: `Elowyn proto/generated schema → thin schema adapter →
GAIA internal contracts → RuntimeStateStore + CAI + Verifiers + AttributionTrace → optional/
stubbed Hyperon lane`. Force these details before a writer packet:

- **Adapter boundary:** protobuf/FRAG field names stay inside `di/adapter`; DI core uses internal
  command/value objects (e.g. `ProposalPayload`/`EngineCommand`) and internal symbols; add an
  ID-map layer for internal symbol ↔ engine `TargetId`/`SlotId`/uid translation.
- **Schema-pin mechanism:** not just "field exists" — pin one source ref/commit, record input
  proto/generated hashes, generated descriptor hash, and regenerated binding hashes; CI rejects
  mixed refs/branch collages.
- **Predictive sim scope:** for a first vertical slice, don't reimplement game card effects
  locally — use a shallow expected-diff dry-run over the RuntimeStateStore plus engine
  legal-affordance membership; full effect simulation is post-V1 unless the engine exposes it.
- **Replay hard boundary:** enforce via real gate functions (see above), tested against a raw
  privileged replay input.
- **Hidden-info evidence tracking:** make evidence dependencies explicit — `RecallResult`/
  `AttributionTrace` carry visibility tags/frontiers, and `ActionIntent` references evidence so the
  verifier can fail intents based on opponent-hidden or owner-only data.
- **Scope control:** keep the first vertical-slice acceptance to one legal turn plus recovery paths;
  move full-match smoke to a follow-on milestone.
- **Test discovery:** inspect the repo's pytest config first; put executable tests in already-
  discovered paths or explicitly add discovery support — don't hedge on where tests live.
- **Strict xfail gates:** if an upstream action lane (e.g. heals) is absent but expected later, use
  strict xfail for CI-green smoke while keeping a separate readiness gate that blocks evaluation
  claims until the lane is truly green.

## Schema-repin workflow after upstream advances

If `origin/main` advances after a schema-pin checkpoint, preflight current trunk before implementing
the next slice — even if the previous PR merged cleanly, a later upstream commit can make main red
by making the pin stale:

```bash
git fetch origin main --prune
git switch -c <next-branch> origin/main  # or fast-forward existing branch
env PYTHONPATH=. python -m di.adapter.schema_pin
gh run list --branch main --limit 5 --json databaseId,event,headSha,status,conclusion,displayTitle,workflowName,url,createdAt,updatedAt
```

When upstream adds a new authoritative surface (CP029 pattern: `models.MoveOption(sourceUid,
sourceCardId, requiresTarget, targetUids)`, `client_messages.GetAvailableMoves` as
`ClientMessage.get_moves`, `server_messages.GetAvailableMovesResponse(playerId, plays, attacks,
heals)` as `ServerMessage.get_available_moves_response`) — the correct repair is to re-pin hashes/
descriptor, move the new symbols into required-symbol coverage, clear `strict_blueprint_gaps`, and
keep `evaluation_ready=false` for the *runtime* blockers that remain (adapter doesn't issue/ingest
the new call yet; replay capture/classification isn't live; heals are schema-satisfiable but not
yet consumed/executed through CAI/verifiers). When a lane moves location in the schema (e.g. heals
moving from `AI_data.Actions` to `GetAvailableMovesResponse.heals`), test the exact new location —
don't leave stale gap prose implying no surface exists at all.

Verification bundle:

```bash
env PYTHONPATH=. python -m di.adapter.schema_pin
env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest chat/tests/test_di_schema_pin.py -p no:cacheprovider -q
env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest chat/tests/test_di_import_smoke.py chat/tests/test_di_contracts.py chat/tests/test_di_runtime_state_store.py chat/tests/test_di_context_cache.py chat/tests/test_di_adapter_visibility.py chat/tests/test_di_schema_pin.py -p no:cacheprovider -q
env PYTHONPATH=. python3 -m compileall -q di chat/tests/test_di_schema_pin.py
git diff --check origin/main...HEAD
git status --short --branch
```

Plain local `pytest` may fail from missing app deps — use the established `uvx --with ...` form
before concluding tests are broken.

## Engine move-oracle adapter (CP030 mapping pattern)

Build a `ClientMessage` request with `type = ClientMessageType.GET_AVAILABLE_MOVES` and a present
empty `get_moves` payload (`SetInParent()`), rather than reconstructing actions in Python; map
`GetAvailableMovesResponse.plays/.attacks/.heals` into `LegalAffordances(source_oracle=ENGINE)`;
convert every protobuf `MoveOption` into an immutable DI-native value (`source_uid`,
`source_card_id`, `requires_target`, `target_uids`, lane/kind) so generated `*_pb2` objects never
cross into DI core. Treat malformed envelopes fail-closed: wrong `ServerMessage.type`, missing
`get_available_moves_response`, a foreign object, or a bad `frame_id` should raise rather than
become an authoritative empty move set — but distinguish that from a genuine all-empty
`GetAvailableMovesResponse()`, which is a valid engine-authoritative empty affordance set deserving
its own direct regression test.

Readiness wording: rename runtime blockers rather than deleting them once the mapping exists — e.g.
`T5_adapter_unwired` became `T5_oracle_transport_unwired` because the mapping was done but no live
WebSocket/battle-session transport or DI decision-cycle consumer existed yet; `evaluation_ready`
stayed `false` with the remaining runtime blockers named explicitly.

Carry-forward checks for the transport slice: preserve and validate
`GetAvailableMovesResponse.playerId` (the mapper only accepts `frame_id`; live transport must also
confirm the response belongs to the acting player before trusting affordances); keep the new adapter
type adapter-local until a concrete consumer needs to name it in shared contracts; validate
actionable IDs before command emission — the mapping layer may trust the engine oracle enough to
copy strings, but the command-emission slice must refuse to issue moves with blank/non-actionable
IDs.

Minimum gate set before commit:

```bash
env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest chat/tests/test_di_engine_move_oracle_adapter.py -p no:cacheprovider -q
env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest chat/tests/test_di_import_smoke.py chat/tests/test_di_contracts.py chat/tests/test_di_runtime_state_store.py chat/tests/test_di_context_cache.py chat/tests/test_di_adapter_visibility.py chat/tests/test_di_schema_pin.py chat/tests/test_di_engine_move_oracle_adapter.py -p no:cacheprovider -q
env PYTHONPATH=. python -m di.adapter.schema_pin
env PYTHONPATH=. python3 -m compileall -q di chat/tests/test_di_engine_move_oracle_adapter.py
git diff --check -- . ':(exclude).claude/settings.local.json'
git status --short --branch
```

Stage exactly the slice's modified tracked files plus load-bearing new files; keep unrelated
`.claude/settings.local.json` dirt unstaged.

## Re-anchoring after PR-lifecycle drift, and G1/G4 acceptance shapes

When a session has drifted into PR lifecycle work, parked PRs, or unrelated notifications and needs
to re-anchor on the blueprint before more code: start read-only (handoff, `state.json`, live repo
status, PR metadata, canonical spec cards); reconcile task labels precisely (a local checkpoint
label like "T4 hardening" is not the same as blueprint "T4 schema pin"; adapter visibility boundary
work is not full blueprint "T5 adapter/id mapping"); park PR lifecycle work when instructed (don't
undraft/merge/retarget/rebase/comment on a PR that's explicitly parked while choosing the next
slice); preserve known local dirt (e.g. `.claude/settings.local.json`) unstaged; if a stored session
can't resume, run a fresh self-contained packet and record the continuity loss rather than claiming
persistence; treat reviewer quota exhaustion as no verdict and present an explicit wait/waive/
substitute/pause gate before starting code.

If the next slice would collide with a parked PR's files (e.g. schema-pin/adapter work touching
`di/adapter/`), don't start on stale assumptions — recheck live PR metadata/mergeability/checks; if
the user explicitly authorizes PR lifecycle work, route only that PR through ready/merge using
`--match-head-commit`, preserve audit branches unless deletion is requested, and verify the
resulting `origin/main` plus post-merge workflow run before opening a new checkpoint. Split
"workflow green" from "deployment actually ran": a workflow can report prod-job `success` while
intentionally skipping AWS/SSM deploy steps when an instance-ID variable is unset — that's a
successful *workflow* and a successful *dev* deploy, not a prod deploy. Capture job steps/
annotations, not just top-level conclusions, and don't delete a merged feature branch without
authorization.

Slice-selection lesson: prefer a **G4 AtomSpace lane skeleton** (cut cleanly from `origin/main`,
touches no adapter files) over CAI/verifier work when adapter PRs are parked and touching
`di/adapter/` is risky — CAI/verifier without a schema pin and full adapter/id mapping risks
becoming another stub layer.

**G1 schema-pin acceptance:** require the verifier/CLI itself (not only pytest helpers) to enforce
the file-set and readiness assertions — it should fail if any root `*.proto`/`*_pb2.py` is on disk
but unpinned, or pinned but missing on disk; tie generated files to descriptor modules in both
directions; treat current-schema-vs-blueprint gaps as machine-checkable stale-gap probes that fail
loudly when a named symbol (`MoveOption`, `GetAvailableMoves`, `Actions.heals`) appears; scan
message names, service names, *and* service method names for an oracle gap, not just message types.
On Windows/Git Bash with `core.autocrlf=true`, do **not** pin raw checkout bytes for text schema
files — hash `.proto`/generated `_pb2.py` over line-ending-canonical bytes (CRLF/lone CR → LF),
re-pin against git-blob/LF content, and add CRLF/LF-parity tests while real edits (field-number
changes, new messages, trailing whitespace) still change the hash; otherwise a green local Windows
gate can fail Linux CI even when descriptor hashes pass.

**G4 AtomSpace skeleton acceptance:** branch from `origin/main`, not a parked PR branch; add a
stdlib-only lane module; keep it default-OFF and import no Hyperon/MAGUS/HERMES stack at module
import; don't export it from the package `__init__` or import it at module scope from DI core;
export only inert, read-only, allowlisted scalar/identifier fields plus evidence `(ref_id,
visibility)` pairs — payload-bearing `Any` fields on domain events can carry hidden information and
must never be serialized; include a typed loud-failure path for callers that explicitly require the
lane while it's disabled/unavailable. Blocking verifications: branch provenance and no-PR-overlap
(`git diff --name-status origin/main...HEAD` disjoint from parked-PR files); import isolation
(importing the package with the flag off loads no forbidden modules) via a **true cold import** —
e.g. a subprocess with `PYTHONPATH` pointed at the repo, since a test module that imports the lane
at collection time makes later `sys.modules`-delta assertions vacuous; a static AST guard over the
lane file itself rejecting forbidden imports at any scope including deferred function imports;
disabled-lane no-op and required-lane loud-failure behavior; authority/privacy boundary (only named
input types accepted, secret sentinels in untyped fields never appear in exported facts, outputs
cannot influence proposals/legality/goals/store state); determinism/no-aliasing verified by actually
mutating the *source* object after export (not a copied container) and asserting exported facts
stayed unchanged; the full existing DI suite plus new tests green with the lane disabled. Normalize/
validate malformed field components (e.g. resource-spend dict keys/values) into a lane-owned
rejection error before sorting/iterating, rather than letting a raw Python error escape.

## Reviewer transport pitfalls specific to this workstream

If a reviewer must read Hermes checkpoint artifacts outside the repo, grant that directory with
`--add-dir <checkpoint-dir>` in addition to the repo — a repo-only grant produces stale/irrelevant
reviews. If a reviewer returns a stale review for a different checkpoint, rerun in the same
conversation with an explicit invalidation sentence and the correct artifact directory readable;
don't count the stale review. Direct `agy --print-timeout 10m ...` can be misparsed by some
wrappers/session states — `--print-timeout=10m` is the safer form. `codex login status` can report
logged in while `codex exec resume` still fails with refresh-token/401 errors — treat that as no
verdict and require re-auth or an explicit user waiver, never approval.
