# LedgeBoardGame CP053 visitor-overlay triage lessons

Session context: after CP052 compact YouPanel merged, the next candidate slice was initially described as "skin / visitor accent." Claude triage plus Codex review corrected the scope.

## Core lesson

Do not assume a visual feature is live because its rendering classes are present on `main`. In CP053, `BoardPresenter.SetVisitor/ClearVisitor` and `SpaceView` visitor overlay rendering were already merged, but no current call sites activated them. The real slice was activation wiring, not another rendering-layer rewrite.

## Network vs local scope trap

The preserved WIP branch had visitor activation around local pending-move/tween paths, but Codex found that this did **not** cover remote network moves:

- `_pendingNetMoveFrom/_pendingNetMoveTo` were populated only for the local client's own submitted move.
- Remote player moves arrived through state-only `ApplyServerStateAndRefresh(...)` paths without `from/to` action payload.
- Therefore a UI-only slice could show local/hot-seat visitor overlays, or at most the local client's own network submissions, but not opponent visits in a network demo.

Preferred resolution for a narrow UI slice: gate the feature to Local/hot-seat only and document the contract explicitly. Do not hand-roll snapshot-diff inference to guess remote move origin/destination; real network support belongs with protocol/server echo action data.

## Clearing/lifecycle trap

A single clear call in a phase-banner/turn-signal method may miss rewind or terminal paths. CP053 review found `MaybeSignalPhaseBanner` early-returned on unchanged phase/player and on game-over, so overlays could strand after undo, takeback/rewind, or game-over. For visual overlays activated from gameplay state, require explicit idempotent clear points for:

- normal turn rotation;
- undo/state rewind that does not rotate the turn;
- game-over/terminal takeover;
- any reset or broad state replacement path in scope.

## Scope discipline

For this slice, the safe files were only:

- `Assets/_Project/Scripts/UI/LedgeSkinCatalog.cs` (+ `.meta`);
- `Assets/_Project/Scripts/Scripts/GameController.cs`.

Defer and explicitly exclude freshly merged or stale WIP surfaces:

- `LedgeYouPanel.cs` skin-chip identity rewrite, because CP052 just touched compact caption/layout;
- `BoardThumbStrip.cs` chip accent, because the WIP copy predated PR #6/#7 containment fixes;
- `BoardPresenter.cs` / `SpaceView.cs`, because they were already identical to WIP;
- takeback/settings/endgame/BoardViewHud/StatusLog/MultiBoardPanZoom/package drift.

## Reviewer packet focus for similar future slices

Ask reviewers to check:

1. Are rendering methods present but uncalled?
2. Do local, network-local, and remote-network paths carry the same event data?
3. Can lifecycle cleanup be bypassed by undo, takeback, reset, game-over, or state replacement?
4. Are WIP hunks stale relative to recent merged UI PRs?
5. Does the demo target require network behavior, or is local/practice behavior sufficient?

## Codex CLI capture note from this session

On Windows/Git Bash, Codex stdin redirection worked with MSYS `/c/...` paths, but `codex exec -o /c/...` failed because the Windows Codex binary treated the MSYS path literally. Preserve the JSONL event log and, if `-o` fails, extract the final `agent_message` containing `TRIAD_REVIEW` from the JSONL and write it to the desired Windows path from Hermes/Python.