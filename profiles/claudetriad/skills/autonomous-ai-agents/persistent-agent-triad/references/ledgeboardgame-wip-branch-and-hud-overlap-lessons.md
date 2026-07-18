# LedgeBoardGame WIP branch + practice HUD overlap lessons

Use when continuing Unity UI work from a dirty but intentional local state, especially when a narrow visual fix is discovered on top of a larger unreviewed WIP batch.

## Preserve dirty current state before continuing

- If the user says to keep the current working state, create a clearly named local WIP branch from the current base and commit the whole intended Unity project subtree there.
- Stage only the intended project subtree, e.g. `git add -- LedgeBoardGame/`; explicitly exclude repo-root reference/import dirs such as `kit-import/` and `kit-import-v6/`.
- Label the commit as WIP/not PR-ready and record that package/project-setting drift is preserved for state capture, not reviewed for merge.
- Branch the next narrow fix from this WIP commit so Unity MCP screenshots reflect the real current editor state.

## Keep narrow fixes landable

- A fix branch based on a WIP preservation commit is useful for local verification but is usually not the clean PR branch.
- After review approval, commit the narrow fix path-scoped on the WIP-based branch.
- For landing, prefer cherry-picking the single narrow fix commit onto a fresh branch from `origin/main`, then open a clean one-file PR. Keep the WIP preservation branch for separate review/landing.
- After the clean PR merges, treat the WIP branch as historical/provenance unless the user explicitly wants to continue from that runtime state; do not assume it is still a safe integration base.

## Re-triage WIP after a narrow fix lands on main

A WIP preservation branch can become stale or mixed after a narrow fix is cherry-picked and merged to main. Before slicing more work out of the WIP branch:

- Compare `main` to the WIP commit with `git diff main...<wip>` and inspect mixed files, not only file names.
- Watch for files that contain both useful WIP hunks and stale pre-fix hunks. Do not classify them as simply “already landed” or “exclude forever.”
- Use the rule: **main is authoritative for the already-merged fix; re-derive only the needed WIP hunks on top of main.** Never restore a whole WIP file that would regress a merged PR.
- Ask reviewers specifically whether any “excluded” file still has functional hunks needed by the next slice.

Concrete Ledge lesson: WIP `BoardViewHud.cs` contained useful `LayoutChanged` subscription/header/height hunks, but also reverted the merged PR #5 `HorizontalLayoutGroup.childControlWidth=true` fix back to `false`. Correct handling was not “exclude BoardViewHud everywhere”; it was “preserve `childControlWidth=true` from main, and selectively re-derive only the needed functional delta.”

## Slice compile-coupled features by hunks, not files

When a large WIP batch adds several panels through one shared orchestrator such as `GameController.cs`:

- Map hard references from the orchestrator to each new class before proposing slices.
- Slice by compile-coherent feature hunks: each slice should include only the orchestrator hunks that reference classes included in that same slice.
- After hunk staging, run a compile check before visual QA; a stray reference to a later panel should be caught immediately.
- Treat package/ProjectSettings drift as excluded by default unless source-grounded as required. Dependency removals should go through the project dependency workflow, not ride inside UI slices.
- For files with unattributed hunks (`MultiBoardPanZoom.cs`, `LedgeYouPanel.cs` in the session), require per-hunk attribution before assigning them to a slice.

## BoardThumbStrip / BoardViewHud interaction lesson

If a new UI control changes the comparison/opponent board outside the existing top-right HUD buttons, the top-right HUD may need to observe layout changes.

Pattern:

- The new control calls a layout API like `SetOpponentBoardId()`.
- The layout raises an event such as `LayoutChanged`.
- Any existing HUD label displaying `Board N` must subscribe and refresh, or it can go stale after the new control is clicked.
- Re-derive the subscription on top of main: add `LayoutChanged += Refresh` during initialization and unsubscribe in `OnDestroy`.
- Preserve previously merged containment fixes such as `childControlWidth=true`.

## uGUI row-overflow pattern

Symptom: a top-right HUD row like `< Board 1 >` clips off the screen edge even though the parent panel is anchored correctly.

