# Inkling CP8k thermal balance + Unity verification lessons

Use this reference for future Inkling/Unity thermal-simulation triad checkpoints where playtest reports say ice never melts, heat does not enter obstacles, or the sim drifts cold.

## Source-level findings to check

When a thermal sim trends toward freezing, audit *all* heat writers and sinks before tuning a single knob:

- transition heat costs/releases (`freezeHeatCost`, `meltHeatCost`, `boilHeatCost`, `condenseHeatRelease`, plant ignition cost);
- continuous heat sources and whether they consume/fade the source ink;
- global ambient relaxation (`thermalDissipationHalfLife`) and half-life math;
- injection-temperature stamping for every ink type, not only Fire/Water/Ice/Steam;
- local package heat transport shaders, especially obstacle gates in both diffusion and advection paths;
- authored obstacle inks (`actsAsObstacle`, advection/diffusion/static settings) vs active scene serialized values.

CP8k-specific root-cause pattern:

- A water→ice→water loop can become a heat ratchet if freezing and melting both consume heat and no transition releases heat.
- `thermalDissipationHalfLife = 1000` is effectively an almost-off thermostat; it cannot counter large per-transition heat sinks on gameplay timescales.
- If Fire fades rapidly and is the only real heat source, the world can cool irreversibly after Fire disappears.
- Obstacle conduction may be fixed while advection still blocks heat into obstacle cells. Check both kernels.
- Non-special inks leaving heat untouched can preserve stale cold/hot patches. For the current Inkling design, all valid non-special inks, including Plant, should stamp neutral; only Fire/Ice/Steam have characteristic non-neutral temperatures.

## Design gates to surface, not guess

If a root-cause fix contradicts earlier tuning direction, stop with a `needs_user` checkpoint rather than silently changing the model. For CP8k-like issues, present choices such as:

1. Reduce `freezeHeatCost` so forming ice chills once but no longer makes water/ice cycling a refrigerator.
2. Add heat releases to physically exothermic transitions (especially condensation and possibly freezing), while checking for boil/condense loops.
3. Add a modest room-temperature relaxation/thermostat distinct from "heat dissipation" toward nothing.
4. For Fire below a hot threshold, choose semantics explicitly: real sink/removal support, Fire→Steam/smoke conversion, or fuel-burn/passive fade only. Do not invent Fire→Water/Steam or sink behavior without approval.

## Unity verification pitfalls from CP8k

- Directly driving `[UnityTest]` enumerators from `Unity_RunCommand` is not equivalent to Unity Test Runner. `yield return null` does not automatically run component `Start()` unless the real player loop/TestRunner owns the coroutine. If a smoke test fails with `SimDriver.ctx is null — Start() did not run?`, classify it as harness-invalid until reproduced through a proper runner or a manual verifier that explicitly invokes initialization.
- TestRunner callbacks can hang or fail to write a result file; record that as an inconclusive verification path and fall back to a narrower manual/source verifier rather than waiting forever.
- Dynamic `Unity_RunCommand` assemblies may not reference all project/package assemblies (`Magi.UnityTools`, package namespaces). For ad-hoc verifiers, avoid compile-time references to package-only types where possible: use reflection for fields/properties such as `ctx.Heat.Read`, and use known ink channel ids only after reading the enum source.
- Do not let stale console errors from a previous failed harness contaminate the interpretation of the current run. Query/clear or timestamp console logs when possible, and distinguish project errors from harness errors.
- A useful fallback verifier can still prove source/kernel facts: compile success, no script compilation failure, exact source substrings, CPU oracle methods, direct compute-kernel tests, and focused runtime methods that do not require player-loop lifecycle.

## Reviewer packet focus

Ask reviewers to challenge:

- whether heat transport semantics now apply to both ink obstacles and geometry walls, and whether the obstacle mask can distinguish those cases;
- whether energy sinks/releases are balanced enough to avoid a cold ratchet;
- whether non-special injection truly stamps neutral on both batched and fallback paths;
- whether tests are composition smokes or only direct kernel/source checks;
- whether any reviewer lane failed by quota/timeout/harness, which remains `no_verdict`, not approval.

