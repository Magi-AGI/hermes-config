# LedgeBoardGame CP053 Unity verification lessons

Session-specific lessons from CP053 visitor-overlay activation verification.

## Durable verification pattern

When source reviewers approve a Unity UI activation path but runtime truth still depends on a live scene:

1. **Separate compile, public API lifecycle, gameplay path, and pixels.**
   - A clean Unity console proves compile health, not visible behavior.
   - `BoardPresenter.SetVisitor/ClearVisitor` counts prove public API lifecycle, not gameplay activation.
   - A screenshot proves pixels only if it is actually on the gameplay board, not title/lobby/setup.
   - A real Local/hot-seat move remains the strongest proof for `GameController` wiring.

2. **Probe Unity MCP in tiny steps before broad runtime scripts.**
   - Start with one-tool smoke calls: console logs, then binding (`Application.productName`, `Application.dataPath`, active scene, `isCompiling`, `isPlaying`).
   - If print-mode Claude hits permission prompts, retry with a narrow `--allowedTools` list for the exact MCP tools and explicit `--disallowedTools Edit,Write,Bash`.
   - If a run hits `error_max_turns` after tool use, resume the same session with `--tools ''` and ask for a no-tools checkpoint from the immediately previous tool results.

3. **Do not trust screenshots by filename alone.**
   - Visually inspect every captured image before treating it as visual evidence.
   - CP053 produced valid PNGs that were title/menu and Practice setup screens, not the board view; the file existed and had the right dimensions but did not verify the overlay.
   - For LedgeBoardGame, invoking `Practice` can land on the lobby/setup panel; a second `Start practice game` action may be required before board screenshots are meaningful.

4. **Use public API injected-state fallback when private reflection is unstable.**
   - Reflection-heavy `Unity_RunCommand` probes can fail at the MCP/tool wrapper level before in-script try/catch logs run.
   - If private `GameController` state reflection fails, fall back to public UI API lifecycle checks: find active `BoardPresenter`s, call `ClearVisitor`, `SetVisitor`, `ClearVisitor`, count active child `VisitorPill` objects, then capture pixels.
   - Label this `injected_visual_state`, not gameplay validation.

5. **Carry the remaining gap honestly.**
   - Public API lifecycle counts are useful evidence that the pre-existing rendering path toggles without console errors.
   - They do not prove the actual `ExecuteStackMove -> TryShowCrossBoardVisitor` gameplay path, entry-tile glow, or cleanup on undo/turn/game-over.
   - Keep runtime/design gates open until either real gameplay or a reliable helper-path probe plus inspected board-view screenshots exist.

## CP053-specific checklist

Before commit/PR for a visitor-overlay slice:

- Unity binding is exact: `E:/GitHub/Magi-AGI/LedgeBoardGame/LedgeBoardGame/Assets`.
- Console: 0 errors; warning list inspected for unrelated bridge warnings.
- Practice/gameplay board view is active, not title/lobby/setup.
- Active visitor pill is visible on a board screenshot; label/accent/placement inspected.
- Public API lifecycle proves `0 -> 1 -> 0 -> 1` active pill count at minimum.
- Real Local/hot-seat or helper-path probe verifies one-active-overlay semantics if feasible.
- Screenshots and verification logs are saved outside the repo under the triad checkpoint directory.
- Any unproven path is described as a remaining gap, not silently promoted to verified.