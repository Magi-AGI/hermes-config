# Inkling CP8b — injection temperature stamping and review-gate lessons

Use these lessons when a Unity fluid/thermal checkpoint changes queued injection behavior, heat/temperature writers, or package-level compute kernels.

## Durable technique

- Treat characteristic injection heat as a **one-shot initial condition**, not a revived continuous source. For Inkling CP8b, the engine package kernel stayed ink-agnostic and accepted a scalar `_InjectionTargetHeat`; Inkling mapped `Fire -> max`, `Water -> neutral`, `Ice -> min` in the project context.
- If a queued operation runs before the solver's normal per-step `SetConstants`, upload every uniform that the kernel reads inside the queue operation itself. Do not rely on the next solver step to set clamp bounds or other constants.
- For ping-pong render targets, require the queue operation to swap immediately after writing so the next pass reads the stamped data.
- Verify **all heat writers** after changing min/neutral/max semantics: transport kernels, source kernels, clear paths, queued injection kernels, and tests that manually dispatch kernels.

## Test and verifier pattern

- Add direct GPU kernel tests for the new compute kernel: min/neutral/max target mapping, falloff pass-through outside radius, and clamp behavior for out-of-range targets.
- Add a guard for stale compute-shader uniforms. Unity `ComputeShader` uniforms persist on the shared asset between dispatches; a helper that only sets `_MaxHeat` can silently inherit a stale `_MinTemperature` from a previous test and produce order-dependent failures.
- If queue wiring is tested with source assertions, say so plainly. Kernel tests + source assertions are useful, but they are not the same as an end-to-end runtime smoke through `SimDriver.InjectDensity -> OperationQueue.ProcessPending -> heat RT readback`.
- When manually advancing `[UnityTest]` enumerators through the Unity relay, record compile/execution status, console errors, focused pass list, and protected scene/asset hashes. Do not treat unrelated obsolete-API warnings as blockers, but do not claim the run is globally warning-free.

## Reviewer-gate pattern

- If Codex/Gemini returns `approve_with_notes`, route the notes back to Claude for a concise `TRIAD_RESOLUTION` before committing. Nonblocking notes often clarify scope that the final user report must not overstate.
- A quota-blocked reviewer lane is a transport failure, not a verdict. Present a user gate before commit: waive the lane for this checkpoint, wait for quota reset, or add narrower verification first.
- Surface semantic design choices explicitly. In CP8b, `Water -> neutral` means painting water cools hot regions and warms cold/ice regions; that follows the user's wording but is still a gameplay behavior worth confirming.

## Scope pitfall: typed circular injections vs texture stamps

- `InjectDensity(position, color, inkTypeIndex)` can map one ink to one temperature.
- `StampDensity(uvPosition, stamp, densityMultiplier, useColorOverride, overrideColor)` has no ink-type parameter and may resolve ink type per pixel from texture colors. Do not bolt scalar `_InjectionTargetHeat` onto this path unless the stamp is guaranteed single-ink. A correct texture-stamp version likely needs a per-pixel color/ink resolve heat kernel.

## Suggested future closure checks

- End-to-end runtime smoke: enqueue Fire, Water, and Ice via the public `SimDriver.InjectDensity` path with thermal interactions enabled, process pending operations, and read the heat RT.
- Overlap/order test if multiple queued injections in one frame become gameplay-sensitive.
- If ice still feels too weak after stamping min temperature, investigate conduction/cooling mechanics separately; do not compensate by reviving free continuous fire/ice sources without a source-ownership decision.
