# Hyperon Wiki Exact-Packet Review Dispatch Addendum

Source: MORK Deep Dive Packet B review, checkpoint 031.

## Split broad exact-packet requests

When a Claude exact-edit request spans a Published root reorder, tags, formal rendering, and guidelines, it may time out or produce an unwieldy packet. Split by surface instead of retrying the same broad prompt:

1. Root structural rewrite only.
2. Tag + small formal/rendering edits.
3. Editorial Guidelines only.

Then combine the parsed edits into a single review packet if they are independent and preflight cleanly.

## Parser pitfalls

Claude checkpoint text may include `review_questions` entries with IDs like `RQ-B1-1` that look like edit list items. When extracting machine-checkable edits, parse only the `edits:` block and restrict accepted IDs to the expected edit prefix (for example `MORK-B`). Verify every parsed edit has card name, card ID, old_string, and new_string before preflight.

## Reviewer fix workflow

If Codex returns `changes_required` for exact wording but otherwise says ready-after-fixes:

1. Apply the requested wording fixes to the parsed JSON edit file, not to the live wiki.
2. Re-run saved/live old-string preflight; old_strings should remain unchanged unless Codex requested an old_string change.
3. Run a dry-run that projects post-checks before any write.
4. Record the reviewer fix in checkpoint logs/state so the final applied packet differs traceably from Claude's first draft.

## State evidence

Gemini may approve while Codex requests small wording changes. Do not average the verdicts; treat the concrete changes_required items as blockers, fix them, and then proceed only after the corrected packet passes preflight/dry-run.
