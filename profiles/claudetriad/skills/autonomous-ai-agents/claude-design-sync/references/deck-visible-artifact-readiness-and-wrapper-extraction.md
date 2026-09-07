# Deck visible artifact readiness and DesignSync wrapper extraction

Use when Claude Design has produced a new hosted deck fork and the control room must decide whether it is safe for Lake/manual review.

## Pattern

1. **Record the design-lane paste-back verbatim.** Treat a pasted `TRIAD_DESIGN_REVIEW` as an official reviewer artifact, but not as proof that the remote file actually exists or that the parent was untouched.
2. **Ask Claude lead for a read-only pull/audit.** Require DesignSync read-only calls only (`get_project`, `list_files`, `get_file`) and a declaration that no `finalize_plan`, `write_files`, or `delete_files` was called.
3. **Extract raw HTML from Claude Code tool-result wrappers.** DesignSync `get_file` evidence may be stored under `.claude/projects/.../tool-results/toolu_*.txt` as a JSON response wrapper, not as raw HTML. Parse JSON and write the `.content` field to the local artifact path before hashing or auditing. Hashing the wrapper is meaningless.
4. **Run Hermes-side structural and string checks before reviewer routing.** At minimum: UTF-8 byte size, sha256 of extracted artifact, slide/section count, `data-speaker-notes` count, empty-note check, retired/banned string counts across full HTML, required-exception counts/placement, and positive anchors for the requested face/notes/alt fixes.
5. **Do character-level source diffs for mechanical narration rebases.** Anchor/string sweeps are not enough: they can miss a one-label or one-sentence drift while all required phrases are present. For a closed range such as S1–S6, parse `data-speaker-notes` and compare each slide's notes to the source section at raw-character level. Classify intentional label fixes separately from true drift, but do not let a "verbatim" claim pass if any character differs.
6. **Route the audit to Codex before Lake.** Ask Codex to adjudicate known deltas explicitly rather than merely re-running the same checks. Typical questions: whether a presenter-safe note label can be accepted for manual review despite non-verbatim source mismatch; whether a deferred slide-introduction ruling is a blocker; whether visual legibility remains a Lake/manual gate.
7. **Route Codex notes back to Claude lead for the Lake-facing handoff.** Hermes should not author the final readiness prose in triad mode. Ask Claude to resolve each Codex note and say `ready_for_lake_manual_review`, `needs_design_fix_before_lake`, or `needs_user_decision`.

## Readiness language

- `ready_for_lake_manual_review` is not `canonical`, `final`, or `locked`.
- Keep the previous blocked fork blocked until Lake review says otherwise.
- Surface nonblocking notes plainly so Lake knows what to watch during manual review.
- If source and deck diverge intentionally (for example a deck-safe label replacing Markdown-only wording), record that one side must move before canonical promotion: either amend the source to match the deck or revert the deck to exact source.

## Pitfalls from CP093–CP108

- A Design claim that notes were rebased "VERBATIM" can be substantively true but character-level false. Reviewer value came from catching exactly one S6 dataset-gate label mismatch that anchor sweeps would have missed.
- A retired/banned string count of zero can be correct while a prior ruling is only half-executed. Example: removing MAGUS/HERMES from S7 while deferring their S9 introduction. Record this as deferred, not satisfied.
- Search hits can mislead when words are split by markup. Inspect rendered/HTML context before reporting title-casing defects.
- Markup presence is not visual legibility. S6 chart honesty captions and S11 rosters still need rendered/manual inspection even after source audits pass.
- Treat main deck HTML and standalone/self-contained bundles as separate artifacts. Claude Design may create a standalone even when its paste-back says it did not. Always list files and quarantine any undeclared standalone until audited separately.
- DesignSync `get_file` can truncate large standalone bundles at 256 KiB before the embedded deck template. A sweep over that wrapper fragment is not evidence that the standalone is clean; report it as unaudited/unavailable, not PASS.
- Positive anchors can live in `data-speaker-notes` attributes. Decode and include speaker notes explicitly before declaring a required line missing; otherwise a face-text-only parser can create false failures.

See `references/cp105-cp108-standalone-and-main-artifact-audit.md` for the full CP105–CP108 case study and recommended main-vs-standalone reporting language.
