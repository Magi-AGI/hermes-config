# Inkling CP8e contact quench + CP8f steam heat + CP8g ice formation cooling + Unity relay recovery

Session lessons from Inkling thermal-simulation tuning:

- after removing legacy thermal affinity masking, Fire and Water could coexist/swirl because the active affinity groups did not contain Fire, Water, and Steam in the same product matrix;
- typed/direct Steam injection initially left the heat layer untouched, so painted Steam could be born at room/cold temperature and collapse back toward Water;
- Ice should be a cold source only on formation: direct painting stamps cold once, and grown Ice cools only when Water converts to Ice;
- Unity relay verification can recover cleanly after editor reload by probing identity first, then running narrow source checks and Test Runner filtered suites.

## Contact chemistry pattern

- If a contact reaction must produce an ink that is not present in the existing active group, do **not** try to encode it by tuning thermal thresholds or by reactivating a broad legacy thermal group.
- Add a narrow dedicated `AffinityGroup` whose four slots contain exactly the reactants/products needed by the product matrix.
- For Fire + Water => Steam in Inkling:
  - slots: Fire, Water, Steam, Ice.
  - Fire x Water product column: Fire `-0.5`, Water `-0.5`, Steam `+1.0`, Ice `0`.
  - keep other product columns inert unless intentionally adding more chemistry.
  - keep `thermalTransitions: []` and `thermalSources: []`; authored thermal data in any active group can replace/fork default baked thermal rules.
- Add the new contact group to the scene alongside organic groups, while keeping broad legacy `ThermalGroup` inactive if thermal phase-change mode is meant to own steam/water/ice thresholds.

## Typed ink temperature pattern

- Treat direct typed injection as a one-shot initial condition on the heat layer, not as a continuous source.
- Centralize ink-to-temperature mapping in the runtime context hook used by the injection queue (for Inkling: `SimulationContext.TryGetInjectionTemperature` called by `OperationQueue.StampInjectionHeat`) so batched and fallback injection paths stay consistent.
- Keep thermodynamic roles distinct:
  - Water stamps neutral/room temperature.
  - Fire stamps max temperature.
  - Ice stamps min temperature.
  - Steam should stamp a hot-but-not-fire default between Water and Fire.
- For the CP8 neutral layout (`neutral=0.5`, `condense=0.65`, `boil=0.85`, `max=1.0`), Steam injection at `0.75` is a good default: above condensation so freshly painted Steam survives, below boil/fire-hot so it remains distinct from Fire.
- Add a serialized/tunable Steam injection temperature if designers may retune it, and sanitize it into `[neutral, max]` rather than letting Steam be authored colder than Water or hotter than Fire.
- Do **not** assume contact-created Steam receives this temperature. Pairwise product matrices create ink but do not write heat. If quench-born Steam must be hot even in cold cells, plan a separate heat-side-effect mechanism.

## Tuning pattern

- When obstacle heat diffusion is visually too subtle, raising thermal diffusion can be the right fix after proving conduction already crosses obstacle cells. In CP8e, `thermalDiffusion` moved from `0.05` to `0.2`.
- Keep heat-only plant ignition as a near-max event if the intended normal spread route is contact Fire x Plant chemistry. In CP8e, `plantIgnitionThreshold` moved to `0.98` while legacy Fire x Plant contact remained active.
- Preserve Ice injection below freezing by stamping/min-temperature semantics; do not solve this by adding Water x Ice contact chemistry unless the user explicitly wants that design.

## Ice formation cooling pattern

- Treat Ice as a one-shot cold source, not as a standing emitter:
  - direct painted/typed Ice stamps the heat layer to min temperature through the injection-temperature hook;
  - grown Ice cools only while `Water -> Ice` conversion occurs;
  - settled Ice with no water left to freeze must not continue pulling heat downward.
