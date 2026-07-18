# Inkling CP8o: decouple flow obstacles from thermal-solid classification

Session lesson from Inkling CP8o thermal tuning.

## Problem shape

Lake rejected an ice tuning pass that lowered `Ice.asset obstacleThreshold` to make painted ice conduct/melt: it also made thin ice count as a velocity obstacle, so fire/fluid motion was blocked by sections that should remain passable. The fix was not another single threshold value; it was separating two physical predicates:

- **Flow / velocity obstacle:** high threshold, e.g. `Ice.asset obstacleThreshold = 0.5`, so thin painted ice does not dam fluid/fire motion.
- **Thermal-solid classification:** lower threshold, e.g. scene/context `thermalSolidThresholdIce = 0.1`, so a normal brush stroke (`densityAmount = 0.3`) conducts at the solid rate and can melt/thaw.

The invariant to verify is relational, not just literal:

```text
thermalSolidThresholdIce <= densityAmount < obstacleThreshold
```

For the CP8o values:

```text
0.1 <= 0.3 < 0.5
```

## Implementation pattern

1. Keep the authored flow obstacle threshold on the ink asset high enough for gameplay passability.
2. Add a separate runtime/scene/context thermal threshold for ice concentration.
3. Upload the thermal threshold to the compute shader separately from obstacle thresholds.
4. In heat diffusion, select solid conduction from either:
   - the thermal ice predicate (`p.ice >= _ThermalSolidThresholdIce`), or
   - the existing geometry/obstacle mask.
5. Keep comments explicit that the velocity obstacle mask is no longer the sole conductivity selector.

## Critical buffer/uniform safety pitfall

If `DiffuseHeat` reads `_ParticlesRead[pidx].ice` when `_ThermalSolidThresholdIce > 0`, every dispatch path must make that read safe. Compute uniforms and buffers can persist between dispatches/tests, so source-level threshold checks are not enough.

Required safety pattern:

- When a valid particle buffer exists: bind `_ParticlesRead` and upload the live `_ThermalSolidThresholdIce` immediately before `DiffuseHeat` dispatch.
- When no particle buffer exists: upload `_ThermalSolidThresholdIce = 0` immediately before dispatch so the shader’s threshold guard prevents any particle read and the kernel falls back to geometry-mask-only conductivity.
- Test helpers that dispatch `DiffuseHeat` directly must always set `_ThermalSolidThresholdIce` and always bind a seeded/zero particle buffer, then release it. Do not rely on defaults or previous test order.

This closes the stale-uniform/unbound-buffer class of bugs that source verification and editor-log smoke checks can miss.

## Verification checklist

For future Inkling heat/ice tuning packets, verify all of the following before reporting playtest readiness:

- `Ice.asset obstacleThreshold` remains at the intended flow threshold, e.g. `0.5`.
- Active scene brush/stimulus density is known, e.g. `densityAmount = 0.3`.
- Active scene/context/driver thermal threshold is known, e.g. `thermalSolidThresholdIce = 0.1`.
- The ordering invariant holds: `thermalSolidThresholdIce <= densityAmount < obstacleThreshold`.
- `SimulationContext`, `SimDriver`, scene YAML, runtime upload (`FluidSolver`), and InkTools shader uniform declarations are aligned.
- `DiffuseHeat` binds particle data safely or disables particle-based thermal classification for no-particle dispatches.
- Direct GPU/test helpers bind `_ParticlesRead` and set `_ThermalSolidThresholdIce` on every call.
- There is a GPU-facing test where ice concentration clears the thermal threshold while obstacle mask is zero, proving solid conduction without velocity blocking.
- There is a stale-uniform regression test proving previous threshold/buffer state cannot leak into later calls.
- Ambient-thaw/CPU oracle tests are useful model evidence, but they do not substitute for live GPU/Test Runner proof of the new buffer/uniform path.

## Reviewer focus prompt

Ask Codex/Gemini to check specifically:

1. Whether the old flow obstacle mask is still being reused as the only thermal-solid selector.
2. Whether any `DiffuseHeat` path can read `_ParticlesRead` with a live threshold but no valid buffer.
3. Whether direct test helpers are deterministic with respect to persistent compute uniforms/buffers.
4. Whether CPU/oracle ambient-thaw proof is being overclaimed as GPU/runtime verification.
