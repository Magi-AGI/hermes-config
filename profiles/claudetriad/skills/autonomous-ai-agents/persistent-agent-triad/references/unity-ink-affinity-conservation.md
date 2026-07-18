# Unity ink affinity conservation and runaway feedback lessons

Session context: Inkling ink simulation tuning uncovered a runaway involving fire, water, steam, ice, and plant. The user had carefully balanced product-matrix columns so produced ink was offset by equal consumed ink, yet the play space still filled via a feedback loop. The durable lesson is that the solver's current neighborhood reaction math is not conservative even when each stoichiometric column sums to zero.

## Exact conservation pitfall

`InkInteractions.compute` computes pair products from neighborhood concentration:

```hlsl
adjacency = self * selfWeight + cardinalSum * cardinalWeight + diagonalSum * diagonalWeight;
products = adjacency[a] * adjacency[b];
rawDelta = productMatrix * products * dt * rate;
delta = ClampConsumption(rawDelta, selfInks);
```

`ClampConsumption` limits each negative channel independently against only the current cell's local `selfInks`:

```hlsl
if (rawDelta[i] < 0)
    result[i] = max(rawDelta[i], -available[i]);
```

Therefore a balanced column only stays conservative if the same local quantities both compute the reaction rate and pay the cost. In this solver, neighbors can make `adjacency[a] * adjacency[b]` nonzero while the current cell lacks one or both consumed reactants. The negative terms clamp to zero/available, but positive production remains. The balanced event has been split into independently clipped channel deltas.

Concrete example:

```text
Fire + Ice -> Water: -0.5 Fire +1 Water -0.5 Ice
```

If the current cell has no fire/ice but neighboring cells contribute fire and ice to adjacency, the raw reaction wants `[-0.5R, +1R, -0.5R]`; local clamping changes that to `[0, +1R, 0]`, minting water. Each edge cell around a mixed neighborhood can do this, so the source term grows with the reaction-front perimeter.

## Why equal-proportion matrices still ran away

- Neighborhood weighting in a homogeneous patch is large: `1 + 4 + 4*0.707 ~= 7.828`, so pair products are amplified about `61x` before `dt*rate`.
- Thresholds are tested on adjacency, not just the current cell, so sparse front cells can react from neighboring ink.
- Multiple affinity groups are dispatched sequentially with buffer swaps; products from one group immediately feed later groups.
- Persistent, non-advected plant/ice act as long-lived reactor beds; water/steam/fire cycles refill each other.
- Reaction impulse/advection can spread reactants into fresh cells, increasing the number of edge cells where adjacency-products mint mass.

## Recognize the loop

A problematic loop looked like:

```text
water feeds/preserves plant
plant fuels fire
fire + water -> steam
fire + ice -> water
steam + ice -> water
new water feeds plant again
```

Even if each pairwise product column sums to zero, the neighborhood-product/local-clamp mismatch can add net mass at the edges of this loop.

## Stabilization options

Short-term / authoring:
- Add explicit sink/damping affinity groups over overlapping species. A pure-negative group, such as steam/ice + plant removing plant, cannot mint mass because clamping only limits removal.
- Reduce autocatalytic terms (`Fire+Plant -> Fire`, `Water+Plant -> Plant`), raise thresholds, lower regeneration coefficients, or reduce reaction impulse mixing.
- Add water consumption during plant maturation/growth if water is meant to be a true resource, not just a gate.

Cleaner solver fixes:
- Event-level limiting: compute one reaction extent and scale the entire stoichiometric vector by the limiting locally available reactant before applying any production.
- Use local-only products for conservative reactions, and move mass spatially in a separate conservative diffusion/spread pass.
- Keep neighborhood products only for deliberately non-conservative CA-style effects and make that explicit in asset authoring.

## Event-level limiter implementation notes

A robust event-level limiter for `InkInteractions.compute` should:

1. Extract each pair column with the same convention as the old `mul(_ProductMatrix, products0)` path, e.g. `mul(_ProductMatrix, float4(0,0,1,0))` for pair `0x3`; use `_ProductCol4/_ProductCol5` for pairs `1x3/2x3`.
2. For each pair, compute `eventDelta = coeff * (product * dt * rate)`.
3. Compute one shared `scale` for the whole event from local consumed-channel availability and any production budget; multiply the entire vector by that scale.
4. Draw down a `remaining` local consumption budget across the six events so multiple pairs cannot overconsume the same channel.
5. Do not keep a final independent positive clamp such as `delta = clamp(delta, ..., MAX_PRODUCTION_PER_STEP)`; enforce any cap by scaling the whole event.
6. Be explicit that produced mass is usually not added back to `remaining` within the same dispatch; this avoids same-frame produced-then-consumed chaining and keeps order deterministic.

