# Inkling fluid/thermal simulation tuning (CP8/CP9 arc)

Consolidated from the Inkling CP8aa-CP9d checkpoint series. Use this whenever tuning Inkling's
heat/ink fluid simulation (Fire/Water/Ice/Steam/Plant) through serialized assets, scene
components, compute shaders, and live Unity MCP checks. For the general Unity MCP/relay/
TestRunner verification mechanics referenced throughout (probe shape, callback failure modes,
harness construction), see `references/unity-mcp-relay-verification-and-testrunner-patterns.md`.

## Design philosophy: one-shot injection vs continuous source

A recurring root-cause pattern across this whole arc: an ink's persistence/phase should be
**heat-driven**, not an independent visual fade.

- Formation (freeze/condense/ignite) should be a **one-shot event** that stamps or consumes heat
  once, not a continuous source/sink. Painted Ice stamps min/cold temperature at injection;
  Water→Ice removes heat once via `freezeHeatCost` scaled by the converted amount; Steam is
  injected hot; existing Ice/Water do not keep radiating cold/heat every frame.
- Post-formation loss/gain should be thermally driven: conduction/diffusion raises or lowers the
  cell's heat; a transition (melt/condense) consumes/produces mass only when local heat crosses
  the threshold, capped by the available heat budget (`excess / heatCost`).
- Remove independent non-thermal intensity changes for a "should be heat-driven" channel: passive
  dissipation/half-life near-persistent or disabled, viscosity/diffusion zero (so ink doesn't blur
  or lose obstacle footprint without heat), advection zero unless the design wants the solid to
  move with fluid.
- Contact chemistry is a **separate system** from thermal phase change. `ThermalInteractions` is
  local, single-source, heat-thresholded (`from -> to` in the same cell) and cannot mint mass; it
  has no pairwise adjacency. `AffinityGroup.productMatrix` is the pairwise/contact path (two
  reactants, event-limited by local availability) — e.g. `Fire + Water -> Steam` even when local
  temperature is below the boil threshold is contact chemistry, not a thermal transition.
  - A product matrix can only produce inks that are in that group's four slots. If the live groups
    are `[Fire, Water, PlantSeeded, PlantGrown]` and `[Steam, Ice, PlantSeeded, PlantGrown]`,
    neither can express `Fire + Water -> Steam`. Create a new clearly named group (e.g.
    `ContactReactionsGroup` with slots `[Fire, Water, Steam, Ice]`) rather than resurrecting a
    retired legacy group that also carries unwanted adjacency melt/freeze rules.
  - First-slice authoring: Fire×Water column Fire `-0.5`, Water `-0.5`, Steam `+1.0`, Ice `0`;
    other columns zero; reaction impulse matrix zero initially (prove chemistry before motion);
    thermal transitions/sources empty in the contact group so global defaults aren't replaced.
- **Fire+Water quench must also touch heat, or the fix is fake.** A concentration reaction (Fire+
  Water→Steam) can remove mass while leaving the heat layer untouched — Water depletes, Plant
  stays hot and keeps re-igniting, surviving Fire never drops below the cold-fire sink threshold.
  Debug by reproducing the actual player setup (burning Plant + Fire + sustained/sweeping Water at
  a spreading front, real pass order), then check whether the reaction pass actually reads/writes
  `_HeatRead`/`_HeatWrite` — a pass that only swaps particle buffers cannot cool the cell no matter
  how much mass it removes. Fix physics-first: remove heat in proportion to the actual
  conservation-limited quench output (e.g. Steam produced by the pair column, not raw
  adjacency/product), clamp to bounds (cooling only removes energy, never mints it), and scope the
  cooling host-side to the authored quench group (not by asset name) while the shader stays
  defensive (zero/non-quench columns cool zero even if the uniform is accidentally nonzero). Bind
  every declared compute resource (`_HeatRead`/`_HeatWrite`) on every dispatch of that kernel, even
  when the cooling coefficient is 0 — Unity validates declared resources at dispatch time, and a
  uniform branch is not a substitute for binding. Direct GPU test helpers must set flags like
  `_EnableBlackBodyClearing`/`_AccumulateReactionImpulse` explicitly rather than inheriting sticky
  ComputeShader uniform state from a prior test.
