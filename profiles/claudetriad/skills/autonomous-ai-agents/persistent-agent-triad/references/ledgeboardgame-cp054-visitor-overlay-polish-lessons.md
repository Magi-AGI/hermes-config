# LedgeBoardGame CP054 visitor-overlay polish lessons

Use this as a concrete Unity UI triad reference for small visual-polish slices after a prior feature PR has landed.

## Screenshot truth beats runtime counters

Runtime state such as `BoardPresenter` count, active visitor pill count, label text, and screenshot file size can be necessary but not sufficient. In CP054, Unity reported a running gameplay state and active visitor pill, yet the first captured PNG was the title screen because the lobby/title canvas still rendered above the game.

Pattern:

1. Treat screenshot capture as untrusted until a visual spot-check confirms the pixels show the intended surface.
2. If a capture is wrong, quarantine or delete the misleading file before routing it to reviewers/design.
3. Re-capture only after proving both:
   - gameplay state exists (boards, active pill count, label text), and
   - title/menu/lobby overlay is inactive or not on top.
4. Record the root cause and correction in the checkpoint so reviewers do not inherit false evidence.

## Lobby/menu overlay trap

Directly bootstrapping `GameController` can make the game logic run while bypassing `LedgeLobbyBootstrap`/UI state transitions that hide the title/menu canvas. This yields valid board state behind an invalid title-screen screenshot.

Preferred recovery sequence:

1. Try the real player-facing route first (Play/Practice/Go or equivalent button flow), but stop if onboarding/profile screens make it non-deterministic within the pass budget.
2. If the goal is visual evidence for an already-running board state, it can be acceptable to deactivate the lobby/title canvas directly as a screenshot-only fallback, provided the checkpoint clearly says this is not a full natural-route verification.
3. After capture, visually inspect the PNG with Hermes vision or an equivalent pixel-level tool before claiming the screenshot is valid.

## Static screenshot caveats for pulsing UI

Static PNGs can verify placement, copy, readability, and gross visibility. They cannot validate animation taste or pulse timing. For visual changes involving a pulse/breathe effect, route to Claude Design with an explicit note that the static screenshot cannot prove motion quality, and ask whether a live-editor check is needed.

When Design gives a concrete acceptance threshold, verify source before patching. In CP054, Design asked if the halo alpha floor was `>=~0.4`; source showed `VisitorHaloAlphaMin=0.55f`, `VisitorHaloAlphaMax=0.9f`, and `VisitorHaloPulseHz=0.45f`, so Claude could close the “does it disappear?” concern on source evidence while carrying forward only a live legibility check against active-board glow.

## Board-space anchors vs screen-space impressions

A dense multi-board screenshot can make a board-anchored pill look visually offset relative to screen-anchored HUD chrome. Before changing anchors, inspect the actual uGUI math. In CP054, the visitor pill was already board-midline centered (`anchorMin/Max=(0.5,0.5)`, `pivot=(0.5,0.5)`, `anchoredPosition.x=0`); the remaining concern belonged to MultiBoardLayout/HUD-clearance follow-up, not `EnsureVisitorPill()` anchoring.

## Long-name one-line polish tradeoff

`TextWrappingModes.NoWrap` plus `ContentSizeFitter` can satisfy a design request to keep a tested long name on one line, but it creates an unbounded-width risk for pathological player names unless upstream name length, max pill width, truncation, or shrink-to-fit exists. Treat the tested long-name pass as acceptance for the current polish slice, and track defensive max-width/ellipsis as a follow-up unless the slice explicitly includes arbitrary-input hardening.

## DesignSync upload gate handling

When a Claude Design handoff upload reaches `finalize_plan` and returns only a permission-prompt summary with no `planId`:

- do not call it uploaded;
- do not retry blindly in a fresh session;
- preserve the read-only facts (project confirmed, canEdit, prefix absent, exact local staging files);
- present the user with a plain-text approval gate naming the exact project, prefix, files, `deletes: []`, and no-overwrite result;
- if approved, resume the same DesignSync session that saw the read-only checks/permission prompt where possible.

## Reviewer lane quota handling

If agy/Gemini returns quota exhaustion with an empty response, it is a non-verdict, not approval. For low-risk visual-polish slices with scoped diffs and Codex approval, present explicit user options: wait for quota reset, waive Gemini for this checkpoint, or substitute an additional Codex pass.