# Code-slice review: schema/harness, DI transport, external-compiler mods, asset catalogs

Pitfalls specific to reviewing code or spec slices in the triad for three domains: protobuf/game-
harness schema and DI transport work (GAIA Differentiable Intelligence, `ai-server`), data-file mods
for an external compiler you cannot run (Hero Lab Classic PF1e, other embedded DSLs), and large local
media/asset catalog pipelines. Read it when writing a packet, a reviewer challenge list, or a closure
claim for one of these. Git packaging, PR/CI and rollback mechanics are in
`references/git-pr-and-ci-hygiene.md`; GAIA/DI canon-read seam design (`CanonProvider`,
`deck_canon_hash`, inventory vs content snapshots) is owned by `gaia-di-canon-provider-seams`.

## GAIA/DI: framing and ownership before any slice

- **Naming collision:** in GAIA, "HERMES" is the causal-attribution sub-component (`AttributionTrace`,
  `CausalLink`, "what caused what"), not the Hermes agent runtime. Write "HERMES (GAIA)" in packets
  and never let GAIA-HERMES content shape assumptions about the agent runtime.
- **Layer distinctions reviewers should enforce:** PRIMUS is a style/reference, not a blueprint Magi
  owns; MAGUS answers *why* the agent acts (goals, `goal_id`, budget modulation) and stays
  configured/stubbed in V1 unless the user changes the plan; HERMES (GAIA) is the V1 differentiability
  spine, not a mature autonomous RSI engine; the Hyperon/AtomSpace lane is early, default-OFF and
  non-authoritative, and V1 smoke must not depend on it.
- **Ownership/IP wording stays source-honest:** e.g. "AIRIS remains external-author work; FRAG owns
  Elowyn harness primitives and the game server; Magi integrates them." Never imply Magi owns PRIMUS,
  AIRIS, FRAG Elowyn, Ignis, OpenCog, Hyperon or PLN.
- **Separate surfaces in every report:** Magi/EARTHwise owns `ai-server`, the Arena UI and bridge
  scripts; Frag owns the Elowyn game server and move-legality oracle. A bridge smoke tests *our*
  integration against an external dependency, so "we don't control Frag's code" is not a blocker.
  Never collapse "Magi dev", "EARTHwise Arena prod" and "the Frag endpoint" into one label.
- **Sequencing drift check:** a clean transport checkpoint is not an architecture decision. When the user
  asks how PRIMUS/MAGUS/HERMES (GAIA) fit, run a design-alignment checkpoint against the current
  canonical Plan/GAIA cards (Overview, Implementation Plan, Control Plane, V1 Engineering Blueprint),
  with no packaging meanwhile. Each checkpoint says whether it advances the V1 cognitive loop or only
  hardens adapter mechanics; if attribution hasn't landed, let minimal HERMES (GAIA) attribution lead.
