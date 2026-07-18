# MORK exact-edit readiness and decision-gate lessons

Session pattern: Hyperon Wiki MORK / MeTTa Optimized Reduction Kernel checkpoint 020→021.

## When to use

Use this reference when a public wiki card family has already had first-pass triad review and the next step is **exact edit preparation**, not immediate publication. It is especially useful when target cards mix `Published` roots, included `RichText` subcards, and description/default subcards with ambiguous routing.

## Read-only readiness packet before exact edits

Before asking Claude for old_string/new_string pairs, package a READ checklist that makes the packet self-contained:

1. Raw target card bodies for every card likely to change.
2. Rendered checks for raw HTML artifacts that may or may not surface in the public view (nested anchors, stripped IDs, Decko inclusions).
3. Family-wide stale-string inventory for key claims and renamed cards.
4. Current source checks for load-bearing implementation facts, but only claim exactly what was checked.
5. Routing map by card type: `Published`, included `RichText`, `description`, `+last_verified`, proposal children.
6. Explicit user-decision defaults for routing, citation inclusion, and optional/deferred edits.

For MORK, this caught:

- `8-member` / `8-crate` stale workspace claims after `linalg/` made the workspace 9 members.
- stale evergreen HEAD SHA `4cef6f7`, which should be removed rather than replaced with another brittle SHA.
- stale `MORK Full+Status and Resources` links after the live path became `MORK Deep Dive+Status and Resources`.
- malformed triple-nested file-line anchors such as `MorkDB.cc:268` and `morkspaces.pl:7`.
- unverified “compiles on nightly” wording, which needed softening to a toolchain requirement.
- description-card overclaims: promotional speedup ranges, sector deployment examples, and active WASM/sinking implementation claims.

## Reviewer loop for exact packets

Treat the exact packet as reviewable artifact:

1. Claude drafts the exact old_string/new_string packet.
2. Codex reviews for blocking wording/source/old_string safety.
3. Gemini reviews broad inventory completeness and whether user decisions are sufficient.
4. If either reviewer returns `changes_required`, route both reviews back to Claude for `TRIAD_RESOLUTION` before presenting to the user.
5. If Claude’s resolution changes only one sensitive edit, a narrow single-edit reviewer follow-up is enough; do not reopen the whole packet unnecessarily.

MORK example: Codex blocked three issues in Claude’s first exact packet:

- claiming “per project README” when the README had not been read;
- using absolute absence wording like “not yet evidenced in committed code” instead of source-scoped “not found as integrated runtime features in this review”;
- replacing stale WASM prose with present-tense “supports/can delegate” sinking claims without current implementation evidence.

Claude revised MORK-001, MORK-010, and MORK-013; Gemini aligned on the README risk; a final Codex light follow-up approved the revised MORK-013 Decko link.

## User-facing decision packet

Do not dump the whole exact packet into chat. Save the full packet locally and present a compact approval gate with plain-text choices:

- Q6 route for ambiguous `RichText` subcards: direct `update_card` by precedent vs `+proposal` conservatively.
- Q7 optional risky paragraph: apply revised/source-scoped wording now vs defer.
- Q8 citation gate: include only if the user confirms the specific source is intended; otherwise apply no-citation wording.

Use the format `Q6=A/B, Q7=A/B, Q8=A/B` and include a recommendation for each. The user profile notes that picker-only choices may be invisible, so always render visible plain-text options.

## Exact-edit preflight before any write

After approval and before writing:

- Count every old_string against the current raw target card; require exactly one match.
- Verify entity forms: UTF-8 arrows, em dashes, smart quotes, `&ldquo;`/`&rsquo;`, and Decko inclusion syntax.
- Locally project replacements before remote writes and scan for forbidden/stale phrases.
- For `Published` roots, create/apply the approved `+proposal` route rather than directly mutating the card unless the user explicitly approved direct canonical edits.
- Do not update `+last_verified` for copy/link/status-wording cleanup unless a fresh status verification was actually performed.

## CLI/session notes from this pattern

- Historical Gemini CLI note: persistent session IDs could be project/workdir scoped. If `gemini --resume <id>` said no previous sessions, the recovery move was to list sessions from both the repo workdir and triad state directory, then resume the relevant repo session. Current claudetriad Gemini lane uses Antigravity `agy`: resume with `--conversation <conversation_id>` when known; there is no verified list-sessions equivalent, so lost/rejected IDs require a fresh fully embedded review packet plus an explicit continuity-loss note.
- For Python extraction scripts run from Git Bash, use native Windows paths (`C:/Users/...`) with `pathlib`, not MSYS `/c/...` paths. `/c/...` can be interpreted as a UNC-like path by Windows Python.
- For very large agy packets, use explicit packet-file paths; direct stdin to agy timed out in verification. If one dispatch path terminates empty, run a tiny session smoke test before retrying the full packet by path.
