# GAIA DI / Elowyn harness reconciliation lessons

Use for source-grounded architecture/spec reconciliation when a triad is reviewing game-harness, protobuf, replay, or telemetry surfaces.

## Pattern that worked

1. Create a private checkpoint packet first; do not mutate canonical wiki/spec cards while evidence is still being reconciled.
2. Make Claude produce a structured `TRIAD_CHECKPOINT` with separate sections for verified repo findings, spec reconciliation, risks, implementation-plan adjustments, reviewer focus, and open user decisions.
3. Route the same checkpoint to Codex and Gemini with an explicit adversarial review schema. Treat `block` / `changes_required` as controlling until Claude revises.
4. Preserve every packet/review/revision under `profiles/<profile>/triads/<workstream>/checkpoints/` so compression does not erase the source chain.

## Durable pitfalls from the GAIA DI / Tencent Ignis checkpoint

- **Generated code vs proto source:** do not call a bundled proto set the “single schema source” if live repo evidence shows later generated client/server code has fields missing from that proto set. State which branch/ref owns each schema addition and require regeneration/pinning before integration.
- **Similar message names:** distinguish live-observation messages from replay/bootstrap messages. In this session `PlayerStateInGame` and `PlayerState` had overlapping but different field sets; conflating them caused a blocking reviewer issue.
- **Replay is not automatically safe training data:** raw replay/history logs may contain owner-only or hidden-hand payloads. Treat raw logs as privileged audit streams until recipient metadata or perspective filtering proves they are safe per-agent observations.
- **MDP vs POMDP:** server-omniscient replays can support full-state deterministic replay/training; client-perspective logs are partial-observability traces. Spec language must name which one is being used.
- **Seed is not enough:** for Unity/game replays, require explicit draw/RNG results or an equivalent committed event stream in addition to seed/deck/schema hashes if deterministic AtomSpace replay is claimed.
- **Legal-action oracle completeness:** a server legal-move response can be an authoritative verifier only for the action classes it actually populates. If a list/model exists but collection is disabled (e.g. heals), gate the V1 action space or add an explicit risk.
- **Maturity labels:** source-level bridge code plus stub-backed tests justify “prototype bridge,” not “working production integration,” unless a live run was actually exercised.
- **Ownership framing:** separate external contributors precisely: e.g. “AIRIS remains Berick Cook/SingularityNET-origin work; FRAG owns Elowyn harness primitives; Magi integrates them.” Avoid phrasing that implies Magi or FRAG owns external cognitive components.
- **Reference-repo freshness can change maturity nuance without changing architecture.** If the user asks for the latest upstream/external component state, pull/fetch the explicit reference repos and compare the integrated copy to upstream. For AIRIS-style integrations, distinguish (a) upstream persistence/API improvements that may already be adapted in the app repo from (b) upstream commit messages that still limit maturity (for example, “tasks non-functional”). Feed this nuance into the reconciliation note instead of reopening accepted schema/replay conclusions unnecessarily.
- **Closure review after new reference pulls.** If new external reference commits arrive after Claude’s revised checkpoint, append a concise pull note and route *that note plus the revised checkpoint* to Codex/Gemini closure review. Ask whether the new reference invalidates the checkpoint or only adds nonblocking wording nuance; do not advance from “accepted” to public patching until both closure reviews are read back.
- **Latest negotiated schema is a reference target, not a branch collage.** When the user says to use “the latest Berick/FRAG-negotiated schema,” inspect the newest coherent branch/ref that carries the needed contract families, but require a gate to pin ONE coherent proto/generated set before implementation. Do not silently combine fields from `dev`, feature branches, and generated snapshots as if they were one schema. Phrase draft specs as contract families and schema gates when the source schema is expected to keep changing.
- **Replay investigation pattern.** To classify `GetReplay`/history source class, inspect both the protobuf response shape and the local/server history construction path: response fields like both players’ decks plus a repeated base64 `ServerMessage` stream suggest privileged replay; history appends before recipient filtering indicate hidden-info risk. If the remote backend was not exercised, write “target server_omniscient_audit when available; production endpoint visibility remains unverified until a real response is decoded and classified,” not “verified omniscient.”
- **Prerequisite vs exclusion matters.** If the user says an incomplete action lane (for example heals) should be a prerequisite, revise risks and implementation gates accordingly: schema lane existence is not enough, and current non-population should become a blocking evaluation-readiness gate rather than a V1 exclusion unless the user explicitly accepts restricted smoke-only scope.
- **Early Hyperon lane without making it load-bearing.** If the user wants AtomSpace/Hyperon in the earliest architecture for recursive self-improvement practice, split the gate: an architecture/proposal acceptance gate for a thin Hyperon access lane, and separate Arena-smoke/evaluation gates that can run with Hyperon disabled/stubbed. Require a kill switch that defaults OFF when MAGUS/HERMES/AtomSpace packages are absent.

