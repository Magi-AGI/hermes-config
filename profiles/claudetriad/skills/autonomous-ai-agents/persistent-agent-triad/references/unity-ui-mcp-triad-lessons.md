# Unity UI + MCP triad lessons — LedgeBoardGame session

Use this as a compact reference when running a Claude-led Unity UI workflow where Hermes is the control room and Unity MCP is the verification surface.

## MCP routing pattern

- Prefer a project-specific Unity relay MCP server when available, e.g. Claude Code server `unity-ledgeboardgame` with `--project-path .../Assets`.
- If the current Hermes session does not yet expose newly added native MCP tools, keep moving by routing Unity MCP calls through the persistent Claude Code session, then start a new Hermes session or `/reload-mcp` later for native `mcp_<server>_*` tools.
- Treat legacy/fallback Unity MCP servers separately. If `mcp-for-unity` fails but the relay MCP server succeeds, do not block UI work on debugging the legacy route unless the task is specifically MCP maintenance.
- Use `Unity_GetConsoleLogs` after each writer pass and record error count; do not rely on Claude's self-report alone.

## Screenshot / Play-mode capture loop

For runtime-instantiated uGUI panels, edit-mode scene inspection can look empty. Establish baselines in Play mode:

1. Save relevant PlayerPrefs values first.
2. Touch only narrow app keys needed for the route, then restore them exactly afterward.
3. Enter Play mode, use safe UI routes or public callbacks/reflection; avoid Host/Join/network flows unless explicitly requested.
4. Capture screenshots to the Hermes triad state folder, not the repo.
5. Exit Play mode and confirm `isPlaying=false`.
6. Run `Unity_GetConsoleLogs` / error-filter check.
7. Have Hermes independently open the screenshots with vision before declaring the pass visually verified.

For first-launch Ledge-style flows, clearing only `ledge.playerName` can force Setup. Restore `ledge.playerName`, `ledge.boardSkin`, and `ledge.tutorialNudgeShown` after capture.

## Unity uGUI LayoutGroup pitfall

A recurring failure mode in procedurally built Unity UI:

- Children declare desired dimensions via `LayoutElement`, but the parent `HorizontalLayoutGroup` / `VerticalLayoutGroup` has `childControlWidth=false` or `childControlHeight=false`.
- Result: children keep default/narrow RectTransforms (often ~100x100), causing collapsed panels, vertical one-letter labels, overlapped rows, or action buttons absorbing slack.

Fix pattern:

- On parent layout groups that rely on child `LayoutElement` sizes, set the relevant `childControlWidth` / `childControlHeight` axis to `true`.
- Keep `childForceExpandHeight=false` for action rows/buttons unless vertical stretch is desired.
- Give nested containers real preferred/min heights when parent stacking depends on them.
- For buttons in layout rows, specify preferred/min width and height, and verify visually after any force-expand changes.
- Use a get-or-add `LayoutElement` helper where repeated calls could otherwise duplicate components.

## Review packet shape for Unity UI fixes

A high-signal packet includes:

- pre-fix screenshot path(s)
- post-fix screenshot path(s)
- exact changed file(s)
- Unity console error count after compile/domain reload
- Play-mode cleanup status
- PlayerPrefs before/during/after if touched
- reviewer focus: layout robustness, resolution fragility, hidden Unity layout regressions, and whether residual aesthetic items are blocking vs deferred

Nonblocking reviewer notes often worth verifying immediately:

- ScrollRect lower/offscreen items are reachable and selectable.
- Fixed-width panels fit the target desktop resolution and have an explicit later task for phone/responsive work.
- Scroll affordance gaps (no scrollbar/fade) can be deferred when functionality is proven and the pass target was collapse/overlap.