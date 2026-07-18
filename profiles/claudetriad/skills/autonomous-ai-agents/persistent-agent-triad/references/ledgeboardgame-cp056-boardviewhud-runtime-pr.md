# LedgeBoardGame CP056 — BoardViewHud runtime + PR finalization lessons

Session pattern: narrow Unity UI slice for `BoardViewHud.cs` + `StatusLog.cs`, with Gemini/agy explicitly waived by Lake and Codex closure required.

## Runtime verification lessons

- For BoardViewHud/Comparison-mode checks, do not use active `BoardPresenter` count alone to decide whether a multi-seat state was created. In Comparison mode, non-slot boards can be hidden while still present in the game state.
- Prove 6-seat state with state-level evidence such as `GameController.PlayerCount`, `_gameState.Boards.Count`, serialized/runtime seat count, or `FindObjectsByType<BoardPresenter>(FindObjectsInactive.Include)` showing all board presenters. Then separately report how many are active in hierarchy.
- If active presenters report `2` in a 6-seat Comparison run, classify it as expected hiding behavior only after state-level evidence proves six seats/boards exist.
- For top-right BoardViewHud layout acceptance, combine runtime RectTransform metrics with pixel spot-checks. Metrics should cover root panel, `SectionLabel`, toggle, `ComparisonControls`, `OpponentLabel`, prev/next widths, and `HorizontalLayoutGroup.childControlWidth`.
- Visual screenshot checks should confirm the image is actual gameplay/comparison, not title/lobby, and that `BOARD VIEW`, the toggle label, and `< Board N >` row are visible without clipping.
- If Unity Editor GameView portrait sizing is unreliable/no-op, record portrait/narrow as an explicit optional follow-up rather than burning turns. Codex accepted landscape 2-seat + 6-seat runtime evidence as merge-ready when portrait risk was disclosed.

## Source/review lessons

- `StatusLog` TMP obsolete wrapping warnings can be closed by replacing deprecated `enableWordWrapping` with `textWrappingMode = TextWrappingModes.Normal`; verify console has no `StatusLog.cs` / `enableWordWrapping` / `CS0618` after compile/runtime.
- For tiny comment-only reviewer notes, a no-tools Claude checkpoint plus quick Codex closure is enough; avoid widening the source diff.
- Hard-excluded class names can appear accidentally in explanatory comments and then trip literal forbidden-symbol grep. Reword comments to describe the convention rather than naming excluded files/classes.

## Commit/PR finalization lesson

- If a Claude Code commit/PR packet allows only `Bash,Read`, do not instruct Claude to create the PR body through Claude's `Write` tool. Either allow `Write` for a temporary PR body file, or explicitly require a Bash-created temp file / stdin body (`printf`/here-doc within `Bash`, or `gh pr create --body-file -`).
- Treat Claude `error_max_turns` after commit/push/PR as partial state, not failure. Immediately read back `git status`, `git log -1`, upstream SHA, and `gh pr list/view` before retrying. In CP056 the commit, push, and PR succeeded even though the final Claude result was `error_max_turns` caused by repeated denied `Write` attempts for `.cp056-pr-body.md`.
- Final verification after PR creation should include: PR URL/number/state/draft/mergeable, commit SHA, branch upstream equality, committed file list, `gh pr checks`, and local status showing only known unrelated untracked dirs.
