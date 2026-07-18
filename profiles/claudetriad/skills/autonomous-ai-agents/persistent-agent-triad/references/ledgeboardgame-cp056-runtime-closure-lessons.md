# LedgeBoardGame CP056 runtime closure lessons

Session pattern: a small Unity UI slice (`BoardViewHud.cs` eyebrow + `StatusLog.cs` TMP wrapping API update) had source approval, then needed runtime/visual closure before commit/PR.

## Durable lessons

- **Treat source approval and runtime UI evidence as separate gates.** Codex can approve a two-file source diff, but visible Unity UI still needs compile/console plus screenshot/metric evidence before a commit/PR recommendation.
- **Close `approve_with_notes` before runtime if notes touch reviewed source.** In CP056, Codex approved with comment-level notes. Claude did a narrow comment-only cleanup, then Codex closure confirmed no source blockers before runtime verification proceeded.
- **If Claude max-turns after Unity MCP work, inspect partial artifacts before retrying.** The first runtime pass hit `error_max_turns` but had already produced a valid 2-seat screenshot. Hermes inspected the JSON, file outputs, repo status, and then sent a cleanup/status continuation instead of rerunning from scratch.
- **Use cleanup/status packets after Unity max-turn exits.** The continuation should prioritize: current play-mode state, console counts, compact layout metrics if still available, exit Play Mode, final console check. Do not burn turns on extra captures until editor cleanup is safe.
- **For Comparison mode, active `BoardPresenter` count can be misleading.** A 6-seat game may show only two active presenters because Comparison hides non-slot boards. Prove 6-seat with game-state/player count/seat count and/or inactive-included presenter inventory, not active presenter count alone.
- **Runtime metrics and pixels should cross-check each other.** CP056 accepted BoardViewHud after both metric evidence (root 280x144, label/toggle/comparison row positions, `childControlWidth=true`, no overlap) and Hermes visual inspection of the actual PNGs confirmed the top-right panel was readable and unclipped.
- **Use `PlayModeWindow.SetCustomRenderingResolution` for Ledge portrait/narrow checks.** CP057 proved a true `Screen=720x1280` Game View from MCP by calling `UnityEditor.PlayModeWindow.SetCustomRenderingResolution(720, 1280, "...")`, entering Play Mode, then running a later Play-mode command after the resolution applied.
- **Know the capture limits by lane.** In Hermes-side Unity MCP, runtime bounds/metrics work, but `ScreenCapture.CaptureScreenshot` and `Texture2D.ReadPixels` may be blocked as user-interaction calls; `Unity_Camera_Capture` captures the camera/clear color and does not include `ScreenSpaceOverlay` HUD. For BoardViewHud, runtime `RectTransform.GetWorldCorners` evidence is the reliable fallback when screenshot APIs are blocked.
- **Before final closure/commit, rerun final scope gates.** Always confirm `git diff --name-only` is exactly the scoped files and `git diff --check` is clean after runtime attempts; Play Mode must not save scenes/assets.

## Useful packet pattern

For a focused follow-up after a partial runtime pass:

1. State known verified artifacts (screenshot path/size, repo status unchanged).
2. Remind Claude of prior project-specific lessons (e.g. active presenter count in Comparison does not disprove 6-seat).
3. Ask for one comprehensive `Unity_RunCommand` where possible: binding, setup/confirm state, layout mode, UI metrics, screenshot, dirty-state check, cleanup.
4. Use `Unity_GetConsoleLogs` for final 0 error/warning and obsolete-warning absence.
5. Require a structured checkpoint with `verified_6seat | partial_6seat | blocked_6seat` so the control room can decide whether another loop is needed.

## CP056 evidence shape that was enough

- Correct Unity binding: `Application.dataPath` matched the LedgeBoardGame `/Assets` path.
- Console: 0 errors / 0 warnings; no `StatusLog.cs`, `enableWordWrapping`, or `CS0618` warning.
- 2-seat landscape screenshot and metrics: `BOARD VIEW`, `BIRD'S-EYE`, and `< Board 1 >` visible; no clipping/overlap.
- 6-seat landscape screenshot and metrics: PlayerCount=6 and six BoardPresenters found including inactive; visible SEATS 6 strip; top-right BoardViewHud readable; no clipping/overlap.
- Final Codex closure: approve; portrait/narrow inspection optional follow-up, not merge blocker.
