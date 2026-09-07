# Deck handoff open-decision and stale-source scan

Use this pattern when staging a narration-bearing or finance/source-aligned deck package for Claude Design.

## Problem this prevents

A Claude-authored handoff bundle can be internally coherent but still upload-facing unsafe when it carries old process markers such as `NEEDS LAKE PICK`, `Lake's call`, `two open items`, or verbatim stale replacement blocks. Those markers are useful during triad drafting, but if they reach Claude Design they can cause the hosted design lane to treat already-ratified choices as open or copy retired text.

## Safe staging pattern

1. **Record the latest Lake decision first.** Create a small checkpoint that states which choices are now ratified and which are still genuinely open.
2. **Ask Claude lead for a bundle revision if needed.** If the first bundle contains stale open-decision markers, do not upload it and do not manually improvise substantive prose. Route a focused packet back to Claude lead: remove stale open-pick language, present ratified choices as locked for this pass, and keep any newly surfaced consequence as a review item rather than a blocker.
3. **Scan upload-facing files before upload approval.** Look for:
   - `NEEDS LAKE PICK`
   - `Lake's call`
   - `two open items`
   - `explicitly open`
   - `not previously ratified`
   - old replacement text that includes retired figures or stale instructions
   - stale consensus claims such as `full triad consensus` when a reviewer was waived/no-verdict
4. **Classify hits.** Retired figures may appear in explicit guardrail/checklist contexts (`must not appear`, `search for zero hits`) but should not appear in the latest-source copy as candidate text. Open-decision language is blocking unless it names a truly unresolved decision.
5. **Only then ask for upload approval.** The user should approve the exact external DesignSync scope only after local staging, manifest/hash generation, and stale/open-marker scan are clean.

## Approval separation

Keep these approvals distinct:

- local mechanical staging overwrite inside the handoff folder;
- read-only DesignSync prefix probe;
- external upload/write to Claude Design.

Do not treat approval for one as approval for the others.