Likely cause: a `HorizontalLayoutGroup` has `childControlWidth=false`, so children keep their default RectTransform widths and ignore intended `LayoutElement` preferred/min widths.

Fix pattern:

- Give fixed controls (`<`, `>`, icons) explicit `LayoutElement.minWidth/preferredWidth` values.
- Give the center label a reasonable `minWidth` and `flexibleWidth=1`.
- Set the row `HorizontalLayoutGroup.childControlWidth=true`, `childForceExpandWidth=false`, and let the label take remaining width.
- Verify with rect metrics, not screenshots alone: child max-x should be within panel and screen bounds.

## Verification packet pattern

- Capture before/after portrait screenshots at the failing resolution.
- Capture landscape regression.
- Record rect metrics for panel, row, and clipped controls.
- For seat-count-gated UI, verify both absent and present ranges (e.g. 3–5 seats no strip; 6–8 seats strip visible).
- Verify interactions, not just static layout: e.g. clicking a seat thumb changes the right board and updates the existing `BoardViewHud` label.
- Restore Play mode, PlayerPrefs, and custom render resolution after capture.
- Route source reviewers for layout semantics and Claude Design for visual approval.

## Procedural uGUI chrome: avoid auto-size-only validation

When adding runtime-created overlay chrome (thumb strips, HUD rows, floating panels) in Unity uGUI:

- Do not trust `activeInHierarchy=true` or screenshot existence as proof that the control is visible. Always capture `RectTransform.GetWorldCorners()` and `rect.width/height` for the root and key child rows.
- A `ContentSizeFitter` + `HorizontalLayoutGroup` stack can collapse a procedurally-created root to `0×0` even though its component exists and is active. Prefer deterministic sizing for roots: compute width from data (seat count, label width, thumb min/preferred widths, spacing, padding), clamp to canvas width minus safe edge insets, then set `rootRect.sizeDelta` explicitly.
- For data-count-gated controls, prove both sides of the gate with metrics and pixels: absent at the low-count case, visible/non-zero at the high-count case, and hidden outside the relevant mode.
- If a new control changes shared layout state directly (e.g. `SetOpponentBoardId`), inspect the existing label via component fields or visible text and prove the label updates after the direct state change; `GetComponentsInChildren` by name can miss inactive/private label fields, so reflection/field access may be needed for diagnostic probes. Avoid loose text searches like `StartsWith("Board ")` when unrelated labels may match (e.g. `Board skin`).
- For button-driven chrome, verify the actual `Button.onClick` path in addition to directly calling the layout API. A source reviewer may correctly flag that a clicked button can trigger a rebuild that destroys its own GameObject; exercise `button.onClick.Invoke()` (or a real click when possible), confirm the target layout state changes, thumb count remains stable, and the console stays error-free.
- For width-gated procedural strips, compute the root width from the live canvas width and then derive per-thumb widths from that already-clamped root width. Do not clamp the root to a minimum that can exceed the canvas on narrow/portrait layouts; prefer ellipsized/truncated thumb text over horizontal overflow. Set thumb `LayoutElement.minWidth/preferredWidth/flexibleWidth` from the computed thumb width so `HorizontalLayoutGroup.childControlWidth=true` can actually compact children.
- If GameView resolution forcing is unreliable, add a synthetic RectTransform/Canvas probe for the target narrow size (for example 720×1280), instantiate the chrome against it, and record root bounds/width and child LayoutElement widths. This is a layout proof, not a replacement for pixel screenshots, but it catches clamp math regressions without fighting the editor window.
- Treat Unity console warnings separately from compile errors: record `errorCount` first, then classify warnings as pre-existing/editor lifecycle warnings vs newly introduced runtime warnings before blocking a visual review.

## Design lane closure before commit

When Claude Design returns `approve_with_notes` with a small `recommended_before_commit` visual polish item, do not treat “approve” as permission to ignore that note if it is cheap and inside the same slice. Route the exact tiny follow-up back to Claude as the canonical repo writer, constrain it to the named file/element, and keep carry-forward items explicitly out of scope.

