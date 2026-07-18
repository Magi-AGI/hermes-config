# LedgeBoardGame control-handoff visual tuning lessons

Session pattern from a Unity UI triad pass where Hermes coordinated Claude Code (writer) plus Gemini/Codex reviewers while Unity MCP was reachable only through the persistent Claude Code session.

## Durable workflow lesson

When tuning a game UI state that is hard to trigger through normal play (for example cross-board control-handoff):

1. Capture a baseline screenshot first, even if the state must be injected.
2. If legal gameplay setup is slow, inject the visual state through the same public runtime API the real path uses (for this case `BoardPresenter.SetVisitor(...)`), not by manually toggling GameObjects.
3. Label the screenshot and checkpoint method as `injected_visual_state` so reviewers do not mistake it for rules/network validation.
4. Make the code change narrow and visual-only; keep server/network/action work out of the pass.
5. Verify with three kinds of evidence:
   - Unity console clean via `Unity_GetConsoleLogs`.
   - A post-fix screenshot inspected by Hermes/vision.
   - Runtime lifecycle inspection of public APIs (`set -> clear -> set on a second target`) to catch stale overlays and double-marking.
6. Route the tuned screenshot plus focused code diff to persistent Gemini and Codex reviewers before acceptance.

## Specific Unity UI implementation lessons

- A flat translucent tint can disappear when the target tile already has a similar fill color. Add a separate halo/ring cue to carry recognition, and keep the tint as secondary context.
- For control-handoff identity, keep all visitor chrome in the visitor's cool board-skin accent; do not reuse the warm turn accent.
- If adding a lazily-created visual layer to a tile component:
  - keep `raycastTarget = false`;
  - hide every created visual in the clear method;
  - ensure the layer does not fight existing valid-target/movable-source glow state;
  - verify that exactly one target has active overlay/halo after set, zero after clear, and exactly one after a second set.
- When a tile can contain counters/tokens, verify render order structurally, not just visually. A safe Unity uGUI pattern is to parent the visitor tint/halo under the tile's shape root while counters live under a later sibling `countersRoot`; then confirm sibling indices and active counter state after the halo is on. Add a screenshot only as supporting evidence.
- A soft glow made from an existing frame-glow sprite can be acceptable for a tuning pass even if a future hollow-ring sprite would be crisper. Use the shape-specific frame-glow sprite/rotation so wall/bridge/hex tiles match their outline. Treat the hollow ring/pulse as a taste follow-up unless reviewers find a gameplay blocker.
- Moving a pill label higher to avoid occluding the entry tile should be followed by a smaller-resolution/top-HUD spot check in a later responsive pass. For LedgeBoardGame's current board presenter, anchoring the visitor pill at `ledgeRadius + 90f` cleared the top entry tile in 2560×1440 comparison/bird's-eye verification while keeping the tag legible.
- Treat multi-visitor-per-board support as a separate network/gameplay scope decision. The MVP may keep one active visitor entry overlay per board if reviewers accept it; do not widen the overlay data model during a narrow visual-tuning pass unless the user asks.

## Reviewer packet focus that worked

Ask reviewers to check:

- whether new visual layers interfere with raycasts, counters, hover labels, valid-target pulses, or movable-source breathe;
- whether rendering order can cover adjacent tile art or tokens;
- whether filled glow vs hollow ring is blocking or a future aesthetic improvement;
- whether pill placement could collide with top HUD at common resolutions;
- whether ClearVisitor/turn-rotation lifecycle hides every visual layer.

## Checkpoint hygiene

Claude Code print mode may hit `error_max_turns` after producing screenshots/edits. Treat that as partial state, not failure:

1. Inspect the JSON subtype/result and targeted diff/screenshot existence.
2. Send a same-session cleanup/status packet with Unity MCP only.
3. Require Play mode exit, console log evidence, and a concise checkpoint.
4. If reviewers request a lifecycle check, send a verification-only packet with no file-edit tools.
