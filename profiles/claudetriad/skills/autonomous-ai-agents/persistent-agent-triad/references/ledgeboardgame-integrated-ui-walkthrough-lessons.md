# LedgeBoardGame integrated UI walkthrough lessons

Session class: Unity UI triad control-room work after several narrow visual fixes have landed. The useful pattern is not specific to LedgeBoardGame: run an end-to-end visual walkthrough, rank regressions, route one narrow writer pass at a time, and visually re-audit before reviewer acceptance.

## When to use

Use after a sequence of focused Unity UI fixes when a single-screen verification is no longer enough. Trigger on flows like:

- title/lobby → setup → tutorial → gameplay board → special visual state → settings
- returning-player subroutes layered over title/settings overlays
- uGUI surfaces that combine `LayoutGroup`, `LayoutElement`, nested text, and controls

## Integrated walkthrough loop

1. Ask Claude Code, through the persistent Unity MCP route, to capture a no-write Play-mode screenshot set for the whole flow. Keep screenshots outside the repo under the Hermes triad state directory.
2. Include explicit hygiene in the capture packet: local-only flow, temporary PlayerPrefs allowed only if restored, no scene/asset/package saves, leave Play mode off.
3. Audit screenshots visually before writing code. Rank issues as blocker/nonblocking and choose the smallest high-priority writer pass.
4. If a writer pass hits `error_max_turns`, inspect the partial JSON and artifact paths first. A nonzero exit can still have useful screenshots/diffs; run a cleanup/status prompt to the same Claude session rather than assuming failure.
5. If the partial fix only solved one surface, accept that surface only and route a new narrow follow-up for the remaining blocker. Do not let Hermes patch repo files directly.
6. After the follow-up screenshot is visually clean, route a reviewer packet to the persistent Gemini and Codex sessions and relay no-blocker verdicts back to Claude for an acknowledgement/acceptance note.
7. Update triad `state.json` and write a concise acceptance note with screenshot paths, reviewer verdicts, and carried-forward nonblocking risks.

## uGUI layout lesson: deterministic rows beat nested layout for small settings cards

A common failure mode in Unity uGUI settings panels is nested layout groups resolving TMP label/hint rects to unexpected heights, causing text and controls to overlap even when each row has a `LayoutElement`.

Robust repair pattern for fixed English/settings rows:

- Keep the panel/grid layout at the outer level.
- Let one parent `VerticalLayoutGroup` stack fixed-height row bands using `LayoutElement` heights.
- Inside each row band, avoid nested `HorizontalLayoutGroup` + nested `VerticalLayoutGroup` if it has already misbehaved.
- Use explicit anchors for:
  - label TMP rect
  - optional hint TMP rect
  - fixed right-side control slot
  - hairline rule
- Reserve enough right-side width so labels/hints never run under toggles, sliders, segmented controls, or buttons.
- Verify with screenshots rather than layout reasoning alone.

Example accepted constants from this session: 58px row band, 196px right reserve, 180×44 control slot. Treat these as a pattern, not universal values.

## Overlay bleed-through lesson

When a full-screen setup/profile subroute opens over a title/settings stack, semi-transparent backdrops can reveal large wordmarks/nav behind the panel and make the surface look incorrectly layered. If the intended surface is a full takeover, an opaque canvas-toned backdrop is safer than relying only on sibling ordering. Verify the overlay anchors fully to the screen and re-check non-standard aspect ratios in a responsive pass.

## Reviewer packet focus

For this class of visual follow-up, ask reviewers to check:

- source-level correctness of the layout rewrite, not just screenshot aesthetics
- whether pixel constants are acceptable for the current fixed copy
- whether fixed `NoWrap`/explicit-anchor choices create localization or dynamic-text debt
- input/raycast bounds of controls inside fixed row slots
- setup/title/settings route round trips and sibling ordering
- commit scope, especially when many UI files are already modified/untracked

## Responsive/route QA follow-up pattern

After accepting a visual fix, run a separate QA/capture checkpoint before moving on:

