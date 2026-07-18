# LedgeBoardGame cp029 portrait setup follow-up lessons

Session class: post-merge Unity UI follow-up where Claude Design is a fourth visual lane and the live Unity MCP editor is attached to a dirty original worktree.

## Worktable decision

When the running Unity editor/MCP relay is bound to the original worktree, prefer an in-place scoped branch over a clean sibling `git worktree` for screenshot-truth tasks. A clean worktree can be source-clean but visually stale if Unity is still running the original path.

Split targets by dirty-file ownership:

- Clean target example: `LedgeSetupPanel.cs` was clean and could be fixed on `feat/ledge-portrait-polish` with scoped staging.
- Dirty-owned target example: practice portrait HUD overlap was blocked because owner files (`BoardViewHud.cs`, `MultiBoardLayout.cs`, `GameController.cs`, `BoardThumbStrip.cs`) were already dirty/untracked.

## Unity uGUI responsive-layout pitfall

Do not add two competing layout groups to the same GameObject. The first cp029 attempt tried to add a second `VerticalLayoutGroup` beside an existing `HorizontalLayoutGroup` on the same `Grid` object and produced a blank/failed capture. Safer pattern for a landscape-row / portrait-stack switch:

1. Keep the accepted landscape `HorizontalLayoutGroup` on the grid.
2. Store `RectTransform` refs for the grid and child panels.
3. In portrait/narrow mode, disable the horizontal group and manually center-stack child panels with explicit anchors/pivots/sizeDelta/anchoredPosition.
4. In landscape mode, re-enable the horizontal group and restore the accepted grid size.
5. Capture both portrait and landscape regressions before review.

If a one-frame stale layout appears after re-enabling the layout group, the minimal hardening is `LayoutRebuilder.ForceRebuildLayoutImmediate(_gridRt)` after the mode switch, but do not add it speculatively if screenshots show stable re-entry.

## Partial Claude/max-turn recovery

A Claude Code print-mode timeout can leave a useful diff but invalid screenshots. Treat screenshot files as evidence only after visual audit:

- Blank/dark screenshots are not valid acceptance evidence even if the file exists and has bytes.
- Send a no-tools status prompt to the same Claude session when repeated Unity MCP capture runs hit max turns; Claude may remember the exact root-cause chain and identify the missing minimal follow-up.
- Split completion into capture-only packets once the code diff is believed complete.
- If required captures are partially complete, send a packet for only the missing filenames rather than re-running the whole flow.

## Four-lane review gate

For visual follow-ups where Claude Design was explicitly added as a fourth lane:

- Gemini/Codex `approve_with_notes` clears source/workflow blockers, not the visual gate.
- Upload a DesignSync handoff with before/after/regression screenshots and hold commit/package until Claude Design paste-back unless the user explicitly waives that lane.
- After design approval, run tiny closure checks (e.g. portrait→landscape→portrait while panel remains open and breakpoint-boundary probe), then scoped-stage only the intended file.
