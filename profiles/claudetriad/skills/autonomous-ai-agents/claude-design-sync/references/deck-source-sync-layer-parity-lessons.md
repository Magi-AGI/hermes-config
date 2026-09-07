# Deck source-sync, layer parity, and side-by-side gates

Use this reference for investor/strategy deck handoffs where face copy, speaker notes, hidden metadata, alt text, and design-review artifacts can drift independently.

## Durable lessons

1. **Adjacent stale notes usually indicate fork inheritance.** If S1-S6 or another contiguous range all carry old notes, classify it as a fork-inheritance leak first, not six separate editorial mistakes. Rebase the whole affected range from the live source of truth before doing per-slide copy fixes.
2. **Absence checks are permanent gates.** Checking that the new/replacement line is present is not enough. Also scan every artifact layer for retired text that should be gone. A half-applied fix is still blocking.
3. **Layer parity for rulings.** When Lake rules on a copy/scope issue, apply it to every relevant layer in the same edit: face, notes, alt text, hidden metadata, handoff files, and design prompts. One-layer rulings reproduce the half-fixed failure class.
4. **Record deliberate amendments, not just final text.** If a ruling intentionally splits or changes a previously accepted patch, log the reason in the ledger so future reviewers do not misread it as drift.
5. **Hold judgment-bearing notes until side-by-side review.** Do not rebase an unreviewed draft into a user-visible deck simply because the surrounding range is stale. For slides needing Lake's ear, paste/export the actual draft text for side-by-side review and keep that slide's notes held until ratified or amended.
6. **Separate mechanical rebases from judgment gates.** A closed live-source range can rebase in parallel with open side-by-side gates. Mark the held slide explicitly so the mechanical rebase does not smuggle in unreviewed copy.
7. **Positive face findings still matter.** A notes rebase failure does not mean the face layer is globally bad. Preserve verified-good face elements while fixing source-sync failures.

## Lake-readiness audit additions

Before any deck artifact reaches Lake, include:

- live-source timestamp/card handle used for the rebase;
- notes diff vs live source and face diff vs rulings ledger;
- presence + absence scan for retired lines;
- layer-parity declaration: which layers were checked and which were not;
- open forks/gates enumerated in the handoff note;
- explicit list of deliberate amendments vs regressions;
- Codex/reviewer re-check status or no-verdict/waiver status.

## Decision-gate wording pattern

When a gate has options, present them in plain text and record the choice exactly:

```text
Gate: <slide/topic>
A) <option and consequence>
B) <option and consequence>
Recommendation: <A/B> because <one sentence>
Honest cost: <one sentence>
Layer scope: applies to <face/notes/alt/metadata/etc.>
Ledger note: record as <deliberate amendment/regression fix/open fork>
```

## Side-by-side paste pattern

For a draft awaiting Lake's ear, paste the actual draft block, not just a summary. Prepend a short warning when historical text contains stale gates that have since closed:

```text
Below is the staged draft for side-by-side. Note: this is the exact historical block, so its remaining-gates section may name gates that have since closed. Current state is governed by the latest decision ledger.
```