When Claude Design explicitly says there are no blocking visual issues and the final recommendation is to commit the scoped files, do **not** expand the branch late for ordinary non-blocking notes. Record the notes as carry-forward polish in the PR body/checkpoint and land the already-approved slice. Only fold in Design feedback before commit when it is a blocker, a `recommended_before_commit` item, or the user explicitly asks to include it now.

If the persistent Claude Code resume session is unavailable during the final commit step, do not block landing after approvals. Send a self-contained commit packet to a fresh Claude Code invocation with exact stage paths, prohibited paths, commit message/body, and verification commands; record the lost resume handle in closure notes. Preserve the rule that Claude, not Hermes, performs the normal tracked repo write.

## Runtime screenshot reliability for practice-mode UI

When verifying LedgeBoardGame practice UI in Unity MCP, do not trust screenshot filenames or prior runtime metrics by themselves. A screenshot can capture the title/lobby while a stale metric probe still sees runtime objects from an earlier play state. Make screenshots review-ready only after a fresh, internally consistent play setup:

- Exit Play mode before changing seat count. `GameController.ConfigureNetwork(...)` must run before `Start`; calling it after `_gameState` exists correctly throws.
- In edit mode, disable the lobby bootstrap component and its canvas if bypassing the title/lobby for practice captures.
- Configure `GameController` (`NetworkMode.Local`, owned seat, seat count) before entering Play mode.
- After entering Play mode, verify the controller is actually enabled. The lobby bootstrap can leave `GameController.enabled=false`; if you intentionally disabled the bootstrap, explicitly enable the controller and wait a frame before probing/capturing.
- Before accepting a screenshot, probe visible gameplay state: controller enabled, `MultiBoardLayout` present and in `Comparison`, strip/button count expected, and at least one board/presenter/canvas object active. If the screenshot is visually title/lobby, discard it even if strip metrics were logged.
- For component-color probes, filter for `gameObject.activeInHierarchy`; otherwise stale/inactive duplicate UI objects from earlier play-mode attempts can produce mixed old/new colors.
- If a probe script itself fails to compile because of namespace collisions (for example `Image` resolving as a namespace), fix the diagnostic script with fully qualified types (`UnityEngine.UI.Image`) rather than treating it as a project compile failure.
- Prefer the real lobby flow for practice-mode verification when validating UI gating: start from a clean Play session, click the title `Practice` path, set the `SeatsSlider`, click `START PRACTICE GAME`, wait, then force `MultiBoardLayout.ViewMode.Comparison` only if the specific test needs the strip visible. Direct `ConfigureNetwork(...)` calls after `GameController.Start` are expected to throw and should not be used as the normal probe path.
- If Unity MCP screenshot routes fail after valid runtime setup (`ScreenCapture`, `ReadPixels`, offscreen UI camera, or scene/camera capture), do not silently reuse stale/title-screen PNGs. Mark screenshots unavailable, preserve the exact capture failure in the checkpoint, and use source diff + active runtime metrics (`activeInHierarchy`, strip bounds, thumb counts, swatch/caption colors) for source-review approval when the patch is a tiny constants-only polish. Design review can then explicitly decide whether pixels are required before commit/merge.
- For active UI component probes, filter both the target component and parent object by `gameObject.activeInHierarchy`; otherwise stale inactive duplicates from earlier Play attempts can mix old/new swatch or caption values and create false regressions.

## Claude Code session-resume path pitfall

Claude Code saved sessions are project-directory scoped. For the LedgeBoardGame writer session, the long-lived Claude session may live under the nested Unity project path `E:/GitHub/Magi-AGI/LedgeBoardGame/LedgeBoardGame`, not the repo root `E:/GitHub/Magi-AGI/LedgeBoardGame`. Even `claude --resume <session-id>` can return `No conversation found with session ID` when invoked from the parent repo root, while the JSONL exists under `~/.claude/projects/E--GitHub-Magi-AGI-LedgeBoardGame-LedgeBoardGame/`. Resume Claude from the same nested workdir used to create the session; git commands still work from that subdirectory. If a self-contained commit packet must run from repo root, either run fresh Claude intentionally or keep resume in the nested workdir and let Claude execute `git` normally from there.

## PR creation / merge automation quirks on Windows/MSYS

