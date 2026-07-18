# Hyperon PLN Deep Dive Checkpoint 018 Lessons

Session: Hyperon Wiki finalization prep, 2026-07-04. This is a compact case reference for future public-wiki card-family review loops.

## Context

The agent resumed the `hyperon-wiki-meta-plan` triad workspace from a Magi Archive handoff and meta-plan card. The active branch was WS5 PLN Primer/Deep Dive, after Primer additions had been applied and verified. The next checkpoint was to decide whether the PLN Deep Dive needed restructuring.

## Triad outcome

Claude initially recommended a light cleanup/validation packet rather than a major restructure. Gemini approved with notes. Codex returned `changes_required`, and its blockers materially improved the plan:

- Do not move brittle implementation details (`~14 rules`, commit `7ffce05`) into Status unchanged unless freshly verified against current source. Safer resolution: drop those specifics from the parent and use a stable pointer to Status/Resources.
- Do not treat HTTP 200 as enough to close a human comment about a link/example. Verify exact URL casing and read enough of the target to know what the link actually resolves to.
- Do not assume a prior Primer update resolves an Anna-style comment until the live card is re-read and the exact additions are present.

Hermes verified:

- The Primer card live content contained the new on-ramp: `PLN is uncertain reasoning`, marble-bag STV explanation, Sam/FlyingRaven worked example, playground caveat, and AITP-25 link.
- `+Status and Resources+last_verified` contained exactly `2026-06-29`.
- Current `Status and Resources` used a broken lowercase Toothbrush URL: `toothbrush.metta` returned 404, while `Toothbrush.metta` returned 200. This gave a surgical fix for Anna's “does not lead to any page” comment.
- `pln-experimental` returned HTTP 200, but the review lesson is to avoid claiming more than link existence unless the page is read.

## Reusable pattern

1. Treat the handoff recommendation as a starting point, not as proof that all referenced state is current.
2. Ask Claude for a planning checkpoint first; do not draft exact edits until fresh raw reads locate current text.
3. Route Claude's plan to Codex/Gemini. A single concrete `changes_required` from one reviewer controls until resolved.
4. Independently verify reviewer blockers before state updates:
   - live-read any card whose update supposedly resolves a comment;
   - fetch exact public links, including case-sensitive GitHub paths;
   - read target content if usefulness/explanation is at issue, not just HTTP status;
   - read `+last_verified` content before using it as a status scaffold.
5. Send a resolution packet back to Claude with the verified facts. Require a `TRIAD_RESOLUTION` that revises the next edit-packet scope.
6. Keep human-comment resolution notes local unless the user explicitly approves public discussion-card replies.

## Exact edit-packet stance from this case

The resolved Checkpoint 018 scope became a light cleanup packet:

- preserve the Deep Dive lead conceptual anchor and Primer pointer;
- drop brittle rule-count/commit details from the parent unless freshly source-verified;
- fix broken GitHub URL casing for Toothbrush;
- only adjust `pln-experimental` wording if a target read shows the current label is misleading;
- only add a `git-import!` playground hedge if the child card frames the import as a run-now tutorial step;
- inspect Design History for brittle status claims, then either mark no-change or defer/include with Lake approval.

## Gemini session recovery note

Historical Gemini CLI note: a stored Gemini UUID could be invalid from the current project/workdir; in this case, `gemini --resume <old-id>` failed, but `gemini --list-sessions` from the triad state directory revealed the relevant reviewer session. Current claudetriad Gemini-lane transport is Antigravity `agy`: resume with `--conversation <conversation_id>` when known, but no list-sessions equivalent was found. If the agy conversation ID is lost/rejected, run a fresh fully self-embedded packet by explicit file path and record the continuity loss instead of silently claiming persistent reviewer context.
