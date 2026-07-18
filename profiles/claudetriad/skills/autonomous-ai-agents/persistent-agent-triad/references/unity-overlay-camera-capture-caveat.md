# Unity uGUI overlay capture caveat — ScreenSpaceOverlay vs Camera_Capture

Session pattern from LedgeBoardGame CP050.

## Problem

Hermes/Unity `Camera_Capture` can capture the scene camera but may omit `ScreenSpaceOverlay` uGUI. Direct `ScreenCapture.CaptureScreenshot` may also be unavailable in MCP environments if the tool classifies it as requiring user interaction.

This creates a mismatch: runtime metrics prove the overlay exists, but the camera image may show only the board/scene and not the modal UI.

## Verification workaround

For visual-review evidence only, temporarily switch the runtime overlay canvas to `ScreenSpaceCamera` and assign the active camera, then capture via `Camera_Capture`:

1. Create or trigger the target UI state normally.
2. Confirm metrics first: overlay active, canvas sorting/order, target row/button bounds, key colors/alpha, and text labels.
3. In a throwaway runtime command only, set:
   - `canvas.renderMode = RenderMode.ScreenSpaceCamera`
   - `canvas.worldCamera = activeCamera`
   - preserve/confirm sorting order and override sorting as needed.
4. Capture the camera image.
5. Record clearly that the canvas-mode change was runtime-only and not a source change.
6. Exit Play Mode / reset scene state before commit.

## What this proves / does not prove

Proves:

- the panel pixels/layout after the runtime canvas switch;
- row alignment, missing placeholder chips, button spacing, modal visual treatment;
- source-level/sorting metrics around the overlay.

Does not fully prove:

- exact normal GameView pixels under the production `ScreenSpaceOverlay` path;
- live HUD suppression in the full normal GameController path if the screenshot used a standalone panel instance.

When using this workaround, ask Claude Design to judge the available pixels and explicitly disclose the caveat. Carry forward a natural full-path GameView capture as opportunistic follow-up if Design accepts source + metrics.
