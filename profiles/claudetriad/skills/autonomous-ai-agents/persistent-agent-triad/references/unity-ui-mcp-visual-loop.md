# Unity UI MCP visual-loop lessons

Use this pattern when Hermes coordinates Claude Code (writer) plus design/reviewer agents for Unity UI work through a Unity MCP server.

## What worked

1. **Probe MCP routing first.** Ask Claude Code for a read-only `Unity_GetConsoleLogs` checkpoint through the intended server (for example `mcp__unity-ledgeboardgame__Unity_GetConsoleLogs`). Record the Claude session id and the server name in the triad state file.
2. **Prefer relay MCP when direct/native routes differ.** If Hermes native MCP tools are not in the current tool catalog yet, use the persistent Claude Code session as the Unity MCP bridge, then add/test the native Hermes MCP config for the next session. Do not block the UI pass just because the current Hermes session needs MCP reload/restart.
3. **Edit-mode scenes can be misleading.** Runtime-instantiated Unity UI may not exist in edit mode. A scene/camera capture can return an empty/gray baseline even when runtime UI is valid. Treat that as evidence that a Play-mode baseline is required, not as proof the UI is missing.
4. **Keep screenshots outside the repo.** Write visual baselines under the triad state directory, e.g. `profiles/<profile>/triads/<workstream>/screenshots/<checkpoint>/...`, so capture artifacts do not pollute the game repo.
5. **Constrain Play-mode captures.** State explicitly: no Host/Join/network flows, no scene/asset saves, only safe UI navigation/reflection, and leave the editor out of Play mode afterward. Run a cleanup checkpoint if a writer/capture pass hits max turns.
6. **Validate pixels and programmatic layout.** For Unity layout bugs, screenshot review catches obvious overlap; `RectTransform` metrics can verify a final sizing tweak when the agent cannot read its own screenshot folder. Hermes should still open the final PNG if possible before acceptance.
7. **Recover from max-turn partials as inspectable state.** If Claude Code exits with `error_max_turns`, inspect screenshots, `git diff`, play-mode status, and console logs. Then send a small cleanup/status or verification-only packet to the same Claude session instead of restarting or letting Hermes finish the code.
8. **Route a narrow fix, then review.** For a concrete UI defect, ask Claude Code to change only the implicated component and verify with Unity MCP. Then send the before/after screenshots plus fix summary to Gemini/Codex reviewers as read-only review packets.

## Unity uGUI layout pitfall observed

A tutorial overlay had a `VerticalLayoutGroup` parent with nested step/action groups but `childControlHeight=false`. The parent ignored the steps group's preferred height, so the action buttons overlapped body text. The robust fix was to make the relevant parent/nested layout groups control child height, give step/body rows explicit `LayoutElement` heights with enough wrap headroom, and prevent the action row from absorbing flexible vertical slack.

The same class of bug can appear on both axes. A setup screen with two panels and a skin grid collapsed because parent `HorizontalLayoutGroup`/`VerticalLayoutGroup` instances had `childControlWidth=false` or `childControlHeight=false` while the implementation relied on child `LayoutElement` preferred sizes. Symptoms included one-word-per-line headline wrapping, section labels rendered one letter per line, clipped scroll grids, and floating action buttons. The durable fix pattern is:

- identify the parent layout group that owns each axis;
- turn on `childControlWidth` / `childControlHeight` for axes where `LayoutElement` min/preferred sizes should apply;
- keep `childForceExpandHeight=false` on action rows/buttons unless vertical fill is intended;
- give major panels/rows explicit min/preferred dimensions and enough text wrap headroom;
- verify with a Play-mode screenshot plus `RectTransform`/runtime metrics, not edit-mode scene inspection.

For first-launch Unity UI flows, preserve and restore PlayerPrefs explicitly around screenshots. Record prior key state (`hasKey` and value), clear only what the flow needs, avoid clicking final Ready/commit buttons unless persistence is part of the test, and restore keys afterward so visual verification leaves no local player-state residue.

## Acceptance evidence to record

- Unity console error count after the pass.
- Whether the editor is out of Play mode after capture.
- Before/after screenshot paths.
- Files changed and whether the changed file was previously untracked.
- Reviewer verdicts and any nonblocking residuals such as smaller-resolution spot checks.