## Engineering-blueprint follow-on after spec/card reconciliation

Once canonical cards/specs are reconciled, move to an implementation blueprint before code. For the GAIA DI / Elowyn workstream, the durable pattern was: `Elowyn proto/generated schema → thin schema adapter → GAIA internal contracts → RuntimeStateStore + CAI + Verifiers + AttributionTrace → optional/stubbed Hyperon lane`.

Blueprint details reviewers should force before a writer packet:

- **Adapter boundary:** protobuf/FRAG field names stay inside `di/adapter`; DI core uses internal command/value objects (for example `ProposalPayload` / `EngineCommand`) and internal symbols. Add an ID-map layer for internal symbol ↔ engine `TargetId`/`SlotId`/uid translation.
- **Schema pin mechanism:** not just “field exists”. Pin one source ref/commit; record input proto/generated hashes, generated descriptor hash, and regenerated binding hashes; CI rejects mixed refs/branch collages.
- **Predictive sim scope:** for a first vertical slice, avoid reimplementing game card effects locally. Use a shallow expected-diff dry-run over the RuntimeStateStore plus engine legal-affordance membership; full effect simulation is post-V1 unless the engine exposes it.
- **Replay hard boundary:** a `source_class` enum alone is weak. Add gate functions such as `require_server_omniscient(ctx)` for full-state MDP reconstruction and `to_perspective_trace(ctx, actor_id)` for POMDP observations; test that raw privileged replay cannot directly build per-agent observations/training traces.
- **Hidden-info evidence tracking:** make evidence dependencies explicit. `RecallResult` / `AttributionTrace` should carry visibility tags/frontiers, and `ActionIntent` should reference evidence so the verifier can fail intents based on opponent-hidden or owner-only data.
- **Scope control:** keep first-turn vertical-slice acceptance to one legal turn plus recovery paths. Move full-match smoke to a follow-on milestone so the first writer pass does not sprawl.
- **Test discovery:** do not hedge on where tests live. Inspect the repo’s pytest config first; put executable tests in already-discovered paths or explicitly add discovery support.
- **Strict xfail gates:** if an upstream action lane (for example heals) is absent but expected later, use strict xfail for CI-green smoke while keeping a separate readiness gate that blocks evaluation claims until the lane is truly green.

## Reviewer prompts to include

Ask Codex/Gemini to challenge:

- exact protobuf/message-field mappings and branch/version drift;
- hidden-information leakage in replay/history/telemetry streams;
- whether replay is server-omniscient or client-perspective;
- whether source code was runtime-tested before maturity labels like `working`, `live`, or `deployed`;
- whether legal-move enumeration covers every engine action class;
- ownership/IP phrasing for external systems;
- for engineering blueprints, adapter-boundary leaks, replay gate enforcement, hidden-info evidence tags, shallow-vs-full simulation scope, test discovery, and first-slice scope creep.
