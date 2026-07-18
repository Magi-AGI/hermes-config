# Inkling contact-quench + Unity relay timeout lessons

Session pattern: Inkling CP8d/CP8e thermal simulation tuning after moving Steam away from legacy ThermalGroup adjacency reactions.

## Contact chemistry vs thermal phase change

When a user asks for `Fire + Water -> Steam` even when local temperature is below boil threshold, treat it as **contact chemistry**, not a thermal phase transition.

Key source-model distinction:

- `ThermalInteractions` is local, single-source, heat-thresholded (`from -> to` in the same cell). It is minting-safe because it has no pairwise adjacency products.
- `AffinityGroup.productMatrix` is the pairwise/contact chemistry path. It can express two-reactant reactions and is event-limited by local reactant availability.

Pitfall: a product matrix can only produce inks that are in that group's four slots. If active groups are `[Fire, Water, PlantSeeded, PlantGrown]` and `[Steam, Ice, PlantSeeded, PlantGrown]`, neither can express `Fire + Water -> Steam`; the first has no Steam slot and the second has no Fire/Water pair. Create a new clearly named contact group (for example `ContactReactionsGroup`) with slots `[Fire, Water, Steam, Ice]` rather than resurrecting a retired legacy group that also carries unwanted adjacency melt/freeze rules.

Recommended first-slice authoring for contact quench:

- Slots: Fire, Water, Steam, Ice.
- Fire×Water column: Fire `-0.5`, Water `-0.5`, Steam `+1.0`, Ice `0`.
- Other columns zero initially.
- Reaction impulse matrix zero initially; prove chemistry before adding motion.
- Thermal transitions/sources empty in the contact group so global defaults are not replaced.

## Tuning fire/ice obstacle heat behavior

If the user says obstacle diffusion is not visible, first check whether heat conduction already ignores obstacles. If yes, tune the serialized `thermalDiffusion` knob before inventing new obstacle-specific code. In this session `0.05` was too subtle; `0.2` was selected for visible fire heat / ice cold conduction.

Keep the physics split explicit:

- Heat diffusion/conduction may ignore obstacle masks so solids can warm/cool through contact.
- Heat advection should remain obstacle/no-flux blocked because it is transport by fluid motion.

For heat-only plant spontaneous combustion, a threshold just above boil (`0.9`) may be too permissive for play feel. If the desired behavior is “rare furnace-level self-ignition,” use a near-max threshold such as `0.98` and preserve legacy Fire×Plant contact burn separately if the user likes that behavior.

## Verification / relay timeout recovery

When Unity relay `initialize` succeeds and reports pipe connection / tool discovery, but **every** tool call (`Unity_RunCommand`, `Unity_GetConsoleLogs`) times out, classify it as editor/relay responsiveness blocked — not as proof that the code failed and not as a general “relay is broken” rule.

Good recovery sequence:

1. Try the intended verifier.
2. Try a minimal `Unity_RunCommand` probe.
3. Try a console-only tool call such as `Unity_GetConsoleLogs`.
4. If all tool calls time out after connection, stop long verifier loops, record the blocker, and ask for Unity editor reload/reopen before rerunning.
5. Preserve a source-verification artifact in the checkpoint directory so the user can see what was actually checked while runtime verification is blocked.

Do not claim Unity compile/runtime verification passed from source checks alone. Report the split explicitly:

- source/static checks passed;
- `git diff --check` status;
- Unity relay connects but tool calls time out;
- relay verification pending after editor responsiveness recovery.
