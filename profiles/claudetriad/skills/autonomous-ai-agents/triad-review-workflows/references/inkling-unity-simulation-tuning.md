# Inkling / Unity simulation tuning triad pattern

Use this reference when a triad workstream is tuning a Unity simulation through serialized assets, scene components, compute shaders, and live Unity MCP checks.

## Control-room pattern

- Keep Claude Code as the canonical writer; Hermes routes checkpoint packets and independently verifies load-bearing claims.
- Preserve user playtest feedback as checkpoint input, but verify the actual repo and active Unity scene before interpreting the feedback.
- Treat Unity assets, scene YAML, C# defaults, and in-editor serialized component values as separate sources of truth. Do not assume a C# field initializer is what the active scene is using.

## Unity tuning verification checklist

For each tuning checkpoint, capture:

1. `git status --short --branch` and a focused `git diff --stat` for intended files.
2. Target asset values via file read or Unity MCP, e.g. `OrganicGroup.asset`, relevant `InkTypeDef` assets, scene component fields.
3. Active scene identity via Unity MCP:
   - `Application.productName`
   - `Application.dataPath`
   - `EditorSceneManager.GetActiveScene().path`
4. Compile/kernel smoke:
   - `EditorUtility.scriptCompilationFailed == False`
   - target compute shader exists
   - required kernels exist, e.g. `InkInteractions`, `ApplyReactionImpulse`
5. Console smoke for `Error,Assert,Exception` count.
6. Live scene serialized values for the component being playtested, not just C# defaults.

## Pitfall: scene serialized values shadow C# defaults

When adding a new `[SerializeField]` or changing its initializer, the active scene component may already have a serialized value that shadows the C# default. A playtest can therefore be using stale values even when source reads show the desired defaults.

Observed Inkling example:

- C# defaults were raised for `reactionImpulseStrength` / `reactionImpulseMax`.
- The active `Main.unity` `SimDriver` still reported serialized `reactionImpulseStrength=6` and `reactionImpulseMax=3` through Unity MCP.
- Fix was to set and save the active scene component explicitly, then verify `Main.unity` diff contained only the intended serialized fields.

Rule: after any serialized tuning field is added or default-changed, verify the active scene component via `SerializedObject` or equivalent Unity MCP command before telling the user a playtest will receive the value.

Also verify all default/sync surfaces, not only the scene:

- `SimulationContext` or runtime context defaults.
- `SimDriver` `[SerializeField]` initializers and tooltips.
- The `SimDriver` → context assignment path (new fields can appear in scene YAML but remain inert if never copied into context).
- Active scene YAML/component values.

For broad retunes, add a source assertion or reflection test that `SimDriver` serialized defaults match `SimulationContext` defaults for the same knobs. This catches the common Unity drift where existing scenes mask stale C# defaults, while fresh scene/component creation would use old physics.

## Authoring caps vs runtime caps

Distinguish:

- Inspector authoring caps such as `[Range(0.25f, 120f)]` or `[Range(0f, 20f)]`.
- Lower-bound-only authoring attributes such as `[Min(0f)]`.
- Runtime clamps in shader/C# code.
- Downstream solver effects such as projection, velocity dissipation, advection stability, and render/storage precision.

When a user reports diminishing returns, inspect all four layers. In Inkling fire/plant tuning, a large reaction matrix coefficient (`300000`) saturated the upstream term, while `reactionImpulseMax` capped the final per-cell velocity impulse. Raising the coefficient or strength further could be a no-op until the max clamp was raised.

## Fire simulation modeling lesson

Direct velocity impulse at a reaction front is useful as a Tier-0 visual/authoring approximation, but it is physically crude. For more fire-like behavior, prefer a staged design:

1. Reactions deposit a scalar heat/energy field.
2. Heat drives buoyancy/updraft forces.
3. Heat gradients or reaction fronts feed curl/vorticity/turbulence injection.
4. Optional controlled divergence/weak-compressibility is added only if expansion/blast behavior is a deliberate design goal.

Avoid assuming raw pressure injection will help in an incompressible projection solver: pressure projection removes divergence, so pre-projection pressure/divergence changes may be cancelled. Curl/tangential energy survives projection better than outward expansion.

## Relationship checks for classification thresholds

When a simulation behavior depends on a mask/classification threshold, verify the relationship between the authored input strength and the threshold, not just the literal value. See `references/inkling-cp8n-obstacle-threshold-conduction.md` for the CP8n ice example.

Pattern:

1. Read the active scene value that creates the stimulus, e.g. brush `densityAmount`.
2. Read the asset threshold, e.g. `Ice.asset obstacleThreshold`.
3. Read the shader/kernel predicate, e.g. `p.ice >= _ObstacleThresholdIce`.
4. Verify the runtime uniform upload and dispatch guard.
5. Add or run a relationship assertion such as `obstacleThreshold <= densityAmount`.
6. If lowering a threshold changes other systems, e.g. obstacle masks also block velocity, call out that side effect in the report and reviewer packet.

### Decouple thresholds when one mask drives multiple physics

If a single threshold is being used for two different physical concepts (for example ice concentration both blocks velocity and selects solid heat conduction), do not keep retuning the one value. Split the predicates and verify the relational invariant. CP8o's ice fix used:

```text
thermalSolidThresholdIce <= densityAmount < obstacleThreshold
```

so a normal painted stroke conducts as thermal-solid without becoming a flow obstacle. See `references/inkling-cp8o-threshold-decoupling-and-buffer-binding.md` for the full CP8o lesson, including the follow-on compute-buffer/uniform binding pitfall.

Do not call a knob “tuned” until the path it controls is reachable in the normal playtest path. If the Unity relay is unavailable or bound to the wrong Unity project, source verification can support a playtest checkpoint, but explicitly disclose that it is not a fresh Unity Test Runner/live GPU proof.

## Reviewer packet prompts

Ask reviewers to check:

- Whether C# defaults, scene serialized values, and asset values all match the intended playtest.
- Whether an observed cap is authoring-only or runtime behavior.
- Whether high values are saturating, clamped, or likely to violate CFL/advection stability.
- Whether a tuning knob remains meaningful after saturation, and whether the branch it tunes is reachable for normal inputs.
- Whether classification thresholds are reachable from active scene/brush/stamp values, and whether changing them has non-target side effects such as altered obstacle/velocity behavior.
- Whether the next model should remain an impulse, move to heat/buoyancy/curl, or intentionally introduce controlled divergence.