- Use Unity MCP/Claude Code in **QA-only mode**: no repo edits, no scene/asset saves, PlayerPrefs restore, Play mode off at end.
- For smaller 16:9 checks in the editor, `UnityEditor.PlayModeWindow.SetCustomRenderingResolution(width, height)` worked to force a Game view capture (for example 1280×720) without changing repo/project assets. Restore the prior/current custom rendering resolution afterward and record it as an editor-view setting.
- Pair screenshots with runtime `RectTransform` bounds for key frames (`Content`, `Grid`, major panels) so acceptance is not screenshot-only.
- For overlay route checks such as Settings → Account → Setup → Back/Ready → Settings, verify both pixels and overlay counts/flags: exactly one active Settings overlay after return, zero active Setup overlays, and no duplicate/stacked siblings.
- If a Ready path writes PlayerPrefs (`ledge.playerName`, `ledge.boardSkin`, etc.), record prior `hasKey`/value and restore exactly after capture.

## True phone/portrait breakpoint pattern

A smaller 16:9 Game view does **not** prove phone readiness. Run a separate true portrait checkpoint, e.g. 720×1280, for title, settings, setup subroutes, tutorial, and local practice.

When fixed landscape frames clip in portrait:

- classify the clipped surface as a blocker only if required navigation/actions are unreachable;
- keep the writer pass local to the broken surface unless a shared helper is truly needed;
- preserve accepted landscape constants as the default branch;
- add a narrow branch based on canvas/reference width, not raw screenshots alone;
- capture portrait fixed + landscape regression + smaller 16:9 regression screenshots before review.

Accepted LedgeBoardGame Settings pattern from cp020:

- landscape/default: 1000×700 frame, 2 columns, 450×240 cards;
- narrow trigger: canvas reference width cannot fit the frame plus side margins;
- narrow layout: clamp frame width to canvas width minus side margins, switch grid to one column, set card width to available grid width, stack all four cards;
- `Show()` should always re-apply the responsive layout; optional hardening is tracking both canvas width and height while visible.

Carry forward explicitly when deferring scope: without a `ScrollRect`, extremely short/narrow canvases may still clip lower cards; tutorial/setup/practice HUD portrait polish can remain nonblocking if all core actions remain reachable.

## Final smoke before packaging

After a stack of accepted narrow UI fixes, run one final **capture-only integrated smoke** before packaging/commit. This is distinct from reviewer approval: it proves the accumulated changes still compose.

Recommended smoke checklist:

- restored landscape baseline title/landing;
- setup/profile subroute from Settings/Account with opaque backdrop and Back/Ready controls;
- route return such as Setup → Back → Settings with overlay counts/flags proving no stacked duplicate overlays;
- tutorial/help surface;
- local practice board only (no Host/Join/network unless explicitly requested);
- special visual state that motivated the work, e.g. visitor/control-handoff halo/pill;
- final portrait/mobile regression for any breakpoint just fixed.

Require the same hygiene as prior captures: no repo edits, no scene/asset/package saves, restore PlayerPrefs, restore GameView resolution, leave Play mode off, and record console errors/warnings. If the final smoke passes, it is safer to package the accepted change set than to keep adding small polish patches.

## Commit packaging with a dirty Unity worktree

Unity repos often have unrelated editor/package/project-setting dirt in the same worktree. When packaging an accepted UI slice:

- create a feature branch before staging if still on `main`;
- stage **explicit paths only** from the accepted scope, including `.meta` files for new scripts;
- verify `git show --name-status HEAD` after commit contains exactly the intended paths;
- verify `git diff --cached --name-status` is empty after commit;
- report the global worktree separately from the committed slice. A non-clean worktree is acceptable if unrelated dirty files remain deliberately unstaged and the committed paths are clean relative to HEAD.

If the writer agent hits `error_max_turns` after committing, do not rerun a mutating commit prompt. Inspect `HEAD`, `git show --name-status`, staged status, and branch from Hermes; then send only a short read-only post-commit status relay to the persistent writer session.

## Carry-forward risks

- Fixed pixel row constants are acceptable for current English UI, but become technical debt for localization and dynamic accessibility text scaling.
- TMP overflow should degrade gracefully (`Truncate`/`Ellipsis`) in future responsive/localization work.
- Re-run smaller/non-standard viewport QA before claiming phone breakpoint readiness; smaller 16:9 scaling is not a true phone/portrait breakpoint.
- Route QA should cover Settings → Account → Setup → Back/Ready → Settings after any overlay or setup backdrop change.