- Prefer a transition-local cooling term over adding Ice to `ThermalSource`. In Inkling CP8g, the existing `heatCost` field gained regime-specific semantics:
  - `HOT`: heat budget/cost that caps conversion and consumes heat;
  - `COLD`: one-shot formation cooling scaled by the amount actually converted, not a conversion cap.
- Keep the GPU struct layout stable when possible. Reusing `GpuThermalTransition.heatCost` avoided introducing a new compute-buffer stride/member for the cold side.
- Clamp cold heat updates on both ends immediately in the transition loop: `heat = clamp(heat + conv * heatRelease - conv * heatCost, minTemperature, maxHeat)`. A large freeze cost can otherwise push heat below the floor and affect later transitions in the same dispatch.
- Clamp transition source mass before computing conversion (`conv >= 0`) so an underflowed negative source cannot drain the destination or invert cold `heatCost` into heating. Regression tests should use asymmetric `heatRelease` and `heatCost`; equal values can cancel under a negative-conversion bug and pass vacuously.
- Preserve legacy fixtures when default semantics change. For Inkling, CP8 defaults use nonzero `freezeHeatCost`, while CP7 test fixtures keep `freezeHeatCost = 0` so older kernel-mechanics expectations remain stable.
- Include new default/tuning fields in runtime invalidation signatures. A serialized `freezeHeatCost` knob must be hashed by the thermal input signature or inspector retunes can fail to rebake rules.

## Verification pattern

1. Run a minimal Unity MCP identity probe first after editor reload:
   - `Application.dataPath` must exactly match the target project's `/Assets` path.
   - active scene should be the expected scene.
   - `EditorUtility.scriptCompilationFailed` should be false.
2. Run a narrow source/runtime verifier for the new slice:
   - scene group membership and key serialized values.
   - contact-group slot order and product matrix coefficients.
   - no authored thermal transitions/sources in contact groups.
   - injection-temperature source wiring (`TryGetInjectionTemperature`, queue dispatch, serialized defaults).
   - thermal-default/rule wiring, runtime invalidation signatures, and shader/oracle parity for new heat terms.
   - relevant non-coroutine tests that can be invoked by reflection.
3. For runtime smoke tests that depend on `MonoBehaviour.Start()` / Unity frames, prefer real Unity Test Runner or a relay verifier that drives the player loop. Direct IEnumerator invocation can produce harness artifacts.
4. If a large/reflection-heavy `Unity_RunCommand` verifier fails before compile/execution logs with `UNEXPECTED_ERROR: Object reference not set to an instance of an object` while a minimal identity probe succeeds and Unity console is clean, treat it as a relay/executor harness problem, not a project verdict. Split verification into smaller source probes and Unity Test Runner filtered runs; do not loop on the same oversized command.
5. Then run the broader filtered suite for regression coverage.
6. If MCP initializes and connects but `Unity_RunCommand` and `Unity_GetConsoleLogs` both time out, treat it as editor/relay responsiveness, not a verification result. Save a source-verification artifact, ask/retry after Unity reload, and rerun the same minimal probe before broad verification.

## Claude partial-exit pattern for Unity tuning slices

- If Claude Code hits `error_max_turns` after making a small, plausible Unity diff, do not infer success from the diff alone.
- Inspect targeted status/diff, run cheap checks, then send a narrow same-session continuation for only the missing gaps.
- If the diff appears complete but Claude still produced no `TRIAD_CHECKPOINT`, send a no-tools checkpoint-only prompt. Treat the checkpoint as advisory and still run Hermes-side Unity verification.
- Watch for nonfunctional stale assertion messages/comments after partial exits; fix when cheap, but do not block a verified behavior on a stale test failure-message string.

## Commit/push packaging

- Commit Inkling scene/assets/tests separately from InkTools shader/kernel changes when they live in separate repos.
- Stage exact verified files, including Unity `.meta` files and any new smoke tests.
- Run `git diff --cached --check` before each commit.
- After pushing local-only branches, verify local and `origin/<branch>` SHAs match in each repo.
