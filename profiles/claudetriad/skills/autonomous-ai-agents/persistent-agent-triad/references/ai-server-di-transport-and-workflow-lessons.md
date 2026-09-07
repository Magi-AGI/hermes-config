# ai-server DI, Transport, and Workflow Lessons

Scope: consolidated, detail-preserving lessons from the `ai-server` project's DI-core/transport engineering (oracle transport, WebSocket transport, gate/verifier design, command emission, shadow-bridge integration) and its packaging/review/PR-CI/rollback workflow, drawn from 13 checkpoint and process reference files.

---

## Ownership Boundaries & Bridge-Runtime Workflow Gates

**Separate the surfaces before framing any "next gate."**
- Magi/EARTHwise controls the AI Alignment Arena / `ai-server` side: local dev worktree, Magi dev `ai-server`, Arena web UI/Benchmark/Sims surface, service config, bridge scripts, evidence capture.
- Frag controls the Elowyn game server API/game logic: protobuf behavior, battle/matchmaking internals, move-legality oracle behavior, game-state mutation semantics.
- A bridge smoke test exercises *our* owned integration surface against Frag as an external dependency — it does not authorize Frag server changes and does not require "owning" that server. Do not block a gate on "we don't control Frag server code" when the actual thing under test is the bridge integration we do own.
- Never collapse "Magi dev", "EARTHwise Arena prod", and "the Frag endpoint" into one environment — label each separately in reports.

**Source-discovery pattern before any live smoke** (identify the integration contract without dialing the endpoint):
1. Legacy/Berick-era bridge files (`ai_bridge.py`, `clientai_pooled.py`, `airis.py`) for historical handshake/endpoint candidates.
2. Current bridge runtime files (`chat/simulations/elowyn_bridge2.py`, `chat/simulations/session_manager.py`, `di/adapter/engine_transport.py`, `di/adapter/engine_moves.py`) for the active runtime path.
3. Protobuf definitions (`client_messages.proto`, `server_messages.proto`) for numeric message IDs/payload fields.
4. Internal wiki/admin docs for topology and ownership boundaries — read via outlines/targeted sections first, since sibling cards may hold credentials; never reproduce secret values in checkpoint files or chat.
- Treat any hardcoded endpoint found in a repo as **protocol archaeology**, not proof it's currently safe/static/non-prod.

**Correct next-gate shape once ownership is clarified** (generalizes to "we found an external dependency, what do we actually gate on"):
1. Read-only owned-side inventory gate (with explicit approval if SSH/SSM is needed) — host, repo branch/HEAD/status, service state, bridge-URL config posture, relevant env-var presence, sanitized logs. Do not dial the external endpoint yet.
2. Revised no-execution plan/packet scoped to the owned side, treating the external system as a dependency.
3. Reviewer closure over the exact revised packet and safety envelope.
4. Separate, explicit approval for the actual live-dial smoke — narrow scope, no deploy/restart/git-mutation/PR action/readiness-flag flip, no gameplay-command emission unless separately approved.

**Bridge/runtime slice workflow rules:**
- CI is not sufficient evidence for bridge/runtime changes. If a slice touches simulation code, UI/log format, bridge protocol, live command transport, or a path that must run inside the harness, require a local functional smoke (e.g., an "Eval → Sims" run) before merge/deploy, unless explicitly waived by the domain owner. Report CI as code-level evidence only, separate from the functional smoke.
- Keep slices narrow: don't bundle RAG work, UI/log formatting, bridge protocol changes, deployment changes, and adapter work into one PR. If a valuable core change ships bundled with a live regression, salvage the narrow change in a follow-up commit and revert the regressed surfaces to the base branch.
- Verify GitHub branch state (`origin/main`, PR head) and *deployed service state* (live host HEAD, service status) **independently** — never assume one implies the other.
- After narrowing a PR, update its title/body/test plan so reviewers don't rely on stale claims about removed work.
- Use the domain owner's actual manual validation path by name, not a vague guess — get the exact path/label from the owner before writing hand-off instructions.

**Result/log misclassification debugging heuristic:** when a result looks "misclassified" (e.g., unit/objective survived but match result reads as a loss), inspect engine terminal facts first — timer/clock condition, the engine's own result enum, winner/team ids, and final health/clock state — before assuming the classifier itself is wrong. The likely defect class is usually a missing/ambiguous terminal-condition *presentation*, not a bad classifier. Prefer adding a backward-compatible terminal-outcome summary (e.g., "clock/time loss, not object-death loss") rather than reshaping an existing log/UI row contract unless its owner asked for that migration.

**DI/GAIA-specific frontier-gate rule:** package local/fake-backed adapter work separately from live-bridge work; keep a readiness flag `evaluation_ready=false` until a real live smoke, replay-capture/source-class verification, and the next execution-lane (e.g. heal path) through the full command pipeline are all closed. The next live-bridge slice must source correlation ids (turn id, actor/player id) from actual battle-state context, and should emit at most one command under a local/gated smoke before merge. If a live bridge error surfaces while unrelated regressions are active elsewhere, treat it as "needs exact local log/error evidence" rather than attributing it to the DI slice by association.

---

## Transport & DI Engineering Patterns

### Transport-Seam Design Pattern (byte-oriented, fail-closed)

The recurring shape across the oracle-transport (CP031), websocket-transport (CP032), and shadow-bridge (T8a) checkpoints:

