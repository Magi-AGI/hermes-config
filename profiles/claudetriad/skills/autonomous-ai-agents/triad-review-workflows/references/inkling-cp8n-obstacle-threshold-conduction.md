# Inkling CP8n obstacle-threshold / solid-conduction lesson

Use this reference when tuning Inkling heat, ice, plant, or obstacle-driven fluid behavior.

## Durable lesson

When a behavior depends on a mask or classification threshold, verify the **relationship** between authored threshold and normal authored input strength, not just the literal threshold value.

CP8n example:

- Active brush density: `densityAmount: 0.3`.
- Old ice solid/obstacle threshold: `Ice.asset obstacleThreshold: 0.5`.
- Obstacle generation used `p.ice >= _ObstacleThresholdIce`.
- Result: a normal full-strength ice stroke did not classify as an obstacle/solid cell.
- Consequence: the heat shader’s solid-conduction path was unreachable for ordinary painted ice, so increasing `thermalDiffusionSolid` was inert for the normal playtest path.
- Fix: lower `Ice.asset obstacleThreshold` to a value reachable by a normal brush stroke (`0.15` in CP8n), then tune `thermalDiffusionSolid`.

## Verification pattern

For future Inkling simulation tuning, verify all of these before claiming a tuning knob is live:

1. The active scene value that creates the stimulus, e.g. `densityAmount`.
2. The asset/classification threshold, e.g. `Ice.asset obstacleThreshold`.
3. The kernel predicate that consumes them, e.g. `p.ice >= _ObstacleThresholdIce`.
4. The runtime upload path from asset/scene/defaults to shader uniforms.
5. The dispatch guard: it must not skip the kernel in the configuration being tested.
6. A relationship assertion/test such as `obstacleThreshold <= densityAmount`, rather than pinning only a brittle literal.

## Review caveats

- Say “unreachable for a normal single stroke at current density,” not absolute “never executes”: repeated strokes or overlapping stamps may accumulate above the old threshold.
- Lowering an obstacle threshold is not heat-only. It can also make lighter ink block fluid velocity earlier. Reviewer packets and user-facing reports should call out that gameplay side effect.
- If Unity relay/MCP cannot be bound to Inkling, source verification can justify a playtest checkpoint but does not replace a live Unity Test Runner or raw GPU/RT sample. Report that caveat explicitly.

## If the fix still fails in playtest

Do not continue blind coefficient tuning. Require a live or near-live probe of:

- obstacle mask at the painted ice center;
- raw ice concentration;
- raw heat channel;
- water amount after melt;
- whether the `DiffuseHeat` pass dispatched.

Only after confirming the mask and heat path are active should the next lever be considered: solid conduction rate, melt cost/rate, passive thaw, or freeze/melt hysteresis.
