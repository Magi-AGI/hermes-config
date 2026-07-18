# Unity MCP game-tuning triad lessons

Lessons from the Inkling ink-substrate tuning session (Unity 6 + Unity AI relay MCP + Claude/Gemini/Codex triad).

## Unity AI relay MCP pinning

When multiple Unity editors are open, do not rely on the relay's default discovery. Pin each Claude Code MCP server to the exact Unity editor data path:

```json
{
  "unity-inkling": {
    "command": "C:\\Users\\Lake\\.unity/relay\\relay_win.exe",
    "args": ["--mcp", "--project-path", "E:/GitHub/Magi-AGI/Inkling/Inkling/Assets"],
    "env": {}
  }
}
```

Key details:
- `--project-path` must match Unity's registered `Application.dataPath` exactly: forward slashes and trailing `/Assets`.
- Project root paths can connect to the wrong/first editor or produce connected-with-no-tools behavior.
- Confirm with a small `Unity_RunCommand` that logs `Application.productName`, `Application.dataPath`, and active scene before doing any Unity-side verification.
- Then call `Unity_GetConsoleLogs` for `Error,Assert,Exception` after compile-sensitive edits.

## MCP smoke-test pattern

If Claude Code `/mcp` UI/tool discovery is ambiguous, a direct JSONL MCP smoke test against `relay_win.exe --mcp --project-path <dataPath>` can confirm:
- `tools/list` returns Unity tools such as `Unity_RunCommand` and `Unity_GetConsoleLogs`.
- Relay logs show `Discovery filter: projectPath=<dataPath>` and `Connected to Unity`.
- `Unity_RunCommand` compiles and executes in the intended editor.

Use line-delimited JSON for this relay; Content-Length framing can hang depending on relay behavior.

## Game-tuning checkpoint hygiene

For live game-feel tuning, route narrow value changes through Claude, then review focused diffs:
1. Package the user's feel feedback and non-goals explicitly.
2. Tell Claude which asset/script values may change and which systems are deferred.
3. Verify values load in Unity via `Unity_RunCommand` and check console errors.
4. Send the focused diff to reviewers, but also inspect the full working tree before closing.

Important pitfall: Unity scene/playtesting can leave unrelated asset/settings diffs. Reviewers should flag out-of-scope diffs that contradict user-deferred work, even if the focused diff is fine. In the Inkling session, Codex correctly blocked because `OrganicGroup.asset` and `ThermalGroup.asset` still contained product/reaction matrix edits while the user said to hold off on fire/reaction-matrix work. The resolution was to revert exactly those files and re-run closure review.

## User-facing commit gate

Do not commit game-feel tuning immediately after compile/MCP verification. Ask the user to playtest the feel first. For Inkling-like tuning, report:
- Intended focused files.
- Any dirty incidental files that will be excluded unless approved.
- Suggested next values if the feel remains too weak/strong.

## Unity TestRunner via relay API quirks

When launching Unity Test Runner from an ad-hoc `Unity_RunCommand` harness, do not hardcode the return type of `TestRunnerApi.Execute(new ExecutionSettings(filter))`. In Unity 6000.4.1f1 it returns a string/GUID-like run id, not an `int`; use `var runId = ...` (or the exact API return type for the installed Unity version). A harness compile error such as `CS0029: Cannot implicitly convert type 'string' to 'int'` is a dynamic verifier bug, not proof that the project/test assemblies failed to compile. Fix the harness and rerun before reporting a source compile failure.

Before adapting an older broad Unity verifier, inventory the current `[Test]` / `[UnityTest]` method names. Test renames during a checkpoint can make direct method invocation harnesses fail even when the project compiles; stale harness method names are verifier drift, not source failure. For thermal/phase-change tuning, prefer a focused source+Unity verifier first, then a broad filtered verifier updated from the live method inventory.

## Reaction-coupled motion for ink simulations

When a game-feel bug says a reaction "changes the pixels but doesn't move," distinguish three mechanisms before tuning values:

1. **Vorticity amplifies existing curl; it does not create motion from rest.** Raising a per-ink vorticity value will not make a still reaction front spread if the velocity field is zero.
2. **Product/reaction matrices may be concentration-only.** In Inkling, `AffinityGroup.productMatrix` can change ink concentrations but cannot encode velocity. Do not smuggle motion design into matrix edits unless the reaction schema actually supports it.
3. **Motion needs an explicit impulse path.** A small, flag-guarded reaction-impulse MVP is often safer than broad schema work: accumulate post-clamp reaction magnitude, then apply bounded velocity near the reaction front.