- If heat-only tuning needs a probe channel that isn't real ink/mass (e.g. lowering Ice-adjacent
  temperature without seeding Ice, to isolate Water→Ice as a thermal rule), don't add a real 11th
  particle channel to a fixed-layout struct. Use a selection index one past the real enum (e.g.
  `ColdSourceInkIndex = (int)InkTypeId.Count`) routed to a heat-only queue carrying only a target
  temperature, no ink index. Load-bearing checks: intercept the probe **before** any
  `Mathf.Clamp(index, 0, Count-1)` guard (otherwise it silently clamps into a real channel and
  paints that ink); make the queue type structurally unable to express mass writes; let it bypass
  density/color guards if it must work while those buffers are disabled; suppress force injection
  so cooling doesn't also stir/confound the experiment; add a negative mass regression proving all
  real channels are unchanged after the probe cools a cell; audit every UI/brush/gizmo/test surface
  that clamps to the real channel range so a stale clamp doesn't make the probe indistinguishable
  from the real material.

## Threshold/mask decoupling and buffer safety

Recurring bug class: one threshold or mask is reused for two different physical concepts.

- **Verify the relationship, not just the literal threshold value.** If a behavior gates on
  `concentration >= threshold`, check the threshold against the actual authored input strength
  (e.g. brush `densityAmount`), not in isolation. CP8n: brush `densityAmount = 0.3` vs
  `Ice.asset obstacleThreshold = 0.5` (`p.ice >= _ObstacleThresholdIce`) meant a normal full-
  strength stroke never classified as obstacle/solid, so `thermalDiffusionSolid` tuning was inert
  for the normal playtest path. Fix: lower the threshold to something reachable (`0.15`), *then*
  tune the conduction rate.
- **Do not conflate flow obstacle with thermal-solid classification** if lowering one threshold to
  fix heat breaks gameplay passability elsewhere. CP8o: Lake rejected lowering
  `Ice.asset obstacleThreshold` because it also made thin ice a velocity obstacle. Fix: keep the
  flow-obstacle threshold high (`obstacleThreshold = 0.5`) and add a **separate**, lower
  thermal-solid threshold (`thermalSolidThresholdIce = 0.1`) so a normal brush stroke conducts at
  the solid rate without blocking fluid motion. The invariant to verify is relational:
  `thermalSolidThresholdIce <= densityAmount < obstacleThreshold` (e.g. `0.1 <= 0.3 < 0.5`).
  Upload the new threshold to the shader separately from the obstacle threshold; select solid
  conduction from either the thermal-ice predicate (`p.ice >= _ThermalSolidThresholdIce`) or the
  existing geometry/obstacle mask.
- **Buffer/uniform safety is a separate hazard from the threshold logic being correct.** If
  `DiffuseHeat` reads `_ParticlesRead[pidx].ice` whenever `_ThermalSolidThresholdIce > 0`, every
  dispatch path must make that read safe, because compute uniforms/buffers persist across
  dispatches/tests: when a valid particle buffer exists, bind `_ParticlesRead` and upload the live
  threshold immediately before dispatch; when no particle buffer exists, upload the threshold as
  `0` immediately before dispatch so the shader's own guard prevents any particle read and it falls
  back to geometry-mask-only conductivity. Direct test helpers dispatching `DiffuseHeat` must
  always set the threshold and always bind a seeded/zero particle buffer (never rely on defaults or
  test order) — this closes the stale-uniform/unbound-buffer bug class that source review and
  editor-log smoke checks miss.
- **Thin-wall seeding pitfall for harnesses.** Do not build a "thin/normal" ink wall by repeatedly
  calling public density injection — Inkling injection is additive
  (`_DensityAmount * falloff` per pass via `BatchedInjection.compute`), so several passes at brush
  density `0.3` can silently exceed `0.5` and turn the wall into an obstacle, invalidating a test
  meant to exercise `0.1 <= 0.3 < 0.5`. Seed raw buffers directly instead: reset the sim; write a
  controlled raw concentration to **both** particle ping-pong buffers (seeding only the current
  read side can disappear after the next solver swap); initialize heat on both heat ping-pong
  targets (cold/min in the wall, neutral ambient elsewhere); clear velocity/pressure/
  divergence/obstacle (and any pre-boundary thermal-velocity snapshot, see below) state; refresh
  display; then step. Report the seeded concentration and max obstacle coverage over the *whole*
  series, since obstacle masks can be rebuilt mid-run and a baseline-only read can look falsely
  clean.