## Sink/removal sentinel lessons from CP8k closure

When adding a "remove this ink" transition, keep three concerns separate:

- **Data definition must be exact.** If `-1` is the documented sink sentinel, baker validation and helper predicates such as `IsSink()` should treat **only** `-1` as sink. Other negatives (`-2`, `int.MinValue`, stale serialized values) should hard-error, not silently delete ink.
- **Executor guards may stay defensive.** CPU/GPU execution loops can still use broad guards such as `if (toField >= 0)` before crediting a destination. That is a safety guard on already-baked data, not the semantic definition of a sink.
- **Editor UI must author and preview the sentinel honestly.** A custom inspector destination popup needs a distinct `Sink/remove` option, and any matrix/preview view must not clamp sink or invalid destinations into slot 0. Render sinks outside the from/to grid; render invalid destinations as invalid/error, not as a normal conversion.

Tests should pin all three layers: `-1` bakes/removes, other negatives hard-error and are not `IsSink`, CPU/GPU sink behavior removes without byproducts, and editor-source/assertion tests prove the inspector exposes and previews Sink distinctly. If a reviewer finds an editor-authoring gap after runtime tests pass, treat it as blocking: data features that cannot be authored or are mispreviewed are not complete.

## Verification artifact lifecycle pitfalls

If a Unity relay wrapper hangs after a previously successful run, do not assume the saved JSON/result file belongs to the current attempt. Check modification time and whether the current wrapper has actually written a new result. If the wrapper outlives its useful timeout, stop it and switch to a smaller verifier rather than reporting a stale PASS. Record the distinction between "last confirmed green run" and "latest code after follow-up not yet verified" in the user-facing status.

## CP8l heat/ice/plant tuning lessons

When playtest says heat effects are visible but too slight, ice needs a constant fire stream, and plant smolders without catching, check for **unit/order defects before knob inflation**:

- Heat transport kernels must be dt-normalized. A per-frame `lerp(center, avg, diffusion)` can dominate every other per-second heat term, smear hot spots faster than fire emits heat, and make the whole thermal model frame-rate dependent. Prefer a per-second conduction rate converted with `1 - exp(-rate * dt)`.
- If solids should carry heat better than fluid, model that as a separate solid/obstacle conduction rate rather than a larger global Fire source. In Inkling CP8l the obstacle mask became a conductivity selector for `DiffuseHeat`: open fluid uses the fluid rate; solid/obstacle cells use a higher solid rate. State the limitation if the mask conflates ink solids and geometry walls.
- Plant/fire thresholds must be ordered against reachable neighbor equilibria, not intuition. A plant cell beside one max-heat fire cell and three neutral neighbors converges to `(1.0 + 0.5*3)/4 = 0.625`; ignition above that is unreachable by conduction, and a cold-fire sink above that extinguishes flame fronts before they establish.
- After changing thermal costs, refresh test invariants to the model’s real safety property. For freeze/thaw, `freezeHeatCost < meltHeatCost` is not inherently meaningful when both legs are heat sinks; a better invariant is bounded round-trip heat cost plus melt cost low enough that deposited heat buys visible ice removal.
- Keep all three default surfaces aligned: `SimulationContext` defaults, `SimDriver` serialized field initializers/tooltips, and active scene YAML. A scene value can mask stale C# defaults, and a newly added scene YAML key is inert if `SimDriver` has no field/sync path for it.
- Beware long tooltip edits in C#: raw blank lines inside normal string literals produce `CS1010 Newline in constant`. Use concatenated strings with explicit `\n\n` instead.
- For verifier scripts, avoid brittle exact source substrings for numeric expectations when the repo uses equivalent spellings (`0.667f` vs `2f / 3f`, parameter names in signatures, etc.). Prefer semantic source checks or invoke the actual NUnit method when the Unity relay is healthy.