For Ledge triad branches that get pushed to GitHub via the terminal, keep the automation boring and verifiable:

- `gh pr create` prints the PR URL but does not accept `--json`; create the PR first, then run `gh pr view <number-or-branch> --json number,url,state,title,mergeStateStatus,headRefName,baseRefName` for structured state.
- On this Windows/MSYS surface, avoid `/tmp/...` as a cross-tool handoff path between bash redirection and Windows Python `pathlib`; use repo-local/profile-local paths or parse the `gh pr create` URL directly.
- Use `printf '%s\n' '--- section ---'` for shell section headers. A bare `printf '--- section ---\n'` can be parsed as an option in some environments.
- After merge, independently verify `gh pr view <n> --json state,mergedAt,mergeCommit`, `git checkout main && git pull --ff-only origin main`, and `git show --name-status --oneline HEAD` before starting the next slice.


Pattern from the SEATS strip slice:

- Store the pasted `TRIAD_DESIGN_REVIEW` in the checkpoint directory before acting on it.
- Split design feedback into: blocking issues, cheap before-commit fold-ins, and carry-forward polish.
- If there is a cheap fold-in (for example a label contrast/tracking adjustment), ask Claude for a source patch with “do not touch placement/layout/behavior/carry-forward items.”
- Verify with source grep/readback, `git diff --check`, Unity compile probe, and one targeted screenshot/metric if the change is visual.
- Exit Play mode after the screenshot and record final `play=False`, `compiling=False`, console status, and the new screenshot path.
- Only then ask for commit approval / perform scoped commit packaging.

## Claude Design / DesignSync handoff quirks for Ledge slices

When routing tiny Ledge visual-polish slices to Claude Design:

- It is acceptable to ask for a **metrics-only design review** when screenshots are unavailable, but make that explicit in the handoff and let Claude Design decide whether pixels are required. Include the source diff, runtime metrics confirming exact visual constants, source-review verdicts, and the exact screenshot blocker. Do not reuse stale/title-screen PNGs as evidence.
- For constants-only polish, reviewers can approve on metrics if the values are directly measured at runtime (for example active `SkinChip` color, `YOU` caption color/size/tracking, strip bounds, thumb counts, and gate state).
- If DesignSync upload hits max-turns, do a read-only retry first: `get_project` + `list_files` the prefix. If all expected files are already present with no extras, record `uploaded_and_verified` and do not write again.
- DesignSync may reject `.patch` files with inferred `text/x-patch`; retry the same planned upload with the patch content treated as `text/plain`, then verify all expected files and no extras. Capture the retry as an idempotent verification pattern, not as a durable claim that DesignSync is broken.

## WIP slice sequencing after SEATS strip polish

After cp047/cp048 SEATS strip work, avoid continuing to touch `BoardThumbStrip.cs` for near-noop visual tweaks unless there is a real blocker. If the strip header already uses `LedgeUITokens.Ink`, treat residual `SEATS N` contrast concerns as a later batched visual pass.

For the remaining WIP branch, the preferred next feature slice is the **End-of-game recap panel** before takeback when the goal is smallest compile-coherent PR:

- Include `LedgeEndOfGamePanel.cs/.meta`, additive `StatusLog.GetRecentLines(int)`, and only minimal `GameController` end-of-game wiring.
- Re-derive hunks manually on top of `main`; never take WIP `StatusLog.cs` or `GameController.cs` wholesale.
- Exclude the WIP `StatusLog` TMP wrapping migration unless the slice specifically verifies that API version on `main`.
- Exclude takeback prompt/network-handler hunks, `LedgeSkinCatalog`, `LedgeYouPanel`, `MultiBoardPanZoom`, `BoardViewHud`, package/project settings drift, and import dirs.
- Ask reviewers to check for stray references to `LedgeTakebackPrompt`, `LedgeSkinCatalog`, visitor/control-handoff code, and whether the game-over call site can repeatedly re-show the takeover after `GameOver`.

## User-facing decision UX

Do not rely only on Hermes `clarify` picker for landing/upload choices. If the user says they cannot see options, restate choices in normal chat text and recommend a default. For external writes like DesignSync uploads, require explicit approval after the plain-text options are visible.