Implementation lessons from Inkling fire→plant:
- Use **final clamped deltas**, not raw product terms, for reaction magnitude. `min(fireProduced, plantConsumed)` scoped the impulse to genuine fire replacing plant and avoided editing `OrganicGroup.asset` / `ThermalGroup.asset`.
- A scalar `grad(reactionMagnitude)` can be zero exactly where a straight thin front reacts. Closure review should explicitly ask whether the proposed direction produces nonzero motion on a flat fire|plant boundary.
- A robust MVP direction used post-reaction concentrations: `outDir = grad(plantSeeded + plantGrown) - grad(fire)`, with `outDir` pointing from fire into plant/fuel. Curl used `perp(outDir)`, with weaker expansion along `outDir`.
- Use a small neighborhood max/sum of the reaction magnitude as the gate/amplitude when the reacting cell and the best front-normal cell may differ. Call out the one-cell-thickening side effect in reviewer focus.
- Scale any injected velocity by the same dt/substep convention as other velocity impulses. In Inkling's dt-normalized solver, the reviewed fix used `FrameDeltaTime / Timestep` so substeps did not multiply energy.
- Apply after pressure projection / obstacle boundary if projection would cancel the impulse, then reapply obstacle boundary. If vorticity follows, placing the impulse before vorticity lets curl amplification act on the seeded motion.
- Keep a deterministic opt-out (`SimDriver.EnableReactionImpulse=false` or equivalent) for harnesses that need concentration-only baselines; record whether the default is playtest-on or harness-off.
- Reviewer packets should include a straight-front test question: "Does a flat fire|plant boundary produce nonzero bounded velocity with the feature on, and zero/no delta with it off?"

## Generalizing reaction-coupled motion

If the user says a special-case reaction impulse is the right direction but should become reusable, promote it into the reaction data model instead of adding more hardcoded ink pairs.

Inkling's follow-up pattern:
- Add an `AffinityGroup`-level **reaction impulse matrix** parallel to the concentration `productMatrix`, with the same 6 pair columns (`0×1`, `0×2`, `0×3`, `1×2`, plus `1×3`/`2×3` side columns).
- Document the authoring convention in code/tooltips and reviewer packets: for pair `A×B`, direction is `grad(slotB) - grad(slotA)` (A toward B/fuel); for `A + B → C`, put the signed intensity in row `C`; negative values invert direction.
- Accumulate a vector field (`RGFloat`, `RWTexture2D<float2>`) rather than a scalar magnitude when the reaction data already encodes direction. This lets `ApplyReactionImpulse` stay generic and avoids binding particle buffers or hardcoded Fire/Plant indices in the apply pass.
- Keep motion strength independent from conversion speed. For the Inkling pass, fire→plant conversion was slowed in `OrganicGroup.productMatrix` (`+1/-1` to `+0.7/-0.7`) while impulse coefficients were added in the new matrix and global impulse strength/max were raised for playtest.
- Be explicit about units: if the impulse vector uses raw thresholded pair products (for example `prod/(1+prod)`) and not `rawDelta = productDelta * _DeltaTime * _RateMultiplier`, then a later `FrameDeltaTime/Timestep` velocity scale is a single dt/substep factor, not dt². Add a code comment because reviewers may reasonably flag double-dt risk.
- Column-sum intensity is acceptable as an MVP only when authors use a single nonzero output row per pair. It becomes a future-authoring footgun if copied negative consumption rows or multiple product rows cancel/amplify. Ask reviewers to flag this, and plan inspector validation/help before expanding authoring.
- Preserve a harness opt-out and metadata path. Default-on can be acceptable for live playtest, but deterministic baselines must explicitly disable reaction impulse or record the new tunables.

## Unity custom inspectors can hide new serialized fields

When adding data-model fields to a ScriptableObject that already has a custom inspector, do not assume Unity's default inspector will show the new fields. Inspect the editor/drawer class too.

Inkling example:
- `AffinityGroup` gained `reactionImpulseMatrix`, `reactionImpulseCol4`, and `reactionImpulseCol5`, but `AffinityGroupEditor` only drew `productMatrix/productCol4/productCol5`.
- The asset YAML contained the new values, and runtime code could read them, but the designer could not see or author them in the inspector until the custom editor added matching `SerializedProperty` fields and a foldout.
- Verification should include both asset serialization (`SerializedObject.FindProperty("reactionImpulseMatrix") != null`) and a real compile check (`scriptCompilationFailed=False`) after editor code changes.
- For matrix-like authoring UI, reuse the existing 4×6 drawer when possible, but ensure help text distinguishes concentration conversion from motion/impulse semantics. Avoid long-term group-specific prose in a generic editor; use it only as a temporary playtest note.

## Scene serialized overrides can shadow C# tuning defaults

For Unity live tuning, verify the **active scene component's serialized values**, not just C# field initializers and asset YAML.

Inkling example:
- `SimDriver.cs` defaults were tuned to `reactionImpulseStrength=14` and later `reactionImpulseMax=10`, but the active `Main.unity` component still held serialized values `strength=6`, `max=3`.
- A text grep of `Main.unity` missed the issue because the newly added fields were not yet present on disk; the lower values existed in the in-editor serialized object state and only became visible once inspected/saved.
- The correct verification was a `Unity_RunCommand` that found the live `SimDriver`, wrapped it in `SerializedObject`, and logged `FindProperty("reactionImpulseStrength").floatValue` / `reactionImpulseMax`.
- If scene values shadow intended defaults, set them through `SerializedObject`, mark/save the scene intentionally, and then include `Main.unity` as an intended changed file. Re-run the same live serialized-value probe after saving.
- This is especially important after adding new `[SerializeField]` knobs: once a scene component pins a value, later C# default changes do not affect that scene instance.
