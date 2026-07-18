# Unity ink plant growth/rendering tuning lessons

Session context: Inkling plant/fire tuning checkpoints where plant appeared to “turn white” despite high dissipation half-life, then PlantGrown rendering and growth semantics were adjusted under Claude/Gemini/Codex triad review.

## Durable lessons

- Separate **raw mass**, **channel conversion**, and **render gradient** before blaming dissipation. A plant channel can look like it disappeared/whitened while raw `plantSeeded` or `plantGrown` mass still exists.
- In this simulation family, `plantSeeded` and `plantGrown` are separate channels. If `PlantGrown` renders through a metal/white gradient, seeded plant will appear to whiten over time as direct growth converts `plantSeeded -> plantGrown`.
- Prefer dedicated gradients for lifecycle states. `PlantGrown` should have its own non-white `_PlantGrownGradientTex`, not piggyback on the metal gradient; add raw channel debug modes such as `PlantSeeded`, `PlantGrown`, and `PlantBoth` to distinguish mass from color.
- Keep **direct maturation** and **neighbor spread** semantically separate:
  - direct maturation: local `plantSeeded -> plantGrown` conversion;
  - neighbor spread: adding `plantGrown` from surrounding grown cells.
  If the user says grown plants should only expand in water, first determine whether they mean spread only, direct maturation too, or both.
- Water gating can require two independent thresholds: one for direct maturation (e.g. `plantGrowthWaterThreshold`) and one for neighbor spread (e.g. `plantSpreadWaterThreshold`). Do not conflate them in code, tests, or explanations.
- If a new serialized field is added to an existing Unity `ScriptableObject`, do not rely only on C# initializers. Use Unity-safe editor APIs (`SerializedObject` touch, `EditorUtility.SetDirty`, `AssetDatabase.SaveAssets`) to force-serialize default values into existing `.asset` files when source-control diffs should capture the new field.
- When adding new compute shader uniforms, update every dispatch/test path to set them explicitly; tests that leave uniforms implicit can pass/fail based on stale GPU state.

## Verification pattern

1. Source/static checks:
   - grep/inspect compute branch conditions and uniform declarations;
   - verify C# dispatch uploads every new uniform;
   - verify asset YAML contains newly serialized fields.
2. Unity MCP/static verification:
   - confirm `scriptCompilationFailed=False`;
   - load the compute shader and find the kernel;
   - load the relevant config/preset asset and read runtime values;
   - confirm console error/assert/exception count is zero.
3. GPU tests:
   - author focused PlayMode tests for wet/dry maturation and water-gated spread;
   - if the Unity Test Runner cannot be executed through the current automation surface, state that plainly and do not claim the tests passed. Treat compile/static checks as partial verification until a normal Test Runner run or direct GPU probe succeeds.

## Review packet focus

Ask reviewers to check:

- whether the visible symptom is render mapping, channel conversion, or true dissipation;
- whether direct maturation and neighbor spread were changed intentionally and separately;
- whether thresholds are trace-water defaults or meaningful standing-water requirements;
- whether water should merely gate growth or be consumed by growth;
- whether dry seeds should persist indefinitely or get a dry-seed decay/cleanup path.