Important authoring consequence: a negative-only sink column with multiple negative rows becomes a coupled stoichiometric event. If any consumed row is absent locally, the whole event scales down. To remove either PlantSeeded or PlantGrown independently, author separate columns/rows that target only the channel meant to be consumed for that pair.

Unity MCP verification pitfall: dynamic `Unity_RunCommand` code may not be able to reference package C# types such as `Magi.InkTools.Simulation.iparticle` directly, and nested custom structs can trigger relay NREs. For compute-buffer smoke tests, use a raw `float[]` with stride `14 * sizeof(float)` matching `iparticle`'s 14-float layout, set fields by offset, dispatch the compute shader, and read back a `float[]`.

## Reaction impulse / velocity follow-up

If reaction motion is accumulated from the same neighborhood products, apply the same event-level scale to the impulse path. In Inkling ckpt-016, `ApplyLimitedReactionEvent` returns an `appliedScale` per pair (`s01..s23`), and `ReactionPairVec` receives `products * sXX` instead of raw products. This preserves the existing no-`dt` impulse magnitude convention (no `dt^2`, because `_ReactionImpulseDtScale` remains the only impulse dt factor) while zeroing phantom motion for adjacency-only non-events. Caveat: columns with zero concentration coefficients still produce `scale=1`, so deliberately impulse-only columns remain possible/backward-compatible.

Seed/grown sink authoring: with event-level limiting, a negative-only column with both PlantSeeded and PlantGrown negatives is a coupled event and scales to zero if either channel is absent. For independent damping, split the matrix so each pair column consumes only the matching channel, e.g. Steam×PlantSeeded -> `-PlantSeeded`, Steam×PlantGrown -> `-PlantGrown`, Ice×PlantSeeded -> `-PlantSeeded`, Ice×PlantGrown -> `-PlantGrown`.

## Obstacle and heat notes

Ink obstacle masks are generated in the external InkTools sim package (`Obstacles.hlsl`) by comparing each particle field against `_ObstacleThreshold*` and writing obstacle=1.0. `FluidSolver.Step()` clears `ctx.Obstacles` each step before `InkToObstacles`, so stale obstacle persistence is not the issue; mismatch comes from low raw concentration thresholds versus soft visual blending. If obstacle boundaries exceed visible ink, first tune per-ink `InkTypeDef.obstacleThreshold` in Inkling assets before cross-repo code. First-pass values that compiled and were reviewer-approved in ckpt-017: Ice `0.05 -> 0.20`, PlantSeeded/Grown `0.35 -> 0.45`; playtest and dial Ice toward `0.12–0.15` if thin/melting ice releases too early. A cleaner separate release/deadband cutoff spans Inkling + InkTools and should be its own cross-repo checkpoint.

Heat should be a separate scalar simulation layer, not an `iparticle` field, for Inkling/InkTools. The user explicitly raised this architecture question in ckpt-019 and triad consensus switched from the earlier `iparticle` idea to a velocity/pressure-like heat layer: heat is an environmental field that particles react to, while `iparticle` remains pigment/material concentration. The committed staged path now has: CP1 inert heat transport (`ctx.Heat` as `RHalf` ping-pong RT, `AdvectHeat`/`DiffuseHeat`, clear lifecycle/tests), CP2 heat debug visualization via `_Channels2.z` with `.w` reserved and default Combined rendering unchanged, CP3 passive fire heat sources (`AddHeatSources`: reads `_ParticlesRead.fire`, writes only heat, dt-normalized/clamped, serialized thermal tunables; default heat sources enabled because heat is still debug-only), CP4 obstacle-aware no-flux heat transport (`AdvectHeat`/`DiffuseHeat` require `_ObstacleRead`, diffusion treats obstacle neighbors as center, advection uses a bounded 4-sample backtrace guard; Inkling skips heat pass if `ctx.Obstacles` is absent to avoid unbound SRVs), and CP5 local-only thermal phase changes in Inkling (`ThermalInteractions.compute`, default OFF, condense-first from `heat0`/`steam0`, melt/boil with per-threshold running heat budgets, no neighbor sampling). Do NOT alter `iparticle`, `InkTypeId`, brush/player selection, palette loops, stamp routers, or pressure/vorticity ink-mass totals for heat. Next heat checkpoints should reconcile/retire legacy thermal affinity-group reactions after opt-in playtest, then later add buoyancy/updraft/vorticity.

## Analysis workflow for future sessions

1. Decode each affinity group slot order and the six pair columns (`0x1`, `0x2`, `0x3`, `1x2`, `1x3`, `2x3`).
2. For every nonzero column, report both the stoichiometric sum and whether any produced species is also a reactant/catalyst in the broader graph.
3. Check active scene references; saved assets that are not listed in `affinityGroups` do nothing.
4. Inspect whether the reaction path uses neighborhood adjacency or local self concentration.
5. If columns are balanced but behavior still grows, look for independent per-channel clamps/floors and sequential group buffer swaps before blaming the author's coefficients.
