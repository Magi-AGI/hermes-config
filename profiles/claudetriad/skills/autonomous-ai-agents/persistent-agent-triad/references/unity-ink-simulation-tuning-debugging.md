# Unity ink simulation tuning/debugging lessons

Use this reference when a Unity ink/fluid simulation tuning session involves visual artifacts, ScriptableObject tuning values, compute-shader reaction paths, or user playtest reports that "feel" like physical limits.

## Core diagnostic pattern

1. Separate **authored value**, **runtime serialized scene override**, **compute/runtime clamp**, and **render mapping** before tuning further.
   - Script defaults in C# can be shadowed by `Main.unity` serialized fields.
   - Inspector `[Range]` attributes can block authoring higher values even when runtime code can accept them.
   - Compute kernels may still clamp per-step effects after inspector caps are removed.
   - Visual gradients can make surviving mass appear dissipated.
2. Ask Claude for source-grounded read-only diagnosis before implementation when the user reports a surprising visual/physical limit.
3. Verify with Unity MCP/readback, not just file diffs: scene-bound serialized values, compute kernel presence, console errors, and the active editor `Application.dataPath`.

## Plant white/dissipation pitfall

If plant visually turns white despite high `dissipationHalfLife`, do not assume true dissipation. Check the rendering path:

- Particle display packs channels as `ch0 = fire, water, plantSeeded, plantGrown`.
- In the observed Inkling shader, `plantSeeded` sampled `_PlantGradientTex` but `plantGrown` sampled `_MetalGradientTex`, making grown plant look white/gray by construction.
- The plant gradient asset had a white key at intensity 0 and green only around intensity ~0.30, so diffusion or low injection density could lower peak concentration enough to render white while mass remains.
- Existing `_ShowChannels` debug may not include plant channels; add/temporarily use a plant-channel view or raw particle-buffer readback for `plantSeeded`/`plantGrown` before blaming dissipation.

Recommended next steps for this class of symptom:

1. Read raw plant channel values at a fixed cell or region over time.
2. Inspect `InkGradientRenderer.shader`, the active gradient material, and `InkGradientPreset.asset` keys.
3. Verify whether seeded plant converts to grown plant and whether grown plant has its own green gradient.
4. Only after display is ruled out, tune half-life, diffusion, advection, reaction conversion, or clearing.

## Plant grown rendering and growth semantics

When a plant color change tracks time even after the seeded plant gradient was edited, check whether the simulation is converting `plantSeeded` into `plantGrown` rather than dissipating mass:

- Direct maturation (`plantSeeded -> plantGrown`) and neighbor spread are separate mechanisms. Do not conflate them in reports or fixes.
- If the user says "grown plants should only expand in water," first identify whether they mean **neighbor spread** only or also **direct maturation**. Water-gating direct maturation changes core semantics: seeds will not mature on dry ground.
- A safe first fix is to give `plantGrown` its own non-white gradient and map the shader's grown channel to it, then add diagnostic debug modes for `PlantSeeded`, `PlantGrown`, and `PlantBoth` so raw mass is visible apart from color mapping.
- If only neighbor spread should be water-gated, add a config-backed threshold (for example `plantSpreadWaterThreshold`) and gate spread contributions on local water. Leave direct maturation unchanged unless the user explicitly approves that semantics change.
- If `enableSpread` is false, water-gated neighbor spread changes will not affect the current playtest; the visible over-seed conversion is still direct maturation.

## Unity-safe ScriptableObject migration

When adding new serialized fields to existing Unity ScriptableObject assets during a triad pass:

1. Do not hand-edit Unity YAML unless the user explicitly asks. Use Unity editor APIs (`SerializedObject`, `EditorUtility.SetDirty`, `AssetDatabase.SaveAssets`) to force-serialize defaults into existing assets.
2. Verify both runtime behavior and source-control evidence: `SerializedObject.FindProperty`, `git grep`/file search for the new YAML keys, and `git diff --check`.
3. Existing C# field initializers may work at runtime, but reviewers may reasonably request explicit asset serialization so defaults are visible in diffs and stable across editor reloads.
4. Runtime-generated gradient textures do not necessarily need to be serialized into `.mat` files if the preset applies them with `material.SetTexture`; avoid touching incidental material diffs just to bake transient textures.

## Unity Test Runner via MCP caveat

If a PlayMode/compute test is authored but the Unity MCP relay cannot execute the Test Runner API without unsupported user interaction:

- Do not claim the test passed.
- Record that the test compiles (`scriptCompilationFailed=False`) and preserve static/source verification plus console error counts.
- Ask for or perform a normal Unity Test Runner run when available, and keep reviewer language precise: "authored and compiles" is not the same as "green."

## Reaction impulse / fire energy tuning pitfall

When reaction velocity has diminishing returns:

- Distinguish local reaction matrix coefficients from global strength and final per-cell clamp.
- Huge matrix coefficients can saturate the `reactionImpulseMax` clamp, making further coefficient increases meaningless.
- If experimenting with higher velocities, lift inspector caps intentionally, then tune `reactionImpulseMax` and bring matrix coefficients back into a meaningful range.
- Prefer a future physically motivated model where fire reaction creates a heat/energy scalar that drives buoyancy/updraft, vorticity/curl injection, turbulence/noise, and optionally controlled divergence. Direct velocity impulse is a crude Tier-0 approximation.

## Unity asset/package lookup reminder

Some compute code may live in local file packages rather than the Unity project `Assets/` tree. Check `Packages/manifest.json` file dependencies and inspect the linked package source (for example `../InkTools/.../Compute/Include/*.hlsl`) when symbols like `DissipateParticles` or `AdvectParticles` are not found under the project assets.