1. **Keep the transport seam byte-oriented and injected:** `Transport.exchange(payload: bytes) -> bytes` (or a one-shot variant for command sends). This matches the real engine's binary protobuf framing (`SerializeToString()`/`ParseFromString`) without opening a live socket in tests, and lets fakes/fixtures/future real transports share one interface.
2. **Put the live protobuf parse/send boundary under one adapter layer** (e.g. `di/adapter`) and expose a DI-facing surface that is **protobuf-free** (typed value objects in/out, e.g. `ObservationFrame`/`LegalAffordances`/`ProposalPayload`). Keep DI core (`di/action`, `di/contracts`) importing no `*_pb2` modules at all — verify with an AST import-boundary guard and/or a runtime probe:
   ```bash
   py -3.12 -c "import sys, di.adapter; leaked=sorted(m for m in sys.modules if m.endswith('_pb2')); print('LEAKED:' + ','.join(leaked)); raise SystemExit(1 if leaked else 0)"
   ```
3. **Make correlation mandatory, not best-effort, on the decision path.** A missing, blank, or mismatched actor/player id must **raise**, never silently degrade into an empty/default result (e.g. an empty legal-move set). "Fail closed on uncertain identity" beats "fail safe with a plausible-looking empty answer."
4. **Validate all locally-known identifiers before the first exchange.** If an id (frame id, actor/player id, source id) is invalid, prove no request was sent at all — assert the fake transport's "sent" list stays empty. Treat whitespace-only identifiers as blank for validation purposes, but never silently trim/normalize an id that has real content plus incidental whitespace — preserve engine ids verbatim.
5. **Preserve the engine's actual answer even when it's inconvenient.** E.g., keep `requires_target=True` with an empty `target_uids` list faithfully surfaced at the adapter layer (don't invent/hide it) — carry an explicit next-slice gate requiring downstream code to filter/reject it rather than papering over it early.
6. **Keep "implementation exists" and "runtime is proven" as separate claims.** Distinguish three states clearly: (a) a real transport implementation exists, (b) a gated smoke harness exists and can classify endpoints, (c) a real engine endpoint has actually answered and the code accepted it. Only (c) closes a live-runtime/readiness blocker. Never leave stale "not implemented" wording once (a) ships, and never claim readiness before (c) is observed. A project-wide readiness flag (e.g. `evaluation_ready`) should stay `false` until live battle smoke, replay-capture/source-class verification, and the terminal execution lane (e.g. heal path) are all closed by evidence — not by code availability.

Two additional details specific to the CP031 oracle-transport-closure checkpoint, not restated elsewhere:
- The shape of a "final verification bundle" for a transport-closure checkpoint should combine: the import-boundary probe result, the fail-closed correlation tests, the "no request sent on invalid id" assertions, and an explicit statement of which of the three implementation/harness/live-proof states above has actually been reached.
- (See also the reviewer-transport quirks noted under Reviewer-Lane Discipline below, which were first observed during CP031 closure review.)

### WebSocket Transport Specifics

- **Fail-closed, noise-tolerant receive loop:** send binary protobuf frames using the real WebSocket ABNF binary opcode; skip unrelated pushes/text frames/empty frames while waiting for the real response; but **raise** (never silently continue/degrade) on: timeout, connection close, `recv()` returning `None`, unparseable binary, send failure, or frame-budget exhaustion. Never let a failed exchange degrade into an empty/default result.
- **Correlation-id honesty:**
  - Request-id matching is only safe when *both* the outbound request and the response actually carry ids — a mismatched echoed id should be skipped as "somebody else's answer," not treated as this exchange's response.
  - If the wire schema has no response-side echo field at all, don't invent correlation for it — document that correlation is outbound-only there, and keep the higher-level (e.g. player) correlation load-bearing instead.
- **Testing the lazy-import/optional-dependency branch correctly:** if a dependency (e.g. `websocket-client`) is imported lazily, a "missing dependency" test that runs while the package is actually installed can accidentally exercise the connect/timeout code path instead of the `ImportError` branch it's meant to test. Force the real branch with a monkeypatch:
  ```python
  sys.modules['websocket'] = None
  ```
  then assert on an error string unique to the lazy-import guard (e.g. the literal dependency name `websocket-client`). Add a companion test proving an *injected* module bypasses the import entirely, to prove both branches are real.
- **Test the URL-based connection path separately from the injected-socket path.** Use a fake websocket module carrying the real ABNF constant/exception classes and recording `create_connection(url, timeout=..., header=...)` calls, so tests can prove lazy connection, header/timeout propagation, and connect-failure fail-closed behavior without touching the network.
- **Socket-ownership contract for `close()`:** for a shared live socket passed in externally (`ws=`), `close()` must not sever a connection the transport doesn't own. Safe contract: always mark the transport itself closed (so later `exchange()` calls fail closed), but only close the underlying socket if the transport opened it itself (`url=` path). Test both the injected-socket and owned-socket paths explicitly.
- **Smoke-harness guardrails (generalizes to any live-endpoint smoke script):**
  - require an explicit `--url` or environment variable — never default to a real host;
  - send only setup/handshake/oracle-style frames, never gameplay/mutating actions;
  - exit nonzero when the endpoint accepts a handshake but doesn't actually speak the expected protocol;
  - use stable, machine-readable JSON status strings for each outcome class, e.g. `no_url`, `connect_failed`, `no_start_battle_response`, `not_a_game_endpoint`, `oracle_failed`, `oracle_ok` — this lets a smoke run be graded programmatically instead of by eyeballing logs.

### Two-Layer Gate Agreement Pattern (optimization layer vs. guarantee layer)

- When a system has both an "optimization"/filter layer (e.g. a candidate-move chooser that refuses invalid choices) and a separate "guarantee"/verifier layer (e.g. a verifier that VETOes forged/bypassed proposals), **closure review must explicitly test that both layers agree on the same adversarial inputs** — not just confirm each layer independently handles its own happy path.
- Concrete bug shape this catches (CP033): a filter (`choose_target()`) rejected any target for a "no target required" move, but the verifier only VETOed a no-target move if the chosen target wasn't in the legal target set — so a **forged** proposal that sets `requires_target=False` but still attaches a target symbol not otherwise excluded (e.g. `target_uids=("t-1",)`, `payload.target_symbol="t-1"`) could **pass the verifier** even though the filter layer would have refused to construct it. Fix: define the semantics precisely ("no-target move must carry no chosen target at all") and make the verifier VETO *any* nonblank target for a no-target move, regardless of target-set membership — then add a regression proving both: the verifier VETOes the forged case, and the filter/`choose_target()` independently raises for the same input.
- **Keep upstream authoritative answers unchanged when adding a downstream gate.** If the requirement is "preserve the engine's answer," add new downstream readers/gates rather than editing the upstream authoritative object (e.g. don't mutate `LegalAffordances` to add gating — gate after it).
- **Reusable closure-review question set for any filter+verifier pair:**
  1. Does every filter refusal have an equivalent verifier VETO if proposal construction is bypassed entirely?
  2. Are legal "no-op" actions still allowed (empty targets, no selection, sourceless actions like an end-turn with `move=None`)?
  3. Are legal targeted actions still allowed only when a selected target is present *and legal*?
  4. Does the gate compare identifiers in one documented, consistent id-space, and is any id-format translation (e.g. uid↔symbol) explicitly implemented rather than silently assumed solved?
  5. Did the slice avoid touching oracle/transport/mapping files when the actual goal was adding a downstream gate?

### Command-Envelope Construction / UID-Reversal Pattern

- Once engine UIDs have been normalized to reversible internal symbols at the adapter boundary, the safe next step is **envelope construction only** — building the outgoing command object — without live send/correlation and without flipping any "ready for evaluation" flag.
- Serialize only the command families that are actually grounded/tested; don't half-implement families "for completeness."
- **Reverse normalized symbols back to raw ids explicitly** via a dedicated reversal function; never pass a symbol through as if it were already reversed.
- Keep this code in the adapter layer (protobuf/raw-engine-identifier concerns belong at the boundary), while DI core stays protobuf-free — `import di.adapter` itself should stay lightweight even though specific adapter submodules legitimately import generated `*_pb2` bindings.
- **Behavioral edge cases that mattered and generalize:**
  - Raw/loosely-typed payload fields must fail closed at serialization time, because an upstream payload object can carry arbitrary strings even after passing a gate.
  - Malformed/non-canonical internal symbols must fail closed for every id field (source, target, slot), not just one.
  - Different command families have different required-field shapes — some require a target, some may omit target/slot and leave the wire-format default rather than inventing a placeholder id.
  - A "target a top-level entity" command family should map its reversed target to the *entity-specific* field (e.g. `hero_player_id`), not reuse the generic `target_id` field.
  - A cross-cutting correlation id (e.g. `turn_id`) should be required-nonblank for every implemented command family.
  - Optional correlation fields (e.g. `request_id`/`exchange`) may remain omitted, but if a caller supplies a non-string value for them, the code should raise the same boundary-error type used elsewhere in the module rather than leaking a raw library `TypeError`.

### Command Transport / Response-Correlation Rules

- Split the command-send path into: `serialize_command(...)` (builds the wire envelope) → a one-shot `exchange(payload: bytes) -> bytes` seam (sends it) → a public helper that parses/correlates the response into a protobuf-free ack/value object.
- Test with a fake transport: decode the fake's captured outgoing bytes to prove the request shape, then feed a serialized response frame back through the seam to prove parsing/correlation. Don't claim live-battle coverage unless a real endpoint actually answered.
- **Response-correlation rules that generalize:**
  - Match the response type to the command family first (e.g., a PLAY command expects a PLAY-response type, an ATTACK command an ATTACK-response type, etc.) before trying to correlate ids.
  - Only enforce an echoed correlation id (e.g. `request_id`) when *both* the outgoing request and the response actually carry a nonblank value — a blank response echo can be normal for that message type and shouldn't be treated as a fabricated mismatch.
  - A "no fields echoed" command type (e.g. an end-turn message) can still carry an incidental correlating signal (e.g. an acting-player id on the response). If present and nonblank, it must match the actor who sent the command — a different value means "someone else's event" and must fail closed. If it's blank/omitted, explicitly document the weaker fallback (type/request-id only) rather than pretending full correlation exists.
  - Don't hard-compare a field across the request and response (e.g. `player_id`) until the live engine's exact semantics for that field are actually pinned by observation — use a different available echoed field (e.g. card/target/hero id) for correlation in the meantime.
- **Reviewer-loop lesson:** a "changes required" verdict on a *concrete correlation bypass* is blocking even if all local tests currently pass (the bypass just isn't tested yet) — require a regression test that exercises the bypass first, then fix, then re-verify, then request a fresh closure review. If the author's session hits a turn/step limit right after editing but before writing up the checkpoint, treat that as partial success: read the raw session output, inspect the actual diff, rerun verification yourself, and ask for a small bounded follow-up (write the checkpoint/doc) rather than rerunning the whole implementation task from scratch.
- Watch for **stale docstrings after a narrow fix** — a code fix can leave top-level module prose contradicting the new behavior; send a small cleanup pass before final closure review.
- Prefer returning correlated results as **immutable value objects** (e.g. a tuple of pairs) rather than mutable dicts from adapter/transport seams.
- **Why not just wire the transport straight into the live event loop first?** If the existing one-shot `exchange()` seam is synchronous but the actual bridge/runtime is event-driven (server responses arrive via an async message handler), forcing direct ownership of the live send before resolving that async/sync mismatch risks duplicate sends, deadlocks, or miscorrelated responses. Treat "own the live transport" as a later, deliberate step (choose a bounded response-queue shim vs. an async/callback refactor) rather than bolting the synchronous seam directly onto the event loop.

### Shadow-Bridge / First-Live-Turn Pattern (de-risking the first live integration)

Before granting a new subsystem (e.g. a DI decision pipeline) ownership of live command sending inside an existing legacy runtime, plan the **first** live-bridge slice as a feature-flagged, single-decision **shadow path**, not full ownership:

- Hook at the point in the legacy code right after it has already decided its own action but before/around the point it actually sends it.
- Build a full parallel decision record (observation → legal-options → proposed-action → verifier result → attribution/trace) using the new pipeline, purely for comparison — the legacy path still sends.
- Source correlation ids (turn id, actor/player id) from the existing legacy state; fail closed *before* building the new-pipeline command if either is blank.
- Prove **byte parity**: serialize what the new pipeline would have sent and diff it against the actual bytes the legacy path is about to send. This is the acceptance bar for the first slice — not "the new pipeline successfully sent something."
- Guard with a one-shot flag so at most one shadow decision happens per session/match; every other decision in that run stays fully on the legacy path.
- If the hook point sits outside all of the legacy code's explicit action branches, use an explicit `None` sentinel for "no request built yet," only populate it once a supported branch actually builds/sends its message, and make the hook skip anything that isn't the expected message type before consuming the one-shot flag. Test the unsupported/no-op action paths explicitly so a shadow hook can never turn a legacy no-op into a crash or prematurely consume the one-shot slot.
- Do not reshape any existing UI/log row contract to make room for the new trace data — additive rows are fine, breaking the existing timeline/health/result/log format is a regression.
- Local acceptance smoke for this class of slice: the new pipeline fires exactly once, logs its own full trace, the sent command is byte-identical to what legacy would have sent, and all pre-existing UI/log/session-persistence behavior is unchanged except for the additive trace rows.

### DI Core / Runtime Design Lessons (contracts, replay, state store, context/cache, visibility boundary, schema-pin)

**Checkpoint/process shape that worked:**
- Keep each implementation packet narrow and milestone-named. Treat earlier *untracked* checkpoint files as owned scaffold, not a committed baseline — reviewer packets must include full contents of new/untracked files since `git diff` only shows tracked dirt.
- Independently re-run verification (don't just trust the author's self-report) before dispatching to reviewers.
- On Windows Git Bash, prefer `env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest ...` — a bare `PYTHONPATH=. uvx ...` prefix can be misparsed by nested Windows/Git-Bash/agent command wrappers.

**Contracts layer:**
- Keep generated protobuf types out of DI core entirely — a proposal's payload should be a plain DI value type, never a raw `*_pb2` object. Maintain an AST import-boundary guard for this (a broad allowlist carve-out for anything ending `_pb2` can be smuggled around via re-export aliases like `from di.adapter import client_messages_pb2 as bar_pb2`; prefer an exact helper predicate, e.g. `module_looks_like_pb2`, plus both smuggling-vector tests and false-positive tests for comments/docstrings/legit helper imports).

**Replay / visibility gates:**
- Fail closed: a perspective/replay trace must not admit raw, server-omniscient replay streams until events have been explicitly filtered and visibility-validated.
- Useful split for validating incoming trace data: an **unverifiable/opaque** payload shape (raw dict/list/string/object with no visibility declaration) → hard validation error (reject as malformed); a **declared-but-illegal** visibility tag (e.g. owner-only data for a different actor, or explicitly opponent-hidden data) → a distinct "hidden information" error. Keep these two failure modes distinct so "unknown" and "known to be hidden" never blur together in tests or logs.
- Adapter-level filtering should *drop* expected omniscient secrets before trace construction, but trace construction from allegedly-already-filtered events should *raise* if it still sees a hidden-visibility tag — the drop-vs-raise asymmetry is intentional because "filtering" and "admission of pre-filtered data" are different contracts.
- An actor's own "owner-only" data should be retagged to "owned" at the adapter layer (not in DI core) before reaching core, which should only ever admit "owned"/"broadcast" visibility.
- Owner-scoped data must require a non-empty owner id **at construction time** — make unattributable owner-scoped data unrepresentable rather than trying to catch it later at filter time.
- Decide once whether trace admission accepts only one exact type or duck-types anything with the right shape/attribute — duck-typing is safer (fails closed, catches more shapes) but documentation must match whichever choice is made.

**RuntimeStateStore (append-only event log):**
- A read-only "tuple of events" property is not enough protection if the event objects (or nested patch payloads within them) are still mutable. Required test coverage: mutating the original event object after append doesn't rewrite history; mutating objects obtained back from the store's event accessor doesn't rewrite history; mutating a returned projection or nested patch dict/list doesn't leak into later projections. Fix: deep-copy on append, deep-copy on read-back, and deep-copy patch values during projection fold.
- Rollback is "replay to an offset," not physical deletion. Tombstones hide entities in projections without deleting them; a later non-tombstone event for the same key recreates a fresh entity rather than resurrecting the old one's fields.
- If listener/subscriber exceptions on event-append are considered acceptable ("fire and forget with a caveat"), characterize the contract explicitly and test it: the event lands in the log/projection first, the exception then propagates, any later listeners in the chain are short-circuited for that append, and removing the failing listener afterward leaves the store fully usable.
- Treat a "patch keys must be valid" check as a **pre-append boundary guard**, not a cache/listener concern — add an explicit guard function called before copying/appending, and test that a rejected patch leaves the log, offset, projection, and listeners completely unchanged. Also test any direct/lower-level projection-application entry points so callers can't bypass the guard by going around the normal append path.
- Declare mapping/entity keys (frontier refs, budget keys, patch keys) as string-only from early on, and reject non-string keys with a dedicated validation error type; decide explicitly whether `str` subclasses are accepted.

**Context/cache layer:**
- Subjective (per-actor) contexts can use copy-on-write over a shared objective projection; a local tombstone in one subjective context should hide the entity in that context only, and local recreation after a tombstone should start fresh rather than inheriting the parent/objective entity's old fields.
- Cache keys for a "frontier-keyed" recall/read cache should include the query, context id, scope, mode, policy/budget, and dependency-frontier version together — omitting any of these creates stale-cache bugs. Cache values should be deep-copied on both put and get.
- A cross-context invalidation event's `invalidation_scope` can be specified independently from its patch's own keys as a deliberate override — but if that choice is made, pin it with an explicit test where scope and patch keys differ, so the two don't silently get conflated later.
- Conservative (over-broad but frontier-scoped, never a global flush) objective invalidation across subjective contexts is an acceptable safety default — but record it explicitly as "over-invalidation for safety," not as precise copy-on-write-aware invalidation, so a later optimization pass knows there's room to tighten it.

**Test-fidelity gotchas found the hard way:**
- Cold-import / "does this module import a forbidden dependency" checks need to run in a **subprocess** — collection-time imports elsewhere in the test session make an in-process `sys.modules` delta assertion vacuous.
- No-aliasing tests must actually mutate the *real* source object after it's been "exported"/copied, not just assert equality once.
- When sentinel-testing that untyped/`Any`-typed fields can't leak secrets through serialization, cover **every** untyped field on the object (it's easy to test three of four and miss one, e.g. testing `observation`/`intent`/`verifier`/`outcome` sub-fields but forgetting a sibling `links` field).
- Validate malformed nested keys/values (e.g. resource-spend map entries) **before** any sort/ordering operation runs over them, or the sort itself becomes the crash site instead of a clean validation error.

**Schema-pin / protobuf-boundary lessons:**
- Distinguish **mechanism closure** (the hash/descriptor/type-field verification machinery itself is implemented and internally coherent) from **strict evaluation readiness** (the actual upstream engine schema exposes every field/message the feature needs, e.g. specific move-option/heal-enumeration fields). It's valid to report the first as done while the second remains an open gap — never invent placeholders or claim full readiness to paper over a real upstream schema gap.
- Model "does the schema still contain what we need" as an ongoing **stale-gap probe** inside the verifier/CLI itself (probe specific message names, service names, method names, and fields), so that a future upstream schema change turns a probe red automatically instead of leaving a readiness flag to silently rot as stale/forgotten.
- An import-boundary check for "no generated protobuf imports in DI core" should allow the designated adapter module as the one legitimate protobuf boundary, and should not be broadened repo-wide to cover pre-existing non-DI modules unless those call sites are being migrated as part of the same slice.
- **Line-ending sensitivity in schema pins:** with `core.autocrlf=true` on Windows, a pin generated from raw working-tree bytes can record CRLF while Linux CI sees LF for the same file, silently breaking descriptor-hash reproducibility. Make text-file hashes used in a schema pin **line-ending-canonical**, and compare pins against `git show HEAD:<file>` / git-blob content in tests (not raw filesystem reads) so line-ending churn doesn't false-positive and genuine content edits still get caught.
- Before opening/merging a schema-pin-touching PR, verify it can actually run in a dependency-injected environment reviewers can reproduce (e.g. via `uvx` with pinned extras) — a reviewer's sandbox may lack the same optional dependencies or network/cache access as the author's.

**Packaging/commit gate for accumulated untracked scaffold:**
- After several untracked, individually-reviewed checkpoints pile up, run a **distinct packaging/commit gate** before opening broader work: create a feature branch, commit exactly the reviewed scaffold paths, exclude local settings files, then independently verify the commit's file list, confirm the excluded settings file truly isn't present, confirm no staged/untracked files remain, and rerun compile/test.
- A packaging-commit review should specifically ask reviewers about membership/exclusion hygiene (are these exactly the right files, are local settings excluded, is it safe to report packaging complete) rather than re-reviewing implementation logic that was already reviewed earlier.
- Push/PR remains a separate, explicit user-approval gate from local packaging.
- If a later slice is packaged while an earlier PR covering its dependency is still open, branch it from the earlier feature branch (not `main`) so the diff doesn't include already-reviewed files from the base branch; open as draft if it's gated on the earlier PR merging, then retarget/undraft once that lands.

**Scope-discipline pattern for hardening slices:** when doing narrow hardening work (e.g. "make all entity/frontier/budget keys string-only" or "characterize listener-exception behavior"), explicitly keep it narrow and resist drifting into adjacent, larger subsystems (schema regeneration, adapter work, downstream integrations) that happen to be nearby in the codebase — park those as separately-labeled future checkpoints instead.

**Re-anchoring after drift:** if a session has drifted from its original mandate into unrelated PR-lifecycle busywork, re-anchor read-only against the original handoff/spec/state file and current git/PR status before picking the next code task — don't keep working a parked task just because its PR happens to be green. Keep checkpoint labels distinct from any external blueprint's task labels (a locally-numbered "hardening checkpoint" is not automatically the same thing as an externally-numbered milestone with a similar name) to avoid silently under- or over-claiming progress against the blueprint.

**Branch-collision avoidance:** when choosing what to build next while another PR touching the same subsystem directory is parked/open, prefer building an unrelated, independently-mergeable skeleton (stdlib-only, default-off, not imported by core, no exports from the package's `__init__`) over touching the same files as the parked PR — verify with `git diff --name-status origin/main...HEAD` that the new branch's changed files are disjoint from the parked PR's files.

**Merge-before-branching pattern:** if new work would touch the same directory as an existing open/parked PR, and the user authorizes it, resolve that PR's lifecycle first (merge/undraft only that PR, guard the merge against unexpected head-commit drift, preserve unrelated local dirt, verify the resulting main SHA) before cutting the new branch — and treat the resulting push-triggered deploy run as real evidence to monitor to a terminal state, not a background footnote.

---

## Packaging, Review & Workflow Lessons

### Reviewer-Lane No-Verdict Discipline

The general rule that a Gemini/agy quota or dispatch failure (empty `response`, no `TRIAD_REVIEW` block) is a **no-verdict**, never an approval, and must be surfaced to the user as an explicit gate (wait / waive-this-checkpoint-only / substitute reviewer / stop) rather than silently treated as consensus, is canonical — see `reviewer-transport-agy-gemini-codex.md` for the full rule and its general handling. Project-specific illustration from this batch: across the CP031/032/033/040/041 and packaging checkpoints, agy also returned `status: ERROR` while still carrying a complete, well-formed review block (treated as a transport anomaly once independently confirmed complete, not a defect), and Codex CLI once emitted a valid `TRIAD_REVIEW` plus a `turn.completed` event but left its wrapper process hung afterward (the wrapper was killed, the emitted content kept as the verdict with a "process-hang" caveat). A one-off waiver for a low-risk checkpoint was never allowed to silently become standing policy for later, higher-risk (schema/adapter/CAI) slices, and any reviewer approval was re-run as a focused closure review whenever the author made even narrow post-review edits.

### Git/Packaging Hygiene

The general rule that `git diff` / `git diff --stat` silently omit new untracked files — so reviewer packets and packaging steps must combine `git status --short --branch` with `git diff --name-only`/`--stat` and a `git diff --no-index -- /dev/null <file>` (or full embedded contents) for untracked files — is canonical, see `git-branch-worktree-and-fork-visibility-hygiene.md`. Project-specific illustration: this project hit it constantly in reviewer packets because entire checkpoint implementations (new adapter modules, new test files) were untracked scaffold, and the fix used here was always to embed full file contents or a `--no-index` patch rather than trust `git diff` alone.

Beyond that specific gotcha, this project's packaging workflow accumulated several additional, distinct hygiene mechanisms worth keeping in full:

- **Verify staged contents explicitly before commit:**
  ```bash
  git diff --cached --name-only
  git diff --cached --stat
  git diff --cached --check
  ```
  and after commit: `git diff --cached --name-status` should be empty, `git ls-files --others --exclude-standard` should be empty (no stray untracked files left behind).
- **Always exclude local agent/user settings** such as `.claude/settings.local.json` from staging/commits during feature checkpoints — treat as user-local, never stage, revert, or "explain away" as part of the implementation. Verify with `git diff --cached --name-only -- .claude/settings.local.json` returning empty.
- **Package exactly the reviewed/approved paths**, nothing more — no `git add .` / `git add -A` / `git commit -a`. Windows worktrees can show phantom Git-LFS filter dirt on image/binary paths even when the committed blobs are correct; before assuming a real change, spot-check with `git rev-parse HEAD:<path>`, `git hash-object --no-filters <path>`, and `git hash-object <path>` — if raw hashes match HEAD but filtered hashes differ, it's phantom LFS-filter dirt, not a real diff.
- **PR CI completion must be terminal and job-specific.** Wait for terminal check-run states before reporting; report test and deploy jobs *separately*. On `pull_request` workflows, deploy jobs are often present but *skipped* — report `skipped`, never `passed`, and never treat a skipped deploy job as deploy evidence or deploy approval.
- **A no-server smoke script must not inherit ambient DB config.** A no-server Playwright/local-route smoke that imports the app (web API, DB layer, etc.) can silently pick up an ambient production/dev `DATABASE_URL` and require optional drivers (e.g. `asyncpg`) it shouldn't need. Force a temporary local SQLite URL before importing the app under test:
  ```bash
  DB="$LOCALAPPDATA/Temp/<smoke-name>.sqlite3"
  rm -f "$DB"
  DATABASE_URL="sqlite+aiosqlite:///$DB" PYTHONPATH=. \
    <venv-python> path/to/no_server_smoke.py
  ```
  This avoids mistaking ambient DB configuration drift for a real product regression.
- **Final packaging report should always include:** PR URL and commit SHA; exact staged/committed file list; any remaining unrelated dirt (named, not hidden); local verification commands and observed pass counts; CI run id/event/conclusion and per-job conclusions; each reviewer's actual verdict (explicitly marking waived/no-verdict lanes as such, never as approval); and the non-goals that were preserved (no merge/deploy/restart/live-endpoint/SSH/SSM/prod/browser/other-PR action, as applicable).
- **Claude Code's own command-approval gates can leave a valid partial state.** If Claude edits authorized docs/code but is then blocked by its own approval walls on `py`/mutating `git`/`gh` commands, treat this as a partial-success state, not failure: read Claude's result/stderr, inspect `git status`/diff, and — only if the user already approved the exact scope — complete the *mechanical* control-plane steps (verify, stage the approved paths, commit, push, open PR, read back CI/PR state) without making further substantive edits. Record clearly that the author wrote/edited the content while the orchestrator completed the gated mechanics because the author's command lane was blocked.

### PR/CI Lifecycle Classification and Merge/Deploy Disclosure

**Inherited CI debt vs. a real regression (when a PR's CI is red):**
1. Capture the PR's run/job ids and the exact failing test names.
2. Pull the base branch's CI run for the *same* workflow and compare failing tests/assertions directly.
3. Compare pass/fail counts precisely — e.g. base `3 failed, 1200 passed` vs. PR `3 failed, 1345 passed`, where the extra 145 passes exactly match the new test suite added by the PR.
4. Confirm the PR's diff doesn't touch the failing tests' source paths.
5. If the same failures already exist on the base branch, classify as **pre-existing CI debt**, not a regression introduced by this slice — and report it precisely ("PR check is red from inherited trunk debt; this slice did not add failures"), never simply "CI passed."
6. Let the user choose what to do with that classification: post a PR comment documenting the inherited debt, open a separate trunk-repair PR, proceed locally while leaving the PR red, or merge only with explicit approval and branch-protection awareness.

**When PR CI fails specifically on a merge-result schema/pin check** (as opposed to a plain unit-test failure), don't assume "inherited debt" just because the branch was green locally — there's a **third** category:
- `current_slice_regression` — the branch itself, in isolation, fails or touched the failing behavior.
- `pre_existing_ci_debt` — the same failure already exists on the base branch alone.
- `base_drift_pr_merge_incompatibility` — branch and base are each independently green, but the *merged* result pairs an old assumption/pin from the branch with newer files from trunk.

Diagnose the third case with: `git merge-base HEAD origin/main`, `git log --oneline HEAD..origin/main`, and a scoped diff of exactly the files the pin depends on (proto files, generated bindings, the pin implementation, the pin's own test) between the merge-base and `origin/main`. If trunk changed the pinned schema/generated files after the branch's base, treat the failure as a **useful stop sign** (preventing a mixed-schema "collage") rather than a broken adapter. Before promising a simple re-pin, check whether the actual required schema surface (specific message/service/field names) still exists upstream — a missing/renamed symbol means real code reconciliation, not just a hash refresh. For an already-pushed branch, prefer merging `origin/main` into the PR branch plus a reconciliation/re-pin commit over rebase+force-push (which needs explicit user approval on a live reviewed branch). This kind of branch update goes beyond a generic "push/open PR" approval — stop and present the options explicitly (merge+reconcile is the safe default; rebase+force-push is not recommended; pausing until trunk churn settles is also valid) rather than picking one unilaterally.

**Stacked PR mechanics:**
- After a lower stacked PR is **squash-merged**, don't just retarget the next PR's base to `main` — the merge-base can fall behind the squash commit and bloat the diff with already-merged files. First update the upper branch so `origin/main` is actually in its ancestry (e.g. merge main into it), then verify the diff against `origin/main` matches only the intended slice, *then* retarget.
- If a CI workflow only triggers on `pull_request` for specific base branches, retargeting a PR's base via an "edit" API call may not itself fire a new CI run (an edited-base event isn't necessarily a `synchronize` event) — push/update the branch *after* changing the base, or use a user-approved close/reopen rather than a workflow-dispatch that has deploy-target inputs, if a fresh run needs to be forced without a real code change.
- After retargeting and/or pushing closure fixes to a stacked PR, re-read and refresh the PR body before undrafting — remove stale "depends on #N" text, outdated test counts, and old CI-red warnings; update it with the current base/head SHA, the actual green CI run, any deploy-skipped context, and any reviewer no-verdict disclosure. Stale PR-body metadata should block undrafting until it's corrected and re-checked.
- In a stack, do not pass a "delete branch on merge" flag when the just-merged PR's head branch is still the *base* of another open PR — deleting it can force GitHub to retarget or close the dependent PR. Leave it until the dependent PR's own retarget/undraft is explicitly authorized, then clean up.

**Merge-to-main = deployment-authorizing action, not just a PR close:**
- Before merging anything to a default/deploy-triggering branch, check the actual CI workflow file for `push`-triggered deploy jobs (e.g. "push to main deploys to both dev and prod via SSM if configured"). Treat a merge as an action that authorizes a real deploy, and get explicit user approval after stating that consequence in plain language — don't bundle it silently into "merge this PR."
- After an authorized merge, verify PR state, the new default-branch SHA, and the resulting push-triggered Actions run; report test/dev/prod jobs' outcomes **separately**, and never claim deploy success before the deploy jobs reach a terminal `success` state.
- **A green deploy job is not necessarily an actual deploy.** Inspect the job's steps/annotations: a job can succeed by hitting a configured "skip" path (e.g. succeeding right after a "check prod is configured" step because the target instance id env var is unset, so the actual AWS/SSM deploy steps never ran). Report this precisely as "job success, actual deploy skipped/not configured" — never as "deployed to prod."
- Don't pass a "delete branch" flag on merge unless explicitly authorized; after a squash-merge, record whether the remote feature branch still exists and ask before deleting it.

**Post-merge deploy evidence-gathering checklist:**
1. Identify the exact push-triggered run for the merge commit (record run id, URL, event, head branch/SHA).
2. Monitor to terminal state — any job still `IN_PROGRESS` or with an empty conclusion means nothing is final yet.
3. Use the CI tool's JSON job-listing for a compact overview, and view a specific job's raw log to inspect an actual deploy step (don't assume a convenience flag for per-job logs exists in every installed CLI version).
4. For a dev-environment deploy over SSM, verify the actual command execution from the job log (SSM command id, final status/status-details/response-code, and the deploy script's own output showing the server fast-forwarded to the expected commit range) — not just the job's overall "success" label.
5. For a prod deploy, explicitly distinguish three outcomes: real success, real failure, or "workflow/job success but deploy steps skipped because prod isn't configured."
6. If the feature branch is deliberately kept around post-merge, record its head SHA and ask separately before deleting it — only delete after confirming the PR is merged and the default branch actually contains the merge commit.

### PR Regression Salvage and Dev-Only Rollback Procedure

Applies when a PR mixes one valuable narrow fix with a live/dev regression in adjacent surfaces (UI, bridge protocol, logs), especially once the branch has already been deployed to a dev host for manual validation.

1. **Separate GitHub branch state from deployed-service state first.** Confirm `origin/main`/default-branch SHA, PR head, branch name, and PR open/closed state before touching any live host. If the default branch was never touched, say so explicitly — the code may already be fully isolated on the PR branch, and only the *dev deployment* (not any git state) needs rolling back.
2. **Only roll back dev after an exact approval** naming the environment, the PR/source SHA, the target SHA to roll back to, and the service/restart scope — never treat a vague "roll it back" as implying a merge/close of the PR too.
3. **Before a reset, inventory untracked files on the dev host:** block on unexpected *tracked* dirt, but list untracked files and check whether they'd actually conflict with the target tree — if they don't conflict, leave them in place rather than deleting/stashing blindly.
4. **A failed `git fetch` isn't fatal if the target ref is already present and exact.** If fetch fails for a transient network/SSH reason but the local ref for the target commit already exists and exactly matches the approved target SHA, it's acceptable to proceed — but report the fetch failure as a warning, never as proof the fetch itself succeeded.
5. **Post-verify with read-only evidence:** read back HEAD, branch, tracked-dirty file count, service active/enabled state + PID + start time, and a local/public health check after the reset+restart; save this as a rollback evidence artifact.
6. **Salvage the valuable slice in a follow-up commit:** revert only the regressed live/UI/protocol/log files back to the default branch's version; remove tests/docs that specifically covered the now-removed behavior; keep tests for the salvaged behavior intact.
7. **Verify the narrowed diff mechanically**, don't just eyeball it: `git diff --name-only origin/main...HEAD`, a targeted (expected-empty) diffstat for exactly the reverted files, and a grep across the PR diff for forbidden markers/terms tied to the removed concept — then rerun focused tests and `git diff --check`.
8. **Push and wait for PR CI** — treat skipped deploy jobs on a PR branch as expected, never as an implied deploy.
9. **Refresh PR metadata after narrowing.** If the branch is now e.g. "RAG-only" but the PR title/body still describes the removed clock/log/bridge work, update the description before pointing anyone at the PR page as the source of truth.

**Acceptance evidence to capture for this kind of operation:** PR branch/head/open-state; the target default-branch SHA; the new narrowing commit's SHA; the diff-name list vs. the default branch; an empty targeted diffstat proving the regressed files are back to baseline; focused test results and CI outcome; and an explicit statement that no default-branch/prod/deploy/service mutation occurred except the one separately-approved dev rollback.

### Safe-Sync, Scaffold Bootstrap, and Lock/Quoting Pitfalls

**Safe fast-forward sync while a local settings file is dirty:**
1. Capture `git status --short --branch`, the last commit, and a hash of the known local-settings file *before* touching anything.
2. Treat local settings files (e.g. `.claude/settings.local.json`) as user-local by default — never stage/commit them during a feature checkpoint.
3. Abort on any *unexpected* dirty file before syncing (i.e. dirt beyond the known local-settings file).
4. Fetch, and if the current HEAD is a strict ancestor of the remote default branch, prefer `git merge --ff-only` over rebase.
5. If the incoming commits also touch that same local settings file, protect the local copy first (stash or exact byte backup), fast-forward, then restore the user-local version afterward (left unstaged by design).
6. Verify the restored file's hash matches the pre-sync hash when the goal was pure preservation, and report that the settings file may legitimately remain "dirty" against the new upstream baseline — that's expected, not a bug.

**Stale `.git/index.lock` remediation** (when `git stash`/`merge --ff-only`/other index-writing operations fail on an old lock file):
1. Inspect the lock file's size, timestamp, and path.
2. Check for an actual live `git`/`git.exe` process holding the repo — match by process executable, not by grepping full command-line text (which can false-positive on the current shell's own command).
3. If the lock is zero bytes, old, and no live git process owns the repo, copy it aside (e.g. into the checkpoint/evidence directory) before deleting it.
4. Re-run `git status --short --branch` immediately after removal to confirm the repo is usable again.
5. Continue in the same working session with a narrow continuation task rather than starting a whole new implementation pass.

**Reviewer-packet construction pitfalls:**
- When building reviewer packets programmatically from command output, avoid nesting shell heredocs inside a `subprocess(..., shell=True)` call — Windows/Git-Bash/cmd quoting differences can corrupt `<<` redirections or accidentally append stray text (like an echoed exit-code expression) as a literal git argument, silently corrupting the "evidence" in the packet. If a packet is found to contain malformed verification output, rerun the verification with shell-safe commands and route the corrected evidence back through normal resolution before reporting closure — don't paper over a bad packet.

**T0/bootstrap scaffold acceptance checklist:** for a first/bootstrap checkpoint in a new subsystem, reviewers should specifically confirm: scope stayed genuinely narrow; local settings remained unstaged; test placement followed the repo's own configured test-discovery convention (not an assumed default); an import-smoke test proves no optional heavy dependency is required just to *import* the module; and no schema/generated-code imports or future-subsystem logic snuck into the bootstrap slice.
