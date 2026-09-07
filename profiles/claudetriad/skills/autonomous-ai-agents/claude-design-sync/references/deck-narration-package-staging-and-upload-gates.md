# Deck narration package staging and upload gates

Session pattern distilled from a Magi pitch-deck CP091 handoff.

## When to use

Use this when a deck/design artifact is blocked by stale narration, inherited speaker notes, or face-copy regressions, and the next step is a Claude Design/manual-review handoff rather than directly editing the visible deck.

## Pattern

1. **Close judgment gates before rebasing notes.** If a slide has a side-by-side narration gate, do not rebase that slide's notes from an agent recommendation alone. Record the user's explicit ratification/amendment, including exact wording option, layer scope, and whether the change is a deliberate amendment rather than drift.
2. **Stage a source package, not a replacement deck.** Put the current narration, design brief, decision ledger, manual-review checklist, source map, design prompt, and manifest in a new local handoff folder. State that the current visible fork is blocked/not user-ready and that the package is source material for Design's next fork, not a replacement for existing root deck files.
3. **If Claude Code cannot write the handoff files, preserve authorship without stopping.** Ask Claude for a no-tool/no-write complete file bundle (for example JSON mapping filenames to content), then let Hermes mechanically materialize those files in the approved handoff directory and generate the manifest. Record that Hermes performed mechanical transport only; Claude remains author of the substantive content.
4. **Generate and verify a manifest after materialization.** Include sha256, byte count, and line count for every file; then re-read and verify the manifest against bytes on disk.
5. **Scan by context, not raw count.** Handoff packages often need to mention forbidden or retired strings in prohibition/checklist/removal-instruction sections. Do not fail a package merely because a retired string appears. Classify each hit as active narration/face copy vs. guardrail/checklist/source-map context. Active-copy hits are blockers; guardrail-only hits are expected. One valid exception may exist when a formerly misplaced line is now intentionally active on a different slide — state that explicitly.
6. **Run DesignSync read-only prefix probe before approval.** Verify the project ID, editability, and that the proposed prefix has zero files. Do not call `finalize_plan` or `write_files` during the probe.
7. **Beware parallel stale notes.** If the read-only prefix probe runs while local materialization is still happening, its response may say the local staging directory is empty. Supersede that note with a later direct local glob/manifest audit; do not treat the whole prefix probe as invalid if the remote-collision facts are still read-only and current at probe time.
8. **Ask for exact upload approval in plain text.** Include project ID, prefix, exact file list, no-overwrite policy, `deletes: []`, pre-write recheck, and post-write verification. Offer explicit options such as `APPROVE CP091 UPLOAD`, `LOCAL ONLY`, `CHANGE PREFIX: ...`, and `PAUSE` because UI choice widgets may be invisible.

## Design-facing package checklist

- `README.md` — non-authoritative index, target project ID, suggested remote prefix, status local-staged/not-uploaded.
- `01-LATEST_NARRATION_*_USE_THIS.md` — clean narration source for the closed slide range; no stale remaining-gates text.
- `02-DESIGN_BRIEF_AND_FIX_REQUEST.md` — exact layer fixes, open gates to mark rather than resolve, hard prohibitions, no overwrites/deletes.
- `03-DECISION_LEDGER_AND_OPEN_GATES.md` — closed decisions, deliberate amendments, unresolved gates, missing-reviewer/no-verdict status.
- `04-LAKE_MANUAL_REVIEW_CHECKLIST.md` — checks before any user-ready claim.
- `05-SOURCE_MAP.md` — provenance without quoting retired strings unless absolutely necessary and labelled historical.
- `design-review-prompt.md` — prompt asking Design for the next visible fork and a structured design review.
- `manifest.json` — generated after all files exist.

## Upload gate wording template

```text
Nothing has been uploaded. Exact proposed scope:
- Project: <project-id> (<project-name>)
- Prefix: <non-colliding-prefix>/
- Files: exactly <N> files: <list>
- Overwrites: none — abort if any target exists
- Deletes: []
- Before writing: re-check the prefix and abort if anything appeared
- After writing: verify exactly those <N> paths and no extras/deletes

Reply with one:
- APPROVE <LABEL> UPLOAD
- LOCAL ONLY
- CHANGE PREFIX: <new prefix>
- PAUSE
```
