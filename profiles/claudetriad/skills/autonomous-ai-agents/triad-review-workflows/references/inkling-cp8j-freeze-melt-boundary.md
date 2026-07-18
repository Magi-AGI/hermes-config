# Inkling CP8j — freeze/melt boundary and Unity verifier lessons

Use for future Inkling/Unity thermal tuning where visual phase state must stay coupled to temperature without introducing continuous heat/cold sources.

## Durable design lesson

If Ice is meant to represent a cold phase, do not leave a shipped dead band where existing ice can be above freezing but below melt. In CP8j the old shipped defaults were:

```text
freezeThreshold = 0.15
meltThreshold   = 0.35
```

That allowed ice at heat `0.2` to persist even though it was above the freezing point. The fix was to make the shipped melt boundary the same as the freeze boundary:

```text
freezeThreshold = 0.15
meltThreshold   = 0.15
```

With the current kernel gates this is stable, not churny:

- cold transitions skip at `heat >= threshold`, so freeze needs heat strictly below the boundary;
- hot transitions use positive excess (`heat - threshold`), so at exactly the boundary melt conversion is zero;
- at `heat == threshold`, neither freeze nor melt fires.

## Avoiding a forever cold feedback loop

Do not make existing Ice a continuous thermal source. CP8j preserved the CP8g/CP8i model:

- painted Ice stamps cold once via injection temperature;
- Water→Ice removes heat once via `freezeHeatCost`, scaled by converted amount;
- existing Ice consumes heat only while melting;
- melt conversion is capped by `excess / meltHeatCost`, so melting can draw heat down to the freeze boundary but not below it.

If room-temperature ice melts too fast or too slow after aligning thresholds, tune `meltRate` or `meltHeatCost`; do **not** reopen a freeze/melt threshold gap.

## Verification pattern from CP8j

Run both focused source/Unity assertions and a broader filtered thermal sweep before declaring readiness:

1. Source pins:
   - `ThermalDefaults.Cp8Defaults` freeze/melt aligned;
   - `SimulationContext` defaults aligned;
   - `SimDriver` serialized default aligned;
   - active `Main.unity` scene aligned;
   - CP7 legacy fixtures intentionally preserved separately.
2. Test pins:
   - below-freezing existing ice persists and does not keep cooling;
   - above-freezing existing ice melts and spends heat back to the boundary;
   - real GPU/kernel shipped-rules test proves the same behavior.
3. Preservation pins:
   - Steam injection remains hot;
   - freeze remains one-shot cooling;
   - condensation remains gentle;
   - Ice asset remains persistent/static and has no passive fade/blur/advection.
4. Run `git diff --check` and a stale-comment/source sweep for old shipped threshold claims.
5. Run a broad filtered Unity relay verifier after focused checks; CP8j caught the value of keeping method-name inventories current after test renames/additions.

## Reviewer/gate lesson

If Codex approves but agy/Gemini quota-blocks with an empty response, record that lane as **no verdict**, not approval. Present explicit user options: waive for this checkpoint, wait for quota reset, request substitute review, or keep playtesting the uncommitted stack.

## Harness pitfalls

- Dynamic Unity TestRunner API `TestRunnerApi.Execute(...)` may return a string-like run id in this Unity version; harnesses should use `var runId`, not `int runId`.
- When hand-driving Unity tests through `Unity_RunCommand`, direct method names can drift after test refactors. Inventory current `[Test]` / `[UnityTest]` method names before adapting an older broad verifier.