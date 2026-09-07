# Deck Design addendum after an approved handoff

Use this when a deck handoff is already uploaded and verified in Claude Design, but Lake gives a governing correction before materialization.

## Pattern

1. **Do not automatically re-upload.** If the existing prefix already contains the full assembled source and the correction is an instruction layer (audience, chrome lineage, terminology, subtitle, build gate), a pasteable addendum can reference the verified prefix.
2. **Record the correction locally first.** Save Lake's exact text in a checkpoint so the addendum is traceable.
3. **Have Claude lead author the addendum.** In claudetriad mode, Claude should write the substantive Design prompt; Hermes performs relay/state/verification.
4. **Name what changed and what did not.** Examples:
   - changed: visual lineage, subtitle, terminology, slide-count stance, voice-pass gate;
   - unchanged: previously approved structural hierarchy notes, overclaim guards, hard claim gates, source prefix.
5. **Use exact user wording when requested.** If Lake says to use a provisional subtitle verbatim, put that exact line in the Design prompt and instruct Design not to smooth or substitute it.
6. **If Lake waives pre-build voice pass, state the artifact status.** Tell Design to build a provisional deck for manual review, not final investor-send copy.
7. **Ask for a build-result block.** Require artifact path/title, slide count, rendered subtitle, additions/merges, deviations, notes not honored, and recommended next action.
8. **After pasteback, verify/pull separately.** Treat Design's self-report as a handle to verify when possible; run a visual/source audit before saying the artifact is ready for Lake manual review.

## Prompt skeleton

```text
Build addendum for <deck>. You have the assembled source already uploaded at <prefix>. This addendum finalizes the build gate. Please generate the deck now as a provisional artifact for Lake's manual review, not final investor-send copy.

Governing framing: <audience/emphasis>. <what is proof only>.

1) Subtitle, verbatim: "<exact user line>". Do not substitute or smooth it.
2) Mantra/chrome/terminology decisions...
3) Preserve prior structural notes and hard gates...
4) Slide count stance...

Return:
TRIAD_DESIGN_REVIEW
reviewer: Claude Design
verdict: built | built_with_notes | blocked
artifact_path: ...
artifact_title: ...
slide_count: ...
subtitle_rendered: ...
deviations_or_additions:
  - ...
notes_not_honored:
  - ...
recommended_next_action: ...
END_TRIAD_DESIGN_REVIEW
```
