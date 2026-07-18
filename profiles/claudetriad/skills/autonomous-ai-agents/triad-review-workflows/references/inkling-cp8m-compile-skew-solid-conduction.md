# Inkling CP8m: compile-skew, solid conduction, and playtest-ready verification

Use this reference for Unity simulation tuning checkpoints where user playtest feedback contradicts the apparent source intent, especially when C# compile status, HLSL/package shaders, serialized assets, and scene values can be out of sync.

## Durable lessons

### 1. Treat C# compile errors as possible hybrid-build skew

A Unity editor can continue using the last successfully compiled C# assembly while assets and shader files are still edited/reimported. In CP8m this made the playtest evidence plausible:

- OrganicGroup asset/HLSL tuning changes were live enough to make Fire spread through Plant far too quickly.
- The new C# upload for `_ThermalDiffusionSolid` was absent because the current C# assembly had failed to compile.
- HLSL read the new uniform as its unset default (`0`), so solid/obstacle cells effectively became perfect heat insulators.

When the user reports “I still don’t see X” after a compile-error checkpoint, first verify a fresh compile through the project-pinned Unity relay before continuing knob tuning.

Minimum probe evidence to capture:

- `Application.dataPath` matches the target repo `.../Assets` path.
- active scene path/name.
- `EditorUtility.scriptCompilationFailed == false`.
- Unity console error count is zero; warnings are classified.
- compute shader assets load and target kernels are found.
- source pins for any new uniform upload, scene knob, asset YAML, and shader fallback are present.

### 2. Do not claim heat “advects into ice” when obstacles zero velocity

For Inkling-style obstacle solids, `ApplyObstacles` zeroes velocity inside obstacle cells. Even if `AdvectHeat` does not read the obstacle mask, a live ice cell’s backtrace has zero velocity and samples its own heat. That means:

- **Conduction is the mechanism by which heat enters ice/solids.**
- Advection can stop being no-flux around solids, but it should not be described as delivering heat into a zero-velocity solid cell.
- Reviewer packets should explicitly ask for stale comments/tests that still overclaim advection into obstacles.

### 3. Encode invariants in both shader and dispatch guards

If solids are intended to conduct at least as readily as fluid, put the invariant where it cannot silently fail:

```hlsl
solidRate = max(_ThermalDiffusionSolid, _ThermalDiffusion)
rate = IsObstacle(cell) ? solidRate : _ThermalDiffusion
```

Also make the host dispatch guard match the shader’s domain. If diffusion should run when either conduction rate is active, do not guard only on the fluid rate:

```csharp
if (ctx.FluidKernelDiffuseHeat >= 0 &&
    (ctx.ThermalDiffusion > 0f || ctx.ThermalDiffusionSolid > 0f))
{
    ... Dispatch DiffuseHeat ...
}
```

Add a cheap source or unit guard for this, because the failure mode is quiet: a heat path can do nothing without compile/runtime errors.

### 4. Reviewer flow for this failure class

A good CP packet should separate:

- user-observed feel: e.g. “Plant catches too fast” vs “Ice still does not visibly retreat”; 
- source-level mechanism: contact reaction matrix, heat emission, conduction, advection, melt heat budget;
- compile/source verification: C# compile status, HLSL kernel load, scene/asset pins;
- runtime certainty level: direct kernel/source tests vs full solver composition vs actual playtest.

If Codex/Gemini returns `approve_with_notes` with a cheap robustness gap, route it back to Claude for a tiny `TRIAD_RESOLUTION` before final user handoff. In CP8m, Codex’s nonblocking note about solid-only conduction dispatch produced a one-line guard fix plus a source assertion.

### 5. Playtest caveat wording

When reporting readiness, do not imply the feel is solved. Say something like:

- “compile/source probes and narrow heat tests passed; ready for a playtest”;
- “plant coefficients are an untested midpoint”;
- “if ice still does not melt, next suspect is raw runtime heat/ice/obstacle channels, not advection.”

For light ice strokes, remember to inspect obstacle classification thresholds separately from conduction: an ice density amount below `obstacleThreshold` may not receive the solid-rate path at all.