- Asset-only obstacle-threshold tuning is a data change, not a code change, but still needs care:
  read the individual `InkTypeDef` assets (`PlantSeeded.asset`, `PlantGrown.asset`, `Ice.asset`),
  not the affinity group asset (which holds reaction matrices, not per-ink thresholds). Direction:
  **raising** `obstacleThreshold` requires denser ink before it blocks velocity, so it shrinks the
  obstacle region inward toward denser ink; lowering it expands the obstacle/fringe outward.
  CP8t moved Plant `0.45 -> 0.5` (both Seeded and Grown, since both had `actsAsObstacle: 1`); CP8u
  moved it again to `0.6` after Lake said the edge was still too broad; Ice stayed at `0.5`. Source
  verification never proves the *visual* border looks right — that needs an actual playtest with
  the obstacle/velocity debug view.

## Freeze / melt / condense / boil boundary tuning

- **Don't leave a shipped dead band where a "cold phase" ink can sit above freezing but below
  melt.** CP8j: old shipped `freezeThreshold = 0.15`, `meltThreshold = 0.35` let ice sit at heat
  `0.2` indefinitely even though it was above the freezing point. Fix: make melt boundary equal to
  freeze boundary (`freezeThreshold = meltThreshold = 0.15`). With the kernel's gate semantics
  (cold transitions skip at `heat >= threshold`; hot transitions use positive excess
  `heat - threshold`, so exactly-at-boundary melt conversion is zero) this is stable, not churny —
  at `heat == threshold` neither fires. Don't reopen this gap later; if room-temperature ice melts
  too fast/slow, tune `meltRate`/`meltHeatCost` instead.
- **Ice intensity should correspond to temperature, not fade independently.** CP8i: keep formation
  cold as a one-shot event; make post-formation loss thermally driven (diffusion raises the cell's
  heat; melt converts ice→water only past threshold, capped by heat budget, and pays latent heat
  `heat -= converted * heatCost`); remove non-thermal ice loss (passive dissipation near-zero,
  viscosity/diffusion zero, advection zero for solid ice). Verify with composed kernel/runtime
  tests (dispatch the real diffusion kernel with hot neighbors and a cold obstacle-ice center,
  verify heat reaches the ice cell even inside the obstacle mask if the model says conduction
  ignores obstacles, then dispatch the real melt pass and assert ice↓/water↑ by the same amount,
  heat↓ by latent cost, and heat lands near threshold when the budget is spent) plus a negative
  test (no heat in → cold ice unchanged).
- **Gentle condensation is a rate-tuning problem, not a threshold problem** when the user's
  complaint is about *feel*, not a missing transition. CP8h: kept `condenseThreshold = 0.65`,
  tuned `condenseRate` down (shipped CP8 default `0.15f`; legacy CP7 fixture default stays `1f` so
  old kernel tests keep their numbers). The real rate-limited transition formula was
  `float conv = min(from, from * t.rate * dt);` — verify against the actual shader text, not a
  remembered formula. Use exact-value tests (`water ~= 0.15`, `steam ~= 0.85`, conservation), not
  `> 0`/`< 1`, since a loose test passes both gentle condensation and old full collapse. Isolate
  cross-cascade behavior (`freezeRate = 0` when testing condensation alone, otherwise newly
  condensed water may freeze in the same cold pass).
- **Ice formation cascade vs directly-painted Ice are different problems.** CP8u: slowing
  Water→Ice cascade (`freezeRate: 1 -> 0.4`, `freezeHeatCost: 0.2 -> 0.1`, halving the
  self-reinforcing chill) does not fix a complaint about directly-painted Ice being unstampable.
  Painted Ice stamps `SanitizedMinTemperature` (0.0); with `neutralTemperature = 0.5` and
  `thermalDissipationHalfLife = 60`, an isolated painted-Ice cell takes ~31s to reach
  `meltThreshold = 0.15`, further throttled by `excess / meltHeatCost` near threshold. If the
  complaint is about painted Ice specifically, present a design gate rather than silently changing
  the model: leave painted Ice at absolute zero (maximally cold, very persistent) vs add an
  `iceInjectionTemperature`-style knob to raise painted-Ice injection to ~0.10 (still below
  `freezeThreshold = 0.15`) to reduce the isolated thaw floor while keeping Ice a genuine cold
  source. Playtest the formation-pass fix first, then decide. Also: don't say obstacle Ice simply
  "blocks warm advection" post-CP8q — `VelocityThermal`/solid permeability means heat *can* cross
  obstacle Ice; verify current source before repeating an older explanation.