- **Reference-repo freshness:** when asked for the latest upstream state, pull the reference repos
  and separate improvements already adapted from commit messages that still limit maturity ("tasks
  non-functional"). New reference commits after a revised checkpoint get a concise pull-note through
  closure review; don't reopen already-accepted schema/replay conclusions.
- **Labels are not milestones:** a local "T4 hardening" checkpoint is not blueprint "T4 schema pin";
  adapter visibility work is not blueprint "T5 adapter/id mapping". Reconcile labels explicitly so
  progress is neither under- nor over-claimed. When re-anchoring after drift, start read-only
  (handoff, state file, live repo status, canonical spec cards) before picking the next code task.
- **Reconciliation packets:** keep evidence in a private checkpoint directory before touching
  canonical spec cards; split the `TRIAD_CHECKPOINT` into verified repo findings, spec reconciliation,
  risks, plan adjustments, reviewer focus and open decisions.

## Maturity labels and `evaluation_ready`

- **Three states, never blurred:** (a) implementation exists, (b) a gated smoke harness can classify
  endpoints, (c) a real engine endpoint answered and the code accepted it. Only (c) closes a live
  blocker; bridge code plus stub-backed tests is a "prototype bridge", not "working integration".
  Once (a) ships, remove stale "not implemented" prose.
- **`evaluation_ready` stays `false`** until live battle smoke, replay-capture/source-class
  verification and the terminal execution lane (e.g. heals through CAI/verifiers) are closed by
  evidence, not by code availability. Package fake-backed adapter work separately from live-bridge
  work.
- **Rename blockers, don't delete them:** when a mapping lands but no live transport or decision-
  cycle consumer exists, `T5_adapter_unwired` becomes `T5_oracle_transport_unwired`; the remaining
  runtime blockers stay named.
- **Mechanism closure vs strict readiness:** the pin/hash/descriptor machinery can be done while the
  upstream schema still lacks a needed field. Report both; never invent placeholders to close the gap.
- **CI is code-level evidence only for bridge/runtime slices.** Anything touching simulation code,
  UI/log format, bridge protocol, live command transport or a harness-only path needs a local
  functional smoke (Arena "Eval > Sims") before merge, unless the domain owner waives it. Get the
  owner's exact manual validation path by name for hand-off instructions.
- **Live-dial smoke shape:** read-only owned-side inventory (host, HEAD, service state, env-var
  *presence*, sanitized logs; no dial), a packet scoped to the owned side, reviewer closure, then the
  dial: one plain yes/no to the user only if their go-ahead didn't cover it, and no deploy, readiness-flag
  flip or gameplay command beyond what they okayed. A hardcoded endpoint in a repo is protocol
  archaeology, not proof it is non-prod; admin cards may sit beside credential cards, so read by
  section and never copy secrets into packets. A live error amid unrelated regressions needs exact
  local log evidence before it is blamed on the DI slice.
- **Misclassified results:** check engine terminal facts (clock, result enum, winner ids) first; the
  usual defect is terminal-condition *presentation*, fixed additively, not a bad classifier.

## Guard-firing and harness evidence

- **Runtime guard evidence needs branch attribution, not just a category string.** A refusal category,
  exit code or output-equal result can be shared by several guard branches; require each report row to name
  the guard/branch id, the precondition that made that branch reachable, the refusal category, and a
  discriminating observable (state delta, branch marker, ledger/register state, or other reviewed signal)
  plus a negative control. Do not change helper refusal categories merely to make the harness easier to
  assert.
- **Cleanup success is fresh-run capability, not an “already open” error.** Prove failed-path cleanup by
  observing cleared/dropped state and a successful subsequent fresh run; reserve an “already open” refusal
  for the deliberately-open control path, because it proves a leaked active run rather than cleanup.
- **Bind the code that actually executed.** Future harnesses must compare actual loaded helper bytes against
  the reviewed/authorized digest before and after a run, and authenticate the import/module path or loader
  source; CLI-provided hash values and stale harness constants are metadata, not proof of executed bytes.
- **Stale scaffolds stay stale after a constant refresh.** Updating expected hashes is a harness edit that
  needs review, and it does not by itself prove the scaffold can reach the new guard paths; review seam
  design and reachability before requesting execution approval.

### Source-mutation checkers: cross-platform proof

1. Reproduce on the execution platform before blaming a guard or its tests. Inspect bytes with
   `File.binread` in Ruby (or the language's binary equivalent) and compare with the text-mode read;
   a Windows text read can hide CRLF that remains visible to a Linux container.
2. Read and write mutation copies as bytes. Match LF and CRLF explicitly (`\r?\n`) or bound edits by
   stable markers, preserve the matched ending, and require exactly one match. Zero or multiple matches
   must produce an explicit nonzero `NOT APPLIED` result, because no valid mutation was tested.
3. Run the selected real tests on an unmutated copy first. Require an actual green test summary;
   an already-red baseline, zero tests, or a failed test launch cannot establish that a mutant was caught.
4. Drive regressions through the real editor and CLI, not a reimplementation. Cover LF and CRLF,
   missing and duplicated anchors, failed baselines, absent verdicts, and true survival. Assert the
   intended byte change and check generated syntax (for Ruby, `ruby -c <mutated-copy>`).
5. Run the actual mutations against the real guard tests on both supported platforms. Record baseline
   and mutant test counts, parsed outcomes, and child exit codes; distinguish test detection from
   malformed source or infrastructure failure before claiming the guards are load-bearing.
6. Verify container behavior in a fresh isolated copy and compare the serving tree before/after.
   Do not mass-renormalize a worktree or restart a healthy service merely to test a source-only checker;
   that changes unrelated bytes or runtime state without proving the checker tolerates both endings.

## Policy/configuration hardening: observation through consumption

1. Enumerate every constructor, refresh and final consumer before claiming a shared guard covers the feature. Trace canonical and legacy keys, delegation, first-turn refresh, one-shot resolution and rebuild paths; a startup-only test misses a later refresh that restores suppressed state.
2. Write a behavior matrix separating absent policy/default inheritance, explicit empty denial, malformed/failed observation, and authorized nonempty configuration. Use an unpinned consumer with a nonempty parent/default chain as the adversarial control, because pinned or already-empty parents can conceal inheritance bypasses. Preserve these distinctions through return types and sentinels; do not let truthiness or `None` turn denial into inheritance.
3. Bind authorization to the exact value and observation the consumer uses. Reject a gate that merely performs a clean read and discards its result while a separate stale snapshot supplies the chain. Check identity, credentials and route changes at policy consumption as well as policy writes; object identity alone cannot detect in-place mutation.
4. Exercise clean authorization → clean suppression → failed read → new consumer, including cross-scope switching and retention expiry. Require every writer of shared retained state to publish empty observations too, and order observation/publication so a delayed older reader cannot overwrite a newer denial with a fresh timestamp.
5. Test the real lifecycle with external calls stubbed: construction → first turn → retry/delegation or rebuild. Preserve safe-mode/user-config bypass semantics while continuing to enforce mandatory managed policy. Patch tests at the production read seam or use real temporary config files, preserving existing behavior assertions rather than weakening them to accommodate the implementation.
6. Accept red-first evidence only when the selected tests collect and fail on the intended behavior. Import errors, missing symbols and zero-collection runs are infrastructure outcomes, not defect reproduction. Verify the runner's file-list grammar, existence of every requested file, discovered file count, test summary and actual child exit code; wrapper completion alone is not a test verdict. Preserve invalid receipts separately, capture new receipts with command, source revision and exit status, and withdraw unsupported historical exit claims instead of retroactively adding footers.
7. Report closure by surface and state transition. A constructor fix does not close activation-time revalidation, and a helper's empty-chain test does not prove all inheritance paths respect an administrative denial. Carry an untested boundary explicitly rather than assigning it a lower severity solely to keep the slice narrow.

## Schema lookalikes, pins and repin after upstream advances

Reviewer challenge list for any protobuf/schema reconciliation:

- **Generated code can run ahead of bundled `.proto` sources.** Don't call a bundled proto set the
  "single schema source" if a later branch's generated client/server code has fields it lacks; state
  which ref owns each addition and require regeneration/pinning before integration.
- **Lookalike messages:** similar names (`PlayerStateInGame` vs `PlayerState`) can carry different
  fields. Distinguish live-observation from replay/bootstrap messages by field set, not by name.
- **"Latest negotiated schema" is a reference target, not a branch collage.** Gate implementation on
  pinning ONE coherent proto/generated set; never silently combine `dev`, feature branches and
  generated snapshots. While upstream is still moving, phrase draft specs as contract families plus
  schema gates.
- **A pin is more than "field exists":** one source ref/commit, input proto and generated-binding
  hashes, and the generated descriptor hash; CI rejects mixed refs. The verifier/CLI itself (not only
  pytest helpers) must fail when any root `*.proto`/`*_pb2.py` is on disk but unpinned or pinned but
  missing, and must tie generated files to descriptor modules in both directions.
- **Stale-gap probes:** model "upstream still lacks X" as machine-checkable probes that go red when a
  named symbol appears (`MoveOption`, `GetAvailableMoves`, `Actions.heals`). Scan message names,
  service names *and* service method names, not just message types, so a readiness flag cannot rot.
- **Line endings:** with `core.autocrlf=true` a raw-bytes pin records CRLF while Linux CI sees LF;
  hash over LF-canonical bytes, compare against `git show HEAD:<file>`, and add CRLF/LF-parity tests
  while real edits still change the hash.
- **Repin after upstream advances:** after a schema-pin PR lands, preflight current `origin/main`
  before the next behavior slice; a later upstream proto commit can make the pin stale and trunk red
  even though the earlier PR merged cleanly (fetch, branch from `origin/main`, run
  `env PYTHONPATH=. python -m di.adapter.schema_pin`, check recent `main` runs). When upstream adds
  the awaited surface (e.g. `MoveOption`, `ClientMessage.get_moves`,
  `GetAvailableMovesResponse(plays, attacks, heals)`): re-pin, move the new symbols into required
  coverage, clear the strict blueprint gaps, and reframe what remains as *runtime/data* blockers
  with `evaluation_ready=false`. When a lane moves (heals from `AI_data.Actions` to
  `GetAvailableMovesResponse.heals`), test the new location and delete stale "no surface" prose.
- **A merge-result pin failure is a stop sign, not a broken adapter:** if branch and base are each
  green but the merge pairs the branch's old pin with trunk's newer proto files, classify it as base
  drift. Before promising "just re-pin", confirm the required symbols still exist upstream; a
  renamed/missing symbol means code reconciliation. Branch-update mechanics are in
  `references/git-pr-and-ci-hygiene.md`.
- **Repro environment:** plain `pytest` often fails on missing app deps; use
  `env PYTHONPATH=. uvx --with pytest --with websocket-client --with protobuf pytest <tests> -p no:cacheprovider -q`
  (the `env` prefix survives nested Windows/Git Bash wrappers) before calling tests broken.

## Replay, hidden information and visibility gates

- **Replay/history logs are not safe training data by default.** They may carry owner-only or
  hidden-hand payloads; treat them as privileged audit streams until perspective filtering proves
  otherwise. Specs must name MDP vs POMDP: server-omniscient replay supports full-state replay;
  client-perspective logs are partial-observability traces.
- **A `source_class` enum alone is a weak boundary.** Require real gate functions
  (`require_server_omniscient(ctx)` for full-state reconstruction, `to_perspective_trace(ctx,
  actor_id)` for POMDP observations) and a test that raw privileged replay cannot build per-agent
  training traces.
- **Classifying a replay response:** inspect both the protobuf shape and the server's history-
  construction path. Both players' decks plus a repeated base64 `ServerMessage` stream suggests
  privileged replay; history appended before recipient filtering means hidden-info risk. If the
  endpoint was never exercised, write "target `server_omniscient_audit`; production visibility
  unverified until a real response is decoded", never "verified omniscient".
- **Seed alone doesn't prove determinism:** deterministic replay claims need explicit draw/RNG
  results or a committed event stream besides seed/deck/schema hashes.
- **Visibility-gate semantics reviewers should check:**
  - opaque payload with no visibility declaration -> malformed/validation error; declared-but-illegal
    visibility (owner-only for another actor, opponent-hidden) -> a distinct hidden-information error.
    Keep "unknown" and "known hidden" separate in tests and logs.
  - adapter filtering *drops* expected omniscient secrets; trace construction from allegedly
    pre-filtered events *raises* on any hidden tag. The drop-vs-raise asymmetry is intentional.
  - the actor's own owner-only data is retagged to "owned" in the adapter; DI core admits only
    owned/broadcast. Owner-scoped data requires a non-empty owner id at construction time.
  - evidence dependencies are explicit: `RecallResult`/`AttributionTrace` carry visibility tags and
    frontiers, and `ActionIntent` references its evidence so the verifier can fail intents built on
    hidden data.
- **Legal-move oracle coverage:** the oracle is authoritative only for action classes it actually
  populates. If collection is disabled for a class (heals), gate the V1 action space or record a risk.
  If the user makes an incomplete lane a prerequisite, non-population becomes a blocking readiness item;
  CI can stay green with strict `xfail` while a separate readiness gate blocks evaluation claims.

## DI transport, adapter and command-emission review checklist

DI core stays protobuf-free; all wire concerns live under `di/adapter`. Challenge each slice with:

- **Boundary:** no `*_pb2` import in `di/action`/`di/contracts`; proposals carry DI value types, not
  raw protobuf. Verify with an AST guard plus a runtime probe that `import di.adapter` leaks no
  `_pb2` module; a `*_pb2` allowlist carve-out can be smuggled via alias
  (`... import client_messages_pb2 as bar_pb2`), so use an exact predicate with smuggling tests.
- **Transport seam:** byte-oriented and injected (`exchange(payload: bytes) -> bytes`); tests decode
  the fake's captured bytes and feed serialized responses back.
- **Authorize the actual destination, not merely the requested URL.** Inspect the installed client's
  redirect and reconnect behavior before crediting an endpoint allowlist; a property returning the original
  URL does not prove where the connection went. Disable redirects at connection establishment
  (`redirect_limit=0` for websocket-client), or authorize every destination before application bytes are
  sent. Exercise the real client handshake over scripted sockets with real DNS/connect calls refused;
  include redirect refusals, a valid same-endpoint upgrade control, and an old-behavior mutant so tests
  prove the boundary rather than merely asserting a mocked connection keyword.
- **Move-oracle mapping:** build the request as a real `ClientMessage` (`GET_AVAILABLE_MOVES` with a
  present empty `get_moves`, `SetInParent()`), map `plays/attacks/heals` into
  `LegalAffordances(source_oracle=ENGINE)`, convert every `MoveOption` into an immutable DI value.
  Malformed envelopes (wrong type, missing response, foreign object, bad `frame_id`) raise; a genuine
  all-empty `GetAvailableMovesResponse()` is a valid empty affordance set and needs its own direct
  test.
- **Fail closed on identity:** a missing, blank or mismatched actor/player id raises, never degrades
  into an empty/default result. Validate every locally known id before the first exchange and assert
  the fake's sent-list stays empty. Whitespace-only ids are blank, but never trim ids with real
  content. The mapper checks `frame_id`; the transport slice must also check
  `GetAvailableMovesResponse.playerId` belongs to the acting player.
- **Preserve the engine's answer:** keep `requires_target=True` with empty `target_uids` visible and
  gate it downstream; add downstream gates instead of mutating `LegalAffordances`.
- **WebSocket receive loop:** skip unrelated pushes/text/empty frames; raise on timeout, close,
  `recv()` returning `None`, unparseable binary, send failure or frame-budget exhaustion. Match
  request ids only when both sides carry them; with no response echo in the schema, document
  outbound-only correlation and keep player correlation load-bearing. `close()` closes the socket only
  if the transport opened it (`url=` vs injected `ws=`); test both.
- **Test-branch honesty:** a "missing dependency" test can hit the connect path while the package is
  installed; force it with `sys.modules['websocket'] = None`, assert a guard-unique string, and test
  the URL path with a fake module recording `create_connection(url, timeout=, header=)`.
- **Smoke scripts:** explicit `--url`, never a default real host; handshake/oracle frames only;
  nonzero exit on a non-game endpoint; stable JSON outcome strings (`no_url`, `connect_failed`,
  `not_a_game_endpoint`, `oracle_failed`, `oracle_ok`).
- **Filter + verifier agreement:** closure review must test both layers on the same adversarial
  inputs. Real bug shape: the chooser refused a target on a no-target move, but the verifier only
  VETOed targets outside the legal set, so a forged `requires_target=False` proposal with an attached
  target passed. Ask: (1) does every filter refusal have a verifier VETO if construction is bypassed?
  (2) are legal no-ops (no target, end-turn with `move=None`) still allowed? (3) targeted actions only
  with a present, legal target? (4) one documented id-space, with uid<->symbol translation actually
  implemented? (5) did a downstream-gate slice avoid touching oracle/transport/mapping files?
- **Command envelopes:** build envelopes only for grounded, tested families; reverse normalized
  symbols to raw ids via an explicit function; fail closed on raw payload strings and on malformed
  symbols for every id field (source, target, slot); entity-targeting families map to the entity
  field (`hero_player_id`), not generic `target_id`; `turn_id` required-nonblank for every family;
  non-string optional correlation fields raise the module's boundary error, not a raw `TypeError`.
  The emission slice must refuse blank/non-actionable ids even if the mapper copied them.
- **Response correlation:** match response type to command family first; enforce echoed
  `request_id` only when both sides are nonblank; an incidental actor id on an end-turn response
  must match if present, and the weaker fallback is documented if absent. Don't hard-compare a field
  across request/response until live semantics are observed. Return immutable value objects.
- **Don't bolt a sync seam onto an async event loop:** if the bridge receives responses via an async
  handler, owning the live send first risks duplicate sends or miscorrelation. Make "own live
  transport" a deliberate later step (bounded response-queue shim vs async refactor).
- **First live integration = shadow path:** feature-flagged, one decision per session, hooked after
  legacy picks its action; the new pipeline builds its full record while legacy still sends, with
  turn/actor ids from legacy state (fail closed if blank). Acceptance is **byte parity** with the
  legacy send. Use a `None` "no request yet" sentinel, skip non-matching message types before
  consuming the one-shot flag, test no-op paths; UI/log changes are additive rows only.
- **Parity is command-family-specific.** Do not carry live byte-parity evidence for `PLAY` over to
  `END_TURN`, attack, heal or other command families. If a DI rule's likely live output is non-`PLAY`,
  get a same-family live validation route or state explicitly that engine acceptance is unproven.
- **Rule vocabularies must cover the engine's legal-affordance surface.** A chooser that counts only
  playable cards is not safe to promote as an "end turn unless exactly one legal play" rule while
  legal attacks or heals may exist; either gate the live drive to the counted action lane or count every
  populated affordance family before emitting.
- **Helper tests are not live wiring.** When a slice adds a narrower live-endpoint or fake-only guard,
  verify the production controller actually calls that helper before claiming the live emit path is
  narrowed; tested dead code is only a future design note.
- **Hyperon/MeTTa packaging is part of the slice boundary.** Before declaring `hyperon` absent or
  making it optional, inspect root dependencies, CI and deploy scripts, and existing admin/bridge probes.
  If the runtime is already installed in production for adjacent Hyperon features, pin the interpreter
  version used by rule queries and add lazy-import/fail-closed checks rather than silently removing it.
- **A concrete correlation bypass is blocking even when all tests pass** (it just isn't tested yet):
  regression test first, fix, re-verify, fresh focused closure. After narrow fixes, check module
  docstrings for prose that now contradicts behavior.

## DI state, cache and lane-skeleton review traps

- **Append-only store:** a read-only tuple of events is not immutability if events or nested patches
  are mutable. Test mutation of the appended original, of objects read back, and of returned
  projections/patches; fix with deep copies on append, read-back and projection fold. Rollback is
  replay-to-offset; a tombstone hides, and a later event recreates a fresh entity.
- **Pre-append guards:** patch-key validation runs before copy/append, and a rejected patch leaves
  log, offset, projection and listeners unchanged, including via lower-level entry points. Keys are
  string-only with a dedicated error. Tolerated listener exceptions need a tested contract.
- **Context/cache:** recall cache keys include query, context id, scope, mode, policy/budget and
  frontier version, deep-copied on put/get; local tombstones hide only in their subjective context;
  over-broad frontier-scoped invalidation is acceptable if labelled as such.
- **Attribution/credit invariants:** `weight` is a non-negative magnitude and polarity is the only
  direction; test that negative weights fail closed (else a penalty becomes a reward). Materialize
  one-shot iterables once and store the materialized value; reject strings/bytes/scalars with the
  domain error (a validate-then-`tuple(iterator)` helper silently drops generator data).
- **Early AtomSpace/Hyperon lane skeleton:** separate the thin-lane proposal gate from Arena-smoke
  gates run with the lane stubbed. Stdlib-only, default OFF, not exported from `__init__` nor
  imported by DI core; export only allowlisted scalars/ids plus `(ref_id, visibility)` pairs, never
  `Any` payloads; typed loud failure when a caller requires the disabled lane. With adapter PRs
  parked it is a safer next slice than CAI/verifier work if its files are disjoint from theirs.
- **Test fidelity traps reviewers keep finding:** cold-import checks must run in a subprocess (a
  collection-time import makes `sys.modules` deltas vacuous); add a static AST guard over the lane
  file rejecting forbidden imports at any scope, including deferred function imports; no-aliasing
  tests must mutate the *real source* object after export; secret-sentinel tests must cover *every*
  untyped field (the forgotten sibling, e.g. `links`); validate nested keys/values before any sort so
  the sort isn't the crash site.
- **Pre-review probes:** before dispatch, run one or two cheap adversarial probes on the new API
  boundary (e.g. `evidence=None` leaking a raw `TypeError`); a micro-fix before review saves a round.
  Re-run the author's verification yourself; include full contents of untracked new files in packets.
- **Bootstrap/hardening slices:** stay narrow (no generated-schema imports or future-subsystem
  logic), tests in the repo's discovery path, an import-smoke proving no heavy optional dependency is
  needed; park nearby schema/adapter work as separately labelled checkpoints.

## External-compiler mods and embedded DSLs (Hero Lab PF1e)

- **The user's compile/reload is the only red/green oracle.** Static XML/JSON/YAML parsing proves
  container well-formedness only, never that an embedded script compiles; report it that way. End
  every implementation slice in a small user-testable compile checkpoint.
- **Roles:** Claude writes, reviewers review, Hermes writes packets/state and verifies files. Use
  explicit data paths (`C:/ProgramData/Hero Lab/data/pathfinder_test/`), not broad Windows searches
  (which can hydrate cloud-sync folders).
- **Precedent before syntax:** find shipped Paizo/community data for every macro/field and for the
  *expression shape*. "A simple macro works" does not mean a nested form of it parses.
- **Error-dialog debugging:** transcribe thing id, bootstrap thing id, eval number, phase/priority
  and reported line verbatim; extract the `<eval><![CDATA[...]]></eval>` body and renumber from 1
  (reported lines are script-relative); map to the exact expression; route a narrow Claude fix plus
  Codex closure before asking for a retry.
- **Parser-safe arithmetic:** `minimum(5, 1 + round((lvl - 6) / 3, 0, -1))` failed to parse although
  `round(x/3,0,-1)` alone is precedented. Use an explicit threshold ladder
  (`if (lvl >= 18) then bonus = 5 elseif ... endif`, then `doneif (bonus = 0)`). For multi-part
  effects guard each effect separately instead of an early `doneif` that skips later ones.
- **Idioms proven by real compile/reload (PF1e):** deflection AC
  `#applybonus[tACDeflect, hero.child[ArmorClass], bonus]`; resistance to all saves
  `#applybonus[svResist, hero.child[svAll], sv]` (not raw `svFort/svRef/svWill.field[Bonus]`);
  enhancement to natural armor `#enhancementbonus[hero.child[mNatural], na]` (not raw `tACNatural`);
  `#applysr[11 + lvl]` self-bootstraps spell resistance here; `PostAttr/10000` works for level-derived
  bonuses; `lvl = #totallevelcount[]`. Typed-bonus stacking (vs cloak/amulet) still needs a runtime
  check. On success, record the parser lesson *and* the newly proven idioms.
- **First mechanics slice:** 2-3 fixed-cost, non-repeatable numeric abilities; one narrow `<eval>`
  per target thing; update only that thing's stale note; parse the whole file and count evals so a
  broad accidental edit shows; prefer typed macros over raw bonuses.
- **Description honesty:** approximations (e.g. base SR only, raise/lower toggle deferred to GM) go
  in the Hero-Lab-visible description, not only a checkpoint note.
- **Selection surface is a separate review question from accounting.** Resources/panellinks are a
  ledger and display, not a user-selection surface. Working pattern: a bootstrapped `Configure` as the
  picker (list 1 grants, list 2 spends), custom resources as the ledger with caps enforced in
  resource scripts, `Configure` counts not used as the budget. Start with a skeleton plus one pilot per
  category, no `.dat` edits, and compile before scaling.
- **Compsets:** declare component and compset explicitly with every needed compref (`Value`,
  `Ability`, `UserSelect`, ...); a shipped `compset="X"` or `autocompset="yes"` proves nothing.
- **Bootstrap phase/priority:** a bootstrap `containerreq` must run before the earliest rule/script
  on its target (`Condition phase/priority (First/500) ... occurs after earliest rule/script
  (First/100)`). Move *all* sibling bootstrap gates earlier (e.g. `First/50`), using the reported
  earliest script as the upper bound.
- **Optional subsystem toggle:** a selectable `.1st` `<source ... selectable="yes" parent="...">`
  under the house-rule parent gating the mechanic's bootstraps
  (`<containerreq phase="First" priority="50"><![CDATA[hero#source.pXHROption]]></containerreq>`),
  while content `usesource` stays on the canonical product source.
- **Visible ledger pitfalls (found only by live compile):** `cfgMax*=-1` gave a false "too many
  added" error; use static `0` plus a `Final` eval `cfgMax = cfgSpent + 1`. Put compact readouts in
  `field[cfgObject*].text`, not a long `livename` (reused in headers/Validation). Don't iterate on
  `panellink`; use a custom `.dat` panel, or replace the generated Configure tab with a same-named
  panel and remove only the Configure *bootstrap* (thing stays inert), reviewed first. Label scripts
  can't do resource arithmetic/`childfound`; read existing Configure fields; `left` is reserved.
  Multi-source `<live>` needs CDATA and both toggles. `<usesource>` must precede `<tag>` (XML parse
  passes, Hero Lab rejects). Count `{i}`/`{/i}` markup after text edits.
- **Catalog-first expansion:** extract a machine-checkable source table (kind/name/cost/marker, body
  text, exclusion list); slice by content family so compile errors bisect; "see text" costs get `0`
  plus a visible "not ledger-accounted" note, but a real base cost is used now; bounded repeats keep
  the uniqueness flag plus a deferred note; source markers stay out of `name`. Make reviewer
  recommendations writer requirements (sample first, then parse, id-collision grep, counts, cost audit).
- **Verify the catalog yourself:** counts per family, one cost field per thing, correct source, no
  duplicate ids, no unexpected tags, repeatability against a per-entry audit list, a real `xml.etree`
  parse; route the full file plus source JSON to review before the user compiles.
- **Chooser mechanics:** "for every N points choose one X" at equal cost -> repeatable fixed-cost
  pick, disclosed. Reuse existing chooser fields (`UserSelect` plus `ChooseSrc`) behind
  `doneif (field[usrChosen1].ischosen = 0)`; use a non-stacking macro
  (`#applybonus[BonComp, field[usrChosen1].chosen, amt]`) and challenge any raw `+=` stacking claim;
  disclose unpreventable duplicate choices in the visible text. Closure confirms render location,
  unchosen guard, non-stacking, duplicate disclosure, per-pick spend and prior ledger invariants.
- **Tags and adjacent subsystems:** a pick-local tag is not automatically visible to hero-level
  prereqs; choose and review one pattern before anything consumes it, and don't add tag groups
  nothing reads yet. Quarantine lookalikes of a shipped subsystem (e.g. Spheres drawbacks/boons):
  assert no child element/tag/eval references its real accounting ids, and treat direct integration
  as its own dedicated review slice, since it can corrupt upstream bookkeeping.
- **Reviewer lanes for mechanics:** mechanics evals are higher-risk than catalog text. A missing
  verdict is `no_verdict`, never approval; with Gemini/agy dead, proceed on Codex's verdict
  (`waived/no_verdict`). If no reviewer answers, a small isolated slice can still go to the user's
  compile with the gap stated; restore review before scaling a catalog, since a skeleton-slice
  waiver doesn't silently cover a large expansion.
- **User compile checklist (with exact ids):** reload the data source, no errors; enable the product
  on a test hero; pickers show the intended entries; pilot picks move the ledger as expected; any
  source toggle appears under the right parent and works off/on; a hidden second list points to an
  "AllowN"-style visibility helper as the likely next fix.

## Large local media/asset catalog pipelines

- **Catalog writes are local mutations** even when no asset moves: state the disjoint output root
  (e.g. `D:/_VTT-Catalog/`) in the report. Reviewers block a catalog dir under a scan root (the
  crawler catalogs its own output and breaks counts and resume).
- **Phase 0 stat-only census:** approved roots only; no byte reads (no hash, header, magic sniff, ZIP
  EOCD, dimensions). Check `fsutil behavior query disableLastAccess` first, since any read may update
  last-access. Skip reparse points explicitly (`follow_symlinks=False` misses junctions and cloud
  placeholders) and assert canonical paths stay under the roots. Resume (committed offsets plus run
  fingerprint) is distinct from refresh (new run diffed against the prior ledger). Don't live-read
  progress files during a Windows run (sharing violations on `os.replace`; retry the replace).
- **Phase 1 entity tables:** `files.csv` (physical files), `containers.csv` (archives/modules, blank
  member counts unless a container-read pass ran), `master_catalog.csv` (logical items, rights fields
  from the start, exact manifest type plus broad modality), `reconcile_qa.csv` (every anomaly as a
  signal, never a destructive action), `summary.{json,md}`. Every marketplace manifest item gets a
  master row, including owned-but-not-downloaded.
- **Rights defaults stay conservative:** personal-use platform assets -> no-AI/not training-cleared;
  independent assets -> unknown/needs-review. Variants (grid/gridless, day/night, animated,
  resolution, watermark) are clustered with evidence, never merged or deleted as duplicates.
- **False enrichment is a blocking correctness bug.** Exact `(creator_key, asset_key)` matches consume
  their source row first; normalized/fuzzy matches enrich only when unambiguous on both sides and
  unconsumed; reused or ambiguous matches become QA rows (`normalized_inventory_reused`,
  `normalized_census_collision`, ...) and copy no title/tags/source_url/rights/provenance.
- **Phase 2 byte reads:** first a CSV-only Stage 0 classifier (extension/path/manifest only; `.json`
  defaults to metadata class) that emits byte budgets from `size_bytes` and a structured, scope-hashed
  pilot manifest (`file_record_id`, `abspath`, `size_bytes`, `mtime_ns`, `content_class`, ...),
  not a bare path list. Proceed within the stated
  budget and last-access policy; ask the user only if reads would hydrate cloud-only files or the budget
  is large. Revalidate each file against Phase-0 metadata before reading and route mismatches to QA.
  Perceptual hashing and ZIP EOCD/member counts are separate passes; EOCD stays read-only and falls
  back to QA on ZIP64/oversized directories.
- **Reconcile closure, not census completion:** verify directly (not from a child-agent summary):
  manifest finalized, no leftover temp progress file, row counts equal summary counts with unique
  ids/paths, committed offsets equal file sizes, container count matches policy, master count =
  asset groups + all manifest items + inventory-only rows, no training/remote-host/rights-cleared
  flag set before the rights decision, QA rows never used as provenance or selection evidence.
- **Reviewer packet focus:** the items above plus: byte-read eligibility never implies training
  eligibility, and remote sync/ML extraction stay held until rights/scope are answered. When one
  reviewer blocks on enrichment, the block controls: patch, regression test, rerun, closure to both.
- **Checkpoint order:** Claude drafts a read-only plan (no moves, deletes, extraction, upload or
  dataset shards); review; read-only preflight (roots, reparse status, output disjointness,
  last-access, manifest counts); small pilot before a full run. Default phrasing:
  "`D:/_VTT-Catalog`, stat-only pilot, magic sniffing deferred".
- **Re-scope to a remote subset (Foundry):** park ML/dedup/hash pilots, select candidates from the
  catalog, separate direct-usable media from containers/modules/zips/tokens, keep rights notes for
  human review, redact remote credentials, and run only a read-only remote audit (free space, current
  asset sizes, shallow inventory) against the upload budget. The upload itself is an externally
  visible write: one plain yes/no to the user naming subset, destination, space budget and backup. Then
  load `foundry-vtt-asset-operations` for the upload/cost/Foundry-layout workflow.

## Routing followups into existing Hermes sessions

(From these workstreams; no other home.) Write a routing manifest (followup, session id, why, packet
path, unsent items) before sending; don't invent a session per followup. Packets are passive (no
actions, no approval inferred; brief receipt) and sent tool-disabled:
`hermes chat --resume <id> --query-file <packet.md> --quiet --max-turns 1 --toolsets '' --reasoning none --safe-mode`
(with tools on, the one turn goes to loading a skill). Never inject during an active turn/lease; if
only the receipt was interrupted, resend just a no-tools acknowledgment. Verify in the session store
across all messages (`active=1` misses compacted notes) and report `@session:<profile>/<id>` links.
