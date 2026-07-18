# Unity UI fourth-lane PR follow-up lessons

Use this when a Unity UI follow-up is small, visual, and needs the Claude/Gemini/Codex triad plus Claude Design as the fourth lane.

## Pattern: narrow follow-up after a merged PR

1. **Keep the follow-up branch scoped to one visual problem.** If there is unrelated local dirt, do not broaden the branch to include it. Prove `origin/main...HEAD` is self-contained before pushing.
2. **Use the original Unity worktree when screenshot truth matters.** A clean worktree may be safer for code isolation, but if the open Unity editor and MCP relay are bound to the original worktree, use the original worktree and enforce path-limited staging/commit.
3. **Split owner-file conflicts early.** If the next requested fix belongs to dirty/untracked files, defer it and fix only the clean owner file. Record the blocked follow-up explicitly rather than mixing partial local work into a visual PR.
4. **Upload a Claude Design handoff before package/commit when the change is visual.** Include before/after screenshots, landscape/regression screenshots, route-cleanup screenshots, and a strict design-review prompt with `TRIAD_DESIGN_REVIEW` schema.
5. **Treat Claude Design approval-with-notes as mergeable only if notes are explicitly nonblocking.** Carry notes into the PR body/follow-up list instead of expanding the branch late.
6. **After design approval, run final micro-verifications before commit.** For responsive layout changes this means a round-trip resize while the panel remains open, a breakpoint-boundary probe, console clean, PlayerPrefs restore, and `git diff --check` on the intended file.
7. **If Claude Code hits `error_max_turns` after doing work, inspect actual state.** Check screenshots, `git status`, JSON subtype, and send a no-tools status prompt before deciding whether to continue, commit-only, or retry.
8. **Open the PR only after proving the diff.** After push/PR create, run `gh pr diff <n> --name-only`, PR stats, mergeability, and checks. Dirty local files can remain if excluded from `origin/main...HEAD`.

## Claude Design copy/paste prompt shape

Use a short prompt the user can paste into Claude Design:

```text
Review the uploaded handoff at:

handoff/<topic-version>/

Use the included prompt and screenshots as the visual source of truth. Focus only on visual/design quality, not Unity runtime correctness. Check hierarchy, density, legibility, accessibility/touch targets, consistency, and regressions. Return:

TRIAD_DESIGN_REVIEW
reviewer: Claude Design
verdict: approve | approve_with_notes | changes_required | blocked
visual_blocking_issues:
  - ...
visual_non_blocking_issues:
  - ...
hierarchy_density_accessibility_notes:
  - ...
design_system_or_brand_fit:
  - ...
recommended_visual_verifications:
  - ...
questions_for_claude:
  - ...
END_TRIAD_DESIGN_REVIEW
```

## PR body should preserve scope

Include:

- exact branch and commit;
- exact PR diff file list;
- Unity MCP binding and console status;
- runtime screenshots/audits;
- Gemini/Codex/Claude Design verdicts;
- explicit carry-forward list for nonblocking design notes;
- note that unrelated dirty local files are excluded.
