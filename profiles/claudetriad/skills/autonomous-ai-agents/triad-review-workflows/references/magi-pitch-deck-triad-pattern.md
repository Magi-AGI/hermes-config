# Magi pitch deck triad pattern — strategy/deck workstreams

This reference captures a reusable pattern from a Magi AGI investor-deck session where the user explicitly asked to spin up a Claude-led deck-development loop with Codex + Gemini reviewers before continuing strategy work.

## When to apply

Use this when a deck/strategy task requires controlled framing, investor logic, or public/private claim calibration — especially when the user expects a Claude-led triad rather than single-agent synthesis.

## Minimal packet contents

A deck-strategy triad packet should include:

- Workstream name and mode: usually `read-only strategy/drafting analysis` until approval.
- Governing brief/card links and any locked lines/constraints.
- Attachment paths and extracted text paths for PPTX/PDF/deck assets.
- Transcript excerpts or meeting notes that explain team disagreements.
- Current conversation decisions and unresolved user concerns.
- Explicit forbidden drifts, e.g. distribution-platform prominence, overclaiming live tech, unsupported stats.
- Required output schema: `TRIAD_CHECKPOINT`, `TRIAD_REVIEW`, then `TRIAD_RESOLUTION` if reviewers require changes.

## Reviewer prompts that worked

Ask Gemini/Codex to challenge:

1. Whether the problem framing rings true for industry insiders or is too abstract.
2. Whether TAM/market logic is credible without slipping into a forbidden thesis.
3. Whether the enterprise-value/franchise chain supports a venture-scale case or remains too niche.
4. Unsupported stats, apples-to-oranges comparisons, and unverified current-state claims.
5. Cleaner alternate formulations and exact claims to cut/soften.

## Useful resolution pattern

If reviewers return `changes_required`, send both reviews back to Claude and require a `TRIAD_RESOLUTION` with:

- `consensus_summary`
- `final_recommended_slide_2` or equivalent artifact section
- `version_b_market_logic` / market logic
- `franchise_engine_logic` / enterprise-value chain
- `claims_to_cut_or_soften`
- `spine_changes` or affected artifact sections
- `open_questions_for_user`

## Magi deck-specific lessons

These are session-specific but illustrate general pitfalls:

- Do not let an active `claudetriad` profile imply a triad actually ran. Verify actual Claude/Gemini/Codex outputs before claiming consensus.
- For investor decks, reviewers should flag not only copy issues but also market-methodology mismatches. In the Magi session, horizontal TAM aggregation was inappropriate for a Version B studio/franchise pitch.
- Avoid apples-to-oranges retention comparisons. If cohorts differ materially, use the stat only as internal intuition or replace it with better evidence.
- Keep abstract terms out of slide headlines when investors need immediate comprehension. Define them in body copy after a concrete role/problem is established.
- Use category breadth as validation of a problem, not as a claim that the company addresses or aggregates every adjacent market.
- For franchise decks, make the causal chain explicit: architecture/runtime + world grammar + player models + shared canon/content compounding.
- Any current-vs-future technical distinction should be explicit on the “what’s live” slide or equivalent proof slide.

## Safe user-facing summary shape

After the triad runs, report:

- Which CLIs/agents ran and where logs/state were saved.
- Whether reviewers approved or required changes.
- The consensus recommendation.
- Claims to cut/soften.
- Affected slides/sections.
- Open decisions or sourcing needs before investor use.

Do not present reviewer output as verified fact. Treat it as consensus analysis and separately verify source-sensitive stats before publication.
