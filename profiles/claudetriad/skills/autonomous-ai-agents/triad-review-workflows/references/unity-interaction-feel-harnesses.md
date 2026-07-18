# Unity interaction-feel harnesses — CP058 pattern

Use this reference when a Unity UI/gameplay change is primarily an interaction-feel change but still has mechanical invariants that can be proven before asking the user to playtest.

## Trigger

A tiny gesture/interaction slice changes how input is routed, for example mouse wheel zoom, drag-pan, hotkeys, comparison/locked-mode gates, or scoped vs global UI actions.

## Pattern

1. Keep implementation scope narrow and reviewable.
   - Package the exact diff and `git status --short --branch` for reviewers.
   - Treat Gemini/agy quota failures as `no_verdict`, not approval; use an explicit user waiver/wait/substitute gate before proceeding.
2. Verify source shape before runtime.
   - `git diff --name-only` must match the allowed file list.
   - `git diff --check` clean.
   - Grep/read back removed symbols and expected remaining symbols.
3. Verify Unity binding and compile state through the project-pinned Unity MCP relay.
   - Log `Application.dataPath`, `EditorApplication.isPlaying`, `EditorApplication.isCompiling`, `EditorUtility.scriptCompilationFailed`, and scene dirty state.
   - Final console should be 0 errors and no new warnings.
4. Use temporary Play Mode harnesses for input mechanics.
   - Create temporary `GameObject`s/`RectTransform`s in Play Mode.
   - Attach the real component(s) under test.
   - Queue `UnityEngine.InputSystem` mouse/keyboard state events directly.
   - Invoke the component through Unity message dispatch (for example `SendMessage("Update")`) so the production path runs.
   - Destroy all temporary objects and exit Play Mode; confirm scene remains not dirty.
5. Ask the user for a hands-on feel gate before commit/PR.
   - Harnesses prove mechanics, not taste.
   - Present plain-text options because UI choice widgets may not be visible.

## CP058 concrete checks

The `MultiBoardPanZoom` wheel-zoom slice used three harnesses:

- **Wheel-over-board path:** temporary viewport/container/board; queue wheel event with pointer over board; expected result: container scale changes, board child scale remains 1.
- **Comparison lock path:** attach `MultiBoardLayout` + `MultiBoardPanZoom`; set `ViewMode.Comparison`; queue wheel event; expected result: container scale remains 1.
- **Per-board pan preservation:** attach `BoardPresenter` to temporary board, compute the board center with `RectTransformUtility.WorldToScreenPoint`, queue middle-button press/drag/release; expected result: board anchored position changes while container anchored position stays zero.

## Pitfalls

- A pointer coordinate that is not inside the temporary board rect will correctly exercise fallback container pan, not per-board pan. Compute the pointer from the board `RectTransform` rather than guessing screen coordinates.
- Dynamic Unity MCP command assemblies may not define the same preprocessor symbols as project assemblies. If `#if ENABLE_INPUT_SYSTEM` skips the harness, try referencing `UnityEngine.InputSystem` directly; if it compiles, run the harness without the preprocessor guard.
- Reflection-heavy dynamic MCP scripts can trip the command wrapper even when direct type binding works. Prefer direct type use and behavior harnesses over reflection when reflection is not essential.
- `dotnet build` on generated Unity solutions may fail on missing local Visual Studio/Plastic/VisualScripting analyzer references; classify that as environment/generated-project noise unless the failure cites the changed source. Use Unity compile/console status as the authoritative gate for Unity C#.
- If Play Mode entry/exit is requested asynchronously, wait and re-check `EditorApplication.isPlaying` before proceeding or reporting cleanup.

## User-facing gate wording

After reviewers approve and harnesses pass, report:

- what changed;
- what was mechanically verified;
- which reviewer lanes approved or were explicitly waived/no-verdict;
- that nothing is committed/PR'd yet;
- options: approve after feel test, revert/adjust, request another scenario, or hold uncommitted.
