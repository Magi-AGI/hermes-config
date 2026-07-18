# Dirty worktree triage before Unity UI follow-up slices

Use when a Unity UI workstream has just merged a narrow PR but the original Unity/MCP worktree still contains unrelated dirty and untracked files, and the user wants to continue with either a HUD/gameplay fix or a visual-polish pass.

## Session-derived pattern

After merging a setup portrait reflow PR, the worktree still contained a large dirty batch:

- modified gameplay/HUD files (`GameController`, `BoardViewHud`, `MultiBoardLayout`, `MultiBoardPanZoom`, `StatusLog`, `LedgeYouPanel`);
- untracked runtime UI types (`BoardThumbStrip`, `LedgeTakebackPrompt`, `LedgeEndOfGamePanel`, `LedgeSkinCatalog` + `.meta` files);
- package/project settings/TMP drift;
- untracked design/reference import directories.

Read-only triage found `GameController` hard-referenced all four untracked types. That made the dirty HUD/endgame batch compile-coupled: landing only part of it would risk a non-compiling branch. A practice-HUD overlap fix also touched the same owner files, so it was not a clean next slice.

The setup visual-polish notes, however, lived in `LedgeSetupPanel.cs`, which was clean and did not reference the dirty/untracked types. That made a path-scoped visual-polish slice feasible, while deferring the HUD overlap until the coupled batch could be reviewed/landed or parked.

## Recommended triage steps

1. Snapshot from repo root:
   - `git status --short --branch`
   - `git diff --stat`
   - `git diff --numstat`
   - `git ls-files --others --exclude-standard`
2. Classify dirty files into groups:
   - coherent compile-coupled feature batch;
   - package/dependency drift;
   - project/editor settings drift;
   - generated asset noise;
   - untracked reference/import directories.
3. For untracked scripts, check whether tracked dirty scripts hard-reference them. If yes, treat them as one landing/review unit, not as optional extras.
4. Before choosing the next slice, ask: does the target file depend on the dirty batch? Is it already clean? Can it be committed path-scoped?
5. If a visual slice is isolated but screenshots would come from a dirty Unity runtime, make the environment decision explicit:
   - stash/park dirty WIP first, then restore later — cleanest but mutates user WIP and needs explicit consent;
   - use a clean sibling worktree — clean git, but Unity MCP may not be bound to that path;
   - use original dirty Unity worktree with strict path-scoped commit and explicit provenance — acceptable only when the dirty batch does not render on the target surface and Unity console is clean.
6. Route the environment decision through Claude/reviewers if reviewers disagree. Do not silently average a `clean worktree required` concern away.

## Guardrails

- Do not stash, clean, restore, or discard user WIP without explicit approval.
- Do not include package manifest/lock drift in UI polish; route package removals through the dependency-management workflow.
- Do not include `kit-import/` or similar design/reference imports in shipping PRs unless explicitly requested.
- If proceeding in a dirty original worktree for Unity MCP truth, checkpoint the provenance: base commit, edited paths, unrelated dirty batch present, and why the dirty batch does not affect the target screenshots.
- Stage/commit by exact path only, then prove PR scope with `git show --name-status HEAD` and `gh pr diff --name-only`.