- **Root-cause a "world drifts cold" complaint by auditing every heat writer/sink, not one knob.**
  CP8k: check transition heat costs/releases (`freezeHeatCost`, `meltHeatCost`, `boilHeatCost`,
  `condenseHeatRelease`, plant ignition cost); whether continuous sources fade/consume their
  source ink; global ambient relaxation (`thermalDissipationHalfLife` — `1000` is effectively an
  off thermostat, useless against large per-transition sinks); injection-temperature stamping for
  *every* ink type (non-special inks like Plant should stamp neutral; only Fire/Ice/Steam are
  non-neutral); obstacle gates in both diffusion and advection kernels vs active scene serialized
  values. Root cause found: a water→ice→water loop becomes a heat ratchet if freezing and melting
  both consume heat and nothing releases heat; if a contradicting root-cause fix would reverse
  earlier tuning direction, stop with a `needs_user` checkpoint (e.g.: reduce `freezeHeatCost` so
  ice-forming chills once but doesn't make the cycle a refrigerator; add heat release to physically
  exothermic transitions like condensation/possibly freezing while checking for boil/condense
  loops; add a modest room-temperature relaxation distinct from ambient dissipation; for
  below-hot-threshold Fire, choose explicitly between real sink/removal, Fire→Steam/smoke
  conversion, or fuel-burn/passive fade — don't invent new sink behavior without approval).
- **Sink/removal sentinel discipline (CP8k closure):** if `-1` is the documented "remove this ink"
  sentinel, baker validation and `IsSink()`-style predicates must treat **only** `-1` as sink —
  other negatives (`-2`, `int.MinValue`, stale serialized values) should hard-error, not silently
  delete ink. CPU/GPU execution loops may keep defensive broad guards (`if (toField >= 0)`) as a
  safety net on already-baked data — that's not the semantic definition of sink. Editor UI must
  author/preview the sentinel honestly: a distinct `Sink/remove` option in destination pickers,
  rendered outside the from/to grid; invalid destinations rendered as invalid, never clamped into
  slot 0. Test all three layers; an editor-authoring gap found after runtime tests pass is still
  blocking.
- **Unit/order defects can masquerade as "needs more tuning."** CP8l: before inflating knobs when
  heat effects feel slight/inconsistent, check dt-normalization. A per-frame
  `lerp(center, avg, diffusion)` heat kernel can dominate every per-second term and become
  frame-rate dependent; prefer a per-second rate converted via `1 - exp(-rate * dt)`. Model
  solid-vs-fluid conduction as a distinct rate selected by the obstacle mask (open fluid = fluid
  rate; solid/obstacle = higher solid rate), disclosing that the mask may conflate ink solids and
  geometry walls. Order Plant/Fire ignition thresholds against reachable neighbor equilibria, not
  intuition (a plant cell beside one max-heat fire cell + 3 neutral neighbors converges to
  `(1.0 + 0.5*3)/4 = 0.625`; a threshold above that is unreachable by conduction alone). After
  changing thermal costs, re-derive test invariants from the model's real safety property, not a
  cosmetic inequality (`freezeHeatCost < meltHeatCost` is not inherently meaningful when both legs
  are sinks — a better invariant is bounded round-trip heat cost plus a melt cost low enough that
  deposited heat buys visible ice removal). Beware long C# tooltip string literals with raw blank
  lines — they produce `CS1010 Newline in constant`; use concatenated strings with explicit `\n\n`.

## Obstacle conduction vs advection

- **Conduction is the mechanism by which heat enters ice/solids; advection is not, once obstacles
  zero velocity.** CP8m: `ApplyObstacles` zeroes velocity inside obstacle cells, so even if
  `AdvectHeat` doesn't read the obstacle mask, a live ice cell backtraces with zero velocity and
  samples its own heat — advection cannot be described as "delivering heat into" a zero-velocity
  solid. Encode the invariant in both the shader and the dispatch guard so it can't silently do
  nothing without a compile/runtime error:
  ```hlsl
  solidRate = max(_ThermalDiffusionSolid, _ThermalDiffusion)
  rate = IsObstacle(cell) ? solidRate : _ThermalDiffusion
  ```
  ```csharp
  if (ctx.FluidKernelDiffuseHeat >= 0 &&
      (ctx.ThermalDiffusion > 0f || ctx.ThermalDiffusionSolid > 0f))
  { ... Dispatch DiffuseHeat ... }
  ```
  A hybrid-build skew is a real trap here: Unity can keep running the last successfully compiled
  C# assembly while shaders/assets reimport, so a new uniform upload can be silently absent while
  HLSL reads its unset default (`0`), making solids look like perfect insulators even though the
  "fix" compiled in isolation. Before continuing to tune knobs after a compile-error checkpoint,
  verify a fresh compile through the project-pinned relay (see the general Unity verification
  reference) and log: `Application.dataPath` matches target, active scene,
  `scriptCompilationFailed == false`, console errors zero, compute shader/kernels load, and every
  new uniform/scene/asset/shader-fallback pin is present.
- **Obstacle-strength Ice should still receive advected/transferred heat so exposed Ice can
  melt** (CP8q) — Lake's later correction overrode the earlier "solid means heat cannot advect"
  framing. If the obstacle boundary pass (`ApplyObstacleBoundary`) has already zeroed solid
  velocity and clipped adjacent inward flow, borrowing neighbor velocity inside the solid is a
  no-op — there's no useful face velocity left to borrow. Fix: snapshot velocity **before**
  boundary clipping and bind that pre-boundary snapshot to heat advection specifically, while mass/
  momentum continue using the clipped field. The snapshot must be cleared in solver
  reset/`ClearAll` and in every scenario-seeding path (especially since it's a single RT outside
  the normal ping-pong pairs) or first-step metrics inherit stale flow. Do not lower
  `Ice.obstacleThreshold` or make Ice non-obstacle as a shortcut when the actual task is
  "obstacle-strength Ice should melt."
- **A static sustained-contact kernel test proves the melt mechanism but not the runtime bug.**
  CP8q: a direct `DiffuseHeat -> ThermalInteractions` unit pinning a hot neighbor beside an
  obstacle-strength Ice cell can prove `heat > meltThreshold` → ice↓/water↑/conserved, but it does
  **not** reproduce a runtime "Fire never melts obstacle Ice" bug if it skips Fire particles/
  sources, obstacle rebuild, velocity clipping, advection, and emitter/contact behavior. Build the
  actual composition or an equivalent scenario harness instead: obstacle-strength Ice
  (`ice >= 0.5`, ideally `1.0`) verified as obstacle after a real rebuild/step; a continuous
  directional Fire emitter using the real injection/force path; `StepSimulation` so rebuild,
  clipping, advection, diffusion, sources, and thermal interactions all run; raw regional metrics
  for face/front/beyond (Fire, heat avg/max, Ice, Water, obstacle coverage, velocity/velAvgX); and
  assertions that localize *where* it fails (contact reaches face → heat enters ice → ice
  decreases → water increases → conservation/refreeze). Name every test honestly (HLSL kernel
  behavior vs C# source-ordering guard vs full `SimDriver` composition) — a test whose comment
  claims "ice mass" but only asserts heat is a blocker, not a nitpick. Isolate the fire-facing
  source in permeability-style tests: a tiny grid can pass by borrowing velocity from downstream/
  unrelated neighbors unless those are explicitly zeroed and asserted.

## Reaction impulse and fire-spread tuning

- **Conversion (product matrix) and motion (reaction impulse matrix) are independent knobs** —
  if user feedback names "velocity/impulse is too strong," tune only
  `reactionImpulseMatrix`/`reactionImpulseMax`/`reactionImpulseStrength`, leave the product matrix
  alone, and say so explicitly (don't claim the change is "physically neutral" — the HLSL
  multiplies raw pair product by conservation scale before the impulse coefficient, so halving
  conversion doesn't proportionally halve motion in non-limited cases).
- **Cap math must use the shader's actual neighborhood-weighted product, not single-cell
  concentration.** CP8x: even with every channel in `0..1`, a pair product built from
  self/cardinal/diagonal weighted adjacency can push `prod/(1+prod)` toward `1` on dense fronts.
  With `curlBias=1`, `expansionBias=0.35`, `strength=40`, `coef=0.15`: direction magnitude bound
  `sqrt(1+0.35^2) ≈ 1.06`; single saturated pair `0.15*40*1.06 ≈ 6.4` (below `reactionImpulseMax=8`);
  two aligned pairs (e.g. PlantSeeded + PlantGrown dense at one front) `≈ 12.7`, clipped to `8`.
  Frame hitch/`dtScale` spikes can also drive the cap path. Verify all other active affinity groups
  remain impulse-zero before claiming a cap is "effectively Fire×Plant-only." Before playtest,
  confirm the *open* Unity scene actually holds the new serialized values — disk can update while
  an already-open scene keeps stale values; reload if clean, ask before reloading if dirty.
- **Fire×Plant slot mapping example** (OrganicGroup slots: 0=Fire, 1=Water, 2=PlantSeeded,
  3=PlantGrown): Fire×PlantSeeded column `0×2` (`e01` production, `e21` consumption);
  Fire×PlantGrown column `0×3` (`e02` production, `e32` consumption). When slowing burn, halve
  production and consumption together, e.g. `e01: 0.025->0.0125, e21: -0.025->-0.0125`,
  `e02: 0.02->0.01, e32: -0.02->-0.01`. This is a different lever than heat-driven
  `plantIgnitionRate` (a separate SimDriver thermal path) — don't conflate the two unless the user
  explicitly says heat-only ignition is too fast.
- **Authoring caps vs runtime caps are four separate layers**: inspector `[Range(...)]`,
  lower-bound-only `[Min(0f)]`, runtime shader/C# clamps, and downstream solver effects (projection,
  velocity dissipation, advection stability, storage precision). A large reaction coefficient
  (`300000`) can saturate the upstream term while a separate `reactionImpulseMax` caps the final
  per-cell impulse — raising the coefficient further can be a no-op until the max clamp is raised
  too. Prefer staged fire modeling over raw velocity impulse when more "fire-like" behavior is
  wanted: reactions deposit a scalar heat/energy field → heat drives buoyancy/updraft → heat
  gradients/reaction fronts feed curl/vorticity/turbulence → optional controlled divergence only if
  expansion/blast is an explicit design goal. Raw pressure injection into an incompressible
  projection solver is often inert (projection removes divergence pre/post injection); curl/
  tangential energy survives projection better than outward expansion.

## Harness design for gameplay-realistic proof

- **Build a runtime-style harness, not only unit tests, when the complaint is "the behavior isn't
  coming through."** For Fire-vs-Ice this means: a continuous Fire emitter, a stored directional
  force/impulse toward a controlled Ice formation, screenshots/display captures, and metrics JSON
  over time. Sample raw regions (Fire/Ice/Water/Steam density, heat in front/beyond/ambient,
  obstacle coverage, velocity/flow), not just visuals — velocity PNGs are not enough; include
  numeric regional flow metrics (`velAvgX` etc.) to distinguish "fire never got moving" from "fire
  moved but was stopped." Include both the forced scenario and a long ambient-thaw subscenario so
  results can distinguish: fire never reaches ice / heat reaches the front but drains before
  entering / heat enters but melt+refreeze cancels visible retreat / ambient heat melts cold ice
  over long timeframes.
- **Obstacle contamination pitfall:** a test lane can accidentally cross built-in static geometry
  (e.g. a center obstacle band at UV `[0.4,0.6]`×`[0.4,0.6]`), conflating geometry blockage with
  ink-material behavior. Verify the lane avoids known static geometry with margin, or explicitly
  disable static obstacles and report static vs ink-generated coverage separately; add a source
  guard that parses lane constants and asserts the path is clear.
- **Right-mouse continuous emitter UX pattern** (CP8p): separate input mapping
  (`BrushInputController`: RMB drag → UV + lifecycle) from emitter ownership
  (`DirectionalEmitterController`: persistent emitters, `ISimulationWriter`). Empty-space RMB drag
  creates an emitter at drag start with force stored along drag direction; each frame every emitter
  injects density + force ("left mouse, but continuous"); if a drag segment crosses an existing
  emitter, removal wins (use distance-to-segment, not just endpoint proximity, so fast drags still
  delete emitters they pass over); zero-length RMB clicks create nothing.
- **Selected-ink emitters (CP8s):** when extending an input affordance that mirrors an existing
  brush path, source the new emitter/stamp ink from the same property the brush uses
  (`SimDriver.CurrentInkType`), snapshot it onto the persistent object at creation (so mixed scenes
  survive later selection changes), and make the ink parameter **required** on lower-level creation
  APIs (not optional-with-Fire-default) so call sites/tests must update rather than silently
  regressing. Keep deletion/removal ink-agnostic; color gizmos from the object's stored ink.
- **Verification/reviewer-packet hygiene for new harness files:** `git diff` omits new
  untracked `.cs`/`.meta` files — package full contents or `git diff --no-index /dev/null <file>`
  explicitly for reviewers. Pair every new `.cs` with its `.meta`; missing/orphaned meta files are
  commit blockers. Never claim playtest readiness until the actual scenario has run and its
  screenshots/metrics were inspected; a compile-clean or source-only pass is not runtime proof.

## Default-surface alignment (recurring checklist)

Nearly every checkpoint above depends on this: a Unity tuning knob has (at minimum) five places it
can live, and any one of them can silently shadow another —
1. code default / default struct (e.g. `ThermalDefaults.Cp8Defaults` / `ThermalRuleBaker.Cp8Defaults`),
2. runtime context (`SimulationContext`),
3. inspector `[SerializeField]` initializer on `SimDriver`,
4. active scene YAML (`Main.unity`) if the playtest scene has an override,
5. tests that pin either the shipped or legacy (`Cp7Defaults`) values.

Verify all five agree before claiming a knob is "tuned," and keep legacy fixture defaults
(`Cp7Defaults`) intentionally separate from CP8+ shipped defaults so old kernel tests keep their
numbers. A stale test is common after a default changes: CP8ad found tests still expecting
`meltHeatCost=0.15` behavior after the default moved to `0.10` (re-derive from the heat budget:
heat `0.2`, threshold `0.15`, cost `0.10` → excess `0.05/0.10 = 0.5` melt, not the old `0.333`).
CP9's first real TestRunner pass similarly found `Cp8DefaultFreeze_ChillsWhenIceForms` still
expecting heat to clamp to `0.0` after CP8u slowed freeze (`freezeRate=0.4, freezeHeatCost=0.1`);
live EditMode showed `0.0599999987`, which re-derives exactly from `0.1 - (0.4*0.1) = 0.06` — the
fix was a test-only expectation update, not a production regression. Don't accept "test-dependency
scan clean" from a writer without spot-checking named default suites; ask reviewers to challenge
stale expected values/comments specifically whenever a tuning constant changes.

## `iparticle`/`ifloat` particle layout decision (CP9d)

Lake flagged that the canonical `iparticle` struct used raw `float` fields where the codebase's
`ifloat` alias (`= Unity.Mathematics.half`) seemed intended. Audit before "fixing" this — in this
case the raw floats were a load-bearing layout decision, not drift:

- `SimulationResources` forces float stride for all platforms to avoid half/float promotion
  mismatch; `GpuPromotesHalf = true` plus `Marshal.SizeOf<iparticle>()` made the particle buffer
  56 bytes; `FluidSolver`/`SimulationDisplay` float mirror structs are readback/zero-fill paths for
  that exact 56-byte layout.
- Switching `iparticle` fields to `ifloat`/half would shrink the C# struct to 28 bytes while
  shaders may or may not promote half fields in `StructuredBuffer<iparticle>` depending on GPU
  backend — DX11/FXC-style promotion passing does not prove DX12/Metal/Vulkan correctness; silent
  particle-channel corruption is possible if shader-side stride diverges from the CPU buffer
  stride.

Decision options to surface to the user rather than forcing a choice: (1) document float + add
layout guards (`Marshal.SizeOf<iparticle>() == 56` / `GpuParticleStride == 56`); (2) source-
consistency-only rename so `ifloat` doesn't ambiguously mean two sizes in different contexts;
(3) true half storage — a real multi-platform migration requiring stride/layout selection, shader
include cleanup, mirror rework, and DX11+DX12+mobile-representative validation before landing, not
a one-off editor PlayMode run; (4) pause and move to other queued work. If pursuing true half
storage, audit every shader that includes `iparticle.cs` for consistent type resolution, and keep
unrelated residual PlayMode failures (capture/gesture/optical-flow) in a separately queued
checkpoint so the layout decision stays bisectable.

## Reviewer-packet focus prompts for this domain

Ask reviewers to check: whether C# defaults, scene serialized values, and asset values all match
the intended playtest; whether an observed numeric cap is authoring-only or a real runtime clamp;
whether high values saturate/violate CFL-advection stability; whether a classification threshold is
reachable from the active scene/brush/stamp values and whether changing it has non-target side
effects (e.g. altered obstacle/velocity behavior); whether a field-only diagnostic probe can
accidentally become a real material write through a stale clamp/UI/test assumption; and whether the
next fire/heat model should stay an impulse, move to heat/buoyancy/curl, or intentionally introduce
controlled divergence.
