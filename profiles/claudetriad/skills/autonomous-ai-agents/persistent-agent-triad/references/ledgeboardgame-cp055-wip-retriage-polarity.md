# LedgeBoardGame CP055 WIP re-triage polarity lesson

Use this reference when re-triaging old WIP branches against a current shipped `main` after several PRs have landed.

## Durable lesson

A tree diff like:

```bash
git diff main wip/old-branch -- path/to/File.cs
```

means:

- `-` lines are current `main`
- `+` lines are the old WIP branch

Do not classify a hunk until each side is explicitly labeled as `main:` or `WIP:` in the packet or notes. CP055 produced a real source-classification error by reading this polarity backwards for `MultiBoardPanZoom.cs`.

## What happened in CP055

After CP054 merged, CP055 re-triaged `wip/ledge-current-hud-state-cp035` against current `main`. Claude initially classified the WIP `MultiBoardPanZoom.cs` removal of per-board hover-wheel zoom as already rejected/removed on current main. Codex found the inversion:

- current `main` still had `_boardScale`, `ZoomBoard`, and the hovered-board branch in `HandleZoom`;
- WIP removed per-board wheel zoom and added the rationale comment that whole-container wheel zoom felt better because per-board wheel zoom was annoying.

Correct classification: `MultiBoardPanZoom.cs` was a **residual UX/design candidate**, not stale/regressive and not already rejected. It should be deferred to a separate playtest/design decision, not bundled into a low-risk presentation cleanup.

## Recommended WIP re-triage workflow

1. Use tree-to-tree diffs to compare current `main` and WIP, but label polarity every time:
   - `main:` for the shipped side;
   - `WIP:` for the old branch side.
2. For any surprising claim, verify the live file directly on current `main` with `git grep` / `read_file`, not just the diff.
3. Check whether current `main` has touched the file since the WIP merge-base:

```bash
git log --oneline <merge-base>..main -- path/to/File.cs
```

4. Route the triage through Codex before presenting branch-archive/delete advice. Codex is especially useful for polarity errors and stale-vs-residual classification.
5. Do not archive/delete an old WIP branch while it is the only saved source reference for an unresolved UX alternative.

## CP055 corrected outcome

Safe next slice remained independent of the corrected PanZoom issue:

- `BoardViewHud.cs`: re-derive only the `BOARD VIEW` eyebrow label against current main; preserve `hl.childControlWidth = true` from the PR #5 containment fix.
- `StatusLog.cs`: migrate obsolete `enableWordWrapping = true` to `textWrappingMode = TextWrappingModes.Normal`.
- Explicitly exclude `MultiBoardPanZoom.cs` from that slice; keep it as a separate UX/playtest decision.
