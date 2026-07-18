# Transcript-driven deck handoff pattern

Use when a read-aloud review transcript materially changes deck/narration readiness, but the raw transcript is private or too noisy for Claude Design.

## Trigger

- A prior clean narration/design handoff exists, but later read-aloud/review material changes the story, slide jobs, or visual explanation needs.
- The next action is a Claude Design pass or design-review handoff, not final canonical copy.
- Raw transcript/reviewer material should not be uploaded to hosted design surfaces.

## Pattern

Stage a **new non-overwriting local handoff package** instead of mutating the old prefix or exposing transcript source.

Recommended files:

```text
README.md
transcript-updated-narration.md
design-constraints.md
visual-brief.md
design-review-prompt.md
preview.html
manifest.json
```

Optional checkpoint index:

```text
checkpoints/<NNN>_transcript_driven_design_handoff_staged.md
```

## Content split

- `transcript-updated-narration.md`: sanitized, transcript-informed working narration. Label as **not canonical final copy** if Lake read-aloud / triad gates remain open.
- `design-constraints.md`: locked strategy and claim rules; layout open, claims not open.
- `visual-brief.md`: the actual visual problem Design must solve, including static-vs-live reveal needs.
- `design-review-prompt.md`: asks for a structured `TRIAD_DESIGN_REVIEW`; forbid raw transcript exposure and invented proof.
- `preview.html`: rough reading surface only, not final deck design.
- `manifest.json`: file sizes/hashes and status such as `local_staged_not_uploaded`.

## Hygiene and verification

Before telling the user the handoff is ready:

1. Scan design-facing files for raw transcript filenames, local transcript paths, segment metadata (`segments`, `word_segments`), process markers, or other private-source leakage.
2. Confirm the package is local-only unless the user explicitly authorized DesignSync upload.
3. Use a new non-colliding upload prefix if uploading later, e.g. `handoff/<deck>-cpNNN-transcript-visual-brief/`.
4. Record open gates separately: read-aloud approval, reviewer no-verdicts, instrument/finance blockers, or unsettled slide placement decisions.

## Magi pitch-deck example lesson

For the Magi pitch deck, transcript review made the earlier narration-only handoff stale because the design problem shifted: the deck needed to visually connect Ledge, GAIA, Inkling, and Gods Game before the ask.

Useful distilled relationship map:

```text
Ledge board-game demo  -> Bridge-funded grammar/play-surface proof
GAIA Phase 1           -> Bridge-funded inspectable architecture proof
Inkling                -> Seed-stage consumer reach + modeling proof path
Gods Game              -> long-term flagship destination, not shipped today
```

Design should make these read as one thesis, not four unrelated products. The ask slide should feel inevitable because the viewer already understands why Ledge + GAIA are the next evidence gate.
