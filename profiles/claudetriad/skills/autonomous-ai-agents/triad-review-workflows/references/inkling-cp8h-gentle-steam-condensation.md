# Inkling CP8h gentle Steam condensation lessons

Use for Inkling/Unity thermal-simulation tuning where a playtest complaint is about *rate/feel* rather than a missing mechanism.

## Durable pattern

- Prefer tuning an existing rate knob over moving thresholds when the user says a transition happens too aggressively. For CP8h, Steam should still condense when cold enough, but `condenseRate` should be gentle; `condenseThreshold` stayed at `0.65`.
- Keep shipped/playtest defaults separate from legacy mechanics fixtures. CP8 shipped defaults use `condenseRate = 0.15f`; CP7 fixture defaults remain `condenseRate = 1f` so exact legacy kernel tests keep their numbers.
- For Unity serialized tuning knobs, update every layer that can shadow another:
  - code default / default struct (`ThermalDefaults.Cp8Defaults`),
  - runtime context (`SimulationContext`),
  - inspector serialized field (`SimDriver`),
  - saved scene YAML (`Main.unity`) if the playtest scene has an override,
  - tests that pin both shipped and legacy defaults.
- Preserve adjacent checkpoint semantics explicitly. CP8h had to preserve CP8f direct Steam injection (`steamInjectionTemperature = 0.75`, above condense threshold) and CP8g one-shot Ice formation cooling (`freezeHeatCost = 1f`, no continuous Ice source).

## Test/verification shape

- Add exact-value tests, not just `> 0`/`< 1`. A test that only says "some water forms" would pass both gentle condensation and old full collapse. Pin `water ~= 0.15`, `steam ~= 0.85`, and conservation.
- Isolate cross-cascade behavior in GPU tests: set `freezeRate = 0` when testing gentle condensation alone, otherwise the small newly condensed water may freeze in the same cold pass.
- Add a baker/default test that checks both sides in one place: CP8 default transition rate `0.15f`, CP7 default transition rate `1f`, unchanged threshold `0.65f`.
- Add a scene-source assertion for `condenseRate: 0.15` in the shipped scene test when the scene YAML is part of playtest truth.
- Unity relay source verifiers should check the real shader formula, not a remembered one. Current rate-limited transition formula was `float conv = min(from, from * t.rate * dt);`.

## Review/triad notes

- If agy/Gemini quota-blocks with an empty `response`, record **no verdict**; do not count it as approval. Codex approval plus Hermes verification can be reported, but advancement needs a user waiver, retry after reset, or substitute reviewer.
- Nonblocking scene-serialization note from this checkpoint: `Main.unity` did not explicitly serialize `freezeHeatCost: 1`; runtime used the code default, but a follow-up scene pin may be useful if every thermal playtest knob should be self-describing.
