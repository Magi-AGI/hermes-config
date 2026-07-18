# Ledge Wheel / Game-Design Triad Pattern

Use this reference for delicate game-design work in the Magi/Ledge Wheel wiki where the task is conceptual refinement rather than code or public-card editing.

## Trigger

Use this pattern when Lake asks for help refining Ledge Wheel cycles, color-pair vocabulary, emotion/ideal/role/element taxonomy, or future Magic/Nature/Tech aligned cycles, especially when he asks to "start the triad" or get Claude/Gemini/Codex input.

## Source-read order

Before asking the triad for proposals, gather enough structural context that reviewers can challenge drift rather than re-derive the whole model:

1. Immediate handoff card(s) and the live working card section (for example, Emotion Cycle Open Work).
2. The relevant color cards; color cards outrank cycle text and word-banks.
3. The **Cycles hub** and core subcards: Attribute, Modalities, Expressions, Role, Element, Ideals, Dimensional, Divine Aspects.
4. Expression-cycle handoffs / WIP cards when future Magic/Nature/Tech cycle analogies matter.
5. Older brainstorms only as word-banks; do not let recency overrule card authority.

If the user asks whether broader cycle context was pulled and it was not, say so directly and pull it before drafting further.

## Packet shape for game-design checkpoints

Keep packets read-only and proposal-first unless Lake approves exact wiki writes. Include:

- Trust hierarchy (color cards > cycle body > live Open Work > word-banks).
- Locked model / do-not-rederive constraints.
- Current user reframes and open decisions.
- Broad cycle constraints that materially affect the current vocabulary problem.
- A request for compact proposals plus explicit questions for Lake.

For reviewer packets, ask Gemini/Codex to check:

- whether cycle geometry is being overclaimed;
- whether terms are felt/emotional vs states, traits, virtues, faculties, or statuses;
- whether color-card authority is preserved;
- whether locked slots are being casually reopened;
- what exact user decision is needed before any wiki update.

## Pitfall: charge is not heat

A recurring Ledge Wheel vocabulary trap is to treat Lake's "full emotional charge" directive as "make the term hotter." Do not do that.

- **Charge** = intensity of felt affect / stakes / grip.
- **Heat** = arousal-temperature, often associated with Rha/Dau-style hot expression.
- A Pfi/Quae/Vei emotion can be cold, sharp, icy, suspenseful, or tense while still being fully felt and high-charge.
- Ohm is the zero-charge absence; Pfi is a living color that can carry high-charge cold feeling.

For Emotion Cycle Pass 2, the robust filter is **felt affect vs. standing state/trait/virtue/cognitive faculty/status**, not "hot vs cold." Mirror-symmetry is a diagnostic, not proof that both poles must share the same temperature or arousal.

## Example from Emotion Cycle slot 15

For Wim+Pfi, color-card authority fixed the War/Peace identity and kept Dau+Wim as Courage/Fear. The stronger candidates after triad review were:

- cold-charge direction: **Suspense / Tension** ↔ Anxiety;
- hot-risk direction: **Thrill / Exhilaration** ↔ Anxiety.

Terms like Confidence, Assurance, Poise, Nerve, Daring, Audacity, and Conviction risk falling back into states, traits, virtues, or ideals rather than momentary felt affect.

## State management

Record the workstream under `profiles/<profile>/triads/<slug>/` with packet/review/resolution files and actual CLI session IDs. If a terminal multiplexer is unavailable, it is acceptable to preserve persistence via CLI resume/session IDs in `state.json`; do not pretend an active triad exists until Claude, Gemini, and Codex have actually produced outputs.
