# Unity MCP and UI Review Lanes

Scope: Unity MCP relay pinning/routing/recovery, MCP-first workflow cadence, TestRunner-API harness-drift pitfalls, reaction-coupled-motion authoring, camera-capture caveats, uGUI Play-mode review discipline, PR follow-up hygiene, and the Claude Design fourth review lane for Unity UI/visual work.

## MCP relay pinning

*(canonical from `unity-mcp-relay-pinning.md`, config example + stall recovery from `unity-mcp-game-tuning-lessons.md`)*

- The Unity relay `--project-path` match is **literal**: the editor registers `project_path` as `Application.dataPath` (not the project root) — forward slashes, trailing `/Assets`. A missing/mismatched path can connect to the wrong/first discovered editor or connect with zero useful tools; "connected" in the MCP list is not sufficient proof.
- Discovery files under `~/.unity/mcp/connections/bridge-*.json` hold the authoritative live `project_path`, `editor_pid`, named-pipe path, and protocol version — read those first when pinning multiple editors. Project-local legacy MCP servers can shadow/confuse the picture; check `claude mcp list`/`claude mcp get <name>` from the target workdir before removing anything.
- Example per-editor Claude Code MCP pin:
```json
{
  "unity-inkling": {
    "command": "C:\\Users\\Lake\\.unity/relay\\relay_win.exe",
    "args": ["--mcp", "--project-path", "E:/GitHub/Magi-AGI/Inkling/Inkling/Assets"],
    "env": {}
  }
}
```
- **Verification sequence before continuing Unity work:** (1) configure one MCP server per editor with the exact bridge-JSON `--project-path`; (2) reconnect/list MCP servers from the target workdir; (3) do a real `tools/list` discovery check (Unity_RunCommand, Unity_GetConsoleLogs present) — don't stop at "connected"; (4) run a minimal identity probe requiring at least `Application.productName`, `PlayerSettings.productName`, `Application.dataPath`, active scene path, `Application.unityVersion`; (5) run `Unity_GetConsoleLogs` for errors/exceptions before claiming compile health; (6) only then continue writer/reviewer packets or ask for subjective playtesting.
- Minimal C# identity probe:
```csharp
using UnityEngine;
using UnityEditor;
using UnityEditor.SceneManagement;

internal class CommandScript : IRunCommand
{
    public void Execute(ExecutionResult result)
    {
        result.Log("Application.productName=" + Application.productName);
        result.Log("PlayerSettings.productName=" + PlayerSettings.productName);
        result.Log("Application.dataPath=" + Application.dataPath);
        result.Log("ActiveScene.path=" + EditorSceneManager.GetActiveScene().path);
        result.Log("UnityVersion=" + Application.unityVersion);
    }
}
```
- Pitfalls: some relay/debug tools (e.g. `_server_info`) may list but fail in production mode — prefer normal Unity tools. `Unity_RunCommand` can return a generic `UNEXPECTED_ERROR: Object reference not set to an instance of an object` for certain reflection-heavy snippets even when simpler compile probes work — keep smoke probes minimal, use typed references/imports, and for asset-backed checks compile a typed command using `AssetDatabase.LoadAssetAtPath<T>()` (verifies both compile and serialized-value loading).
- **Stall/no-callback recovery:** if `Unity_RunCommand`/TestRunner reaches the intended editor but then stalls, produces no callback, or seems stuck after source/scene edits, don't wait indefinitely — record the no-verdict state, then try a bounded recovery: save/avoid unsaved-scene loss as appropriate, reopen the active scene with `EditorSceneManager.OpenScene(scene.path, OpenSceneMode.Single)`, wait for compilation/import to settle, and rerun a minimal compile-status probe (`EditorUtility.scriptCompilationFailed`, `EditorApplication.isCompiling`, console errors) before killing/relaunching broader verifiers.
- **MCP smoke-test alternative:** if Claude Code's `/mcp` UI/tool discovery is ambiguous, a direct JSONL smoke test against `relay_win.exe --mcp --project-path <dataPath>` can confirm `tools/list` returns Unity tools, relay logs show `Discovery filter: projectPath=<dataPath>` and `Connected to Unity`, and `Unity_RunCommand` compiles/executes in the intended editor. Use line-delimited JSON for this — Content-Length framing can hang depending on relay behavior.
- **Routing preference when multiple MCP surfaces exist:** prefer a project-specific relay MCP server (e.g. `unity-ledgeboardgame` pinned to `.../Assets`) over legacy/fallback servers (`mcp-for-unity`); if the legacy route fails but the relay succeeds, don't block UI/game work on debugging the legacy route unless the task is specifically MCP maintenance. If the current session doesn't yet expose newly-added native MCP tools, route calls through the persistent Claude Code session as the bridge and pick up native tools next session/reload rather than blocking.

## MCP-first workflow cadence for new Unity game workstreams

*(from `unity-game-mcp-first-stepwise-rules-orientation.md` — process/cadence rule, not a technical pitfall)*

Do not treat a new Unity game workstream as license to immediately run a full writer/reviewer synthesis-and-implementation loop. Preferred cadence: (1) configure and verify the project-specific Unity MCP route first (exact `Application.dataPath`, identity probe: product name, data path, active scene, tool list, console-log access); (2) report only current capability — say what's connected vs. still unavailable, don't imply repo/gameplay access beyond what CLI-level config proved; (3) do a bounded, explicitly read-only orientation pass over the design/source repo (map of authoritative sources, implemented surfaces, design/code tensions); (4) ask **one** rules question at a time — present the single most-blocking design fork, not a menu; (5) delay triad implementation until the user explicitly approves that next phase; (6) treat old deadlines as historical if the user reframes scope — reset around current collaboration rather than carrying prior urgency forward. Packet hygiene: label broad summaries as orientation, not an implementation plan; preserve the user's latest corrections as governing notes; don't let stale `state.json`/todos pull the session back into a broader plan after the user has recentered it.

## TestRunner-API/harness-drift pitfalls specific to ad-hoc verifiers

*(from `unity-mcp-game-tuning-lessons.md`)*

- Don't hardcode the return type of `TestRunnerApi.Execute(new ExecutionSettings(filter))` in an ad-hoc harness — in Unity 6000.4.1f1 it returns a string/GUID-like run id, not `int`; use `var` (or the exact API type for the installed Unity version). A harness compile error like `CS0029: Cannot implicitly convert type 'string' to 'int'` is a **dynamic verifier bug**, not proof the project/test assemblies failed to compile — fix the harness and rerun before reporting a source compile failure.
- Before adapting an older broad Unity verifier, inventory the current `[Test]`/`[UnityTest]` method names — renames during a checkpoint can make direct-method-invocation harnesses fail even when the project compiles cleanly; stale harness method names are verifier drift, not source failure. Prefer a focused source+Unity verifier first, then a broad filtered verifier refreshed from the live method inventory.

## Reaction-coupled motion / reaction-impulse authoring

*(from `unity-mcp-game-tuning-lessons.md`, plus small verification-checklist addition from the dropped `unity-reaction-matrix-inspector-tuning.md`)*

When a "reaction changes pixels but doesn't move" bug comes in, distinguish three mechanisms before tuning: (1) **vorticity amplifies existing curl; it does not create motion from rest** — raising per-ink vorticity won't spread a still reaction front if velocity is zero; (2) **product/reaction matrices may be concentration-only** — e.g. `AffinityGroup.productMatrix` changes concentration but can't encode velocity; don't smuggle motion design into matrix edits unless the schema actually supports it; (3) **motion needs an explicit impulse path** — prefer a small, flag-guarded reaction-impulse MVP over broad schema work.

Implementation lessons (Inkling fire→plant):
- Use **final clamped deltas**, not raw product terms, for reaction magnitude (e.g. `min(fireProduced, plantConsumed)`), so the impulse effect is scoped to genuine conversion without touching the affinity assets themselves.
- A scalar `grad(reactionMagnitude)` can be exactly zero on a straight thin reaction front — explicitly ask in review whether the proposed direction produces nonzero motion on a flat two-species boundary. A working MVP direction: `outDir = grad(plantSeeded + plantGrown) - grad(fire)` (points from fire into fuel), curl = `perp(outDir)`, weaker expansion along `outDir`. Use a small neighborhood max/sum of reaction magnitude as gate/amplitude when the reacting cell and the best front-normal cell differ (note the resulting one-cell-thickening side effect in reviewer focus).
- Scale injected velocity by the same dt/substep convention as other impulses (e.g. `FrameDeltaTime / Timestep`, not `dt²`, so substeps don't multiply energy) — apply after pressure projection/obstacle boundary (else projection cancels it) then reapply the obstacle boundary; apply before vorticity if vorticity should amplify the seeded motion.
- Keep a deterministic opt-out (e.g. `SimDriver.EnableReactionImpulse=false`) for harnesses needing concentration-only baselines, and record whether the playtest default is on or the harness default is off. Reviewer packets should include a straight-front test: does a flat boundary produce nonzero bounded velocity with the feature on and zero with it off?

**Generalizing into a data-driven reaction-impulse matrix** (once a hardcoded special case proves out): add an `AffinityGroup`-level reaction-impulse matrix parallel to `productMatrix` with the same 6 pair columns; document the authoring convention (for `A×B`, direction = `grad(slotB) - grad(slotA)`, A toward B; for `A+B→C` put signed intensity in row `C`, negative inverts direction); accumulate a vector field (`RGFloat`/`RWTexture2D<float2>`) rather than a scalar when direction is already encoded, so the apply pass stays generic and doesn't hardcode particle indices; keep motion strength independent of conversion speed (e.g. slow the concentration conversion rate while raising impulse coefficients separately); be explicit in code comments about dt units to avoid double-dt review flags; treat "single nonzero output row per pair" as an MVP-only convention — flag it as a future authoring footgun (copied negative rows or multiple product rows could cancel/amplify) and plan inspector validation before expanding authoring; keep a harness opt-out and record new tunables even when the feature defaults on for playtest.

**Custom `[CustomEditor]` inspectors hide new serialized fields.** Adding fields to a ScriptableObject (e.g. `reactionImpulseMatrix`, `reactionImpulseCol4/5`) is not enough for designers to see/author them if a `[CustomEditor]` (e.g. `AffinityGroupEditor`) overrides `OnInspectorGUI()` and only draws the old fields — the asset YAML gets the values and runtime code can read them, but the inspector must be updated with matching `SerializedProperty` fields (or a `ReorderableList`) before anyone can author them. Prefer exposing tuning where the concept lives (per-reaction coefficients on the asset) over hiding game-feel only in global scalars. Verification checklist worth keeping: after such an editor change, confirm both real compile (`EditorUtility.scriptCompilationFailed == false`) *and* asset-level serialization exposure (`new SerializedObject(asset).FindProperty("newField") != null`); for compute-driven features also confirm kernels still import, e.g. `shader.HasKernel("InkInteractions")` / `shader.HasKernel("ApplyReactionImpulse")`, and check Error/Assert/Exception console counts. Also watch for **scene-serialized overrides shadowing new C# defaults**: once a scene component (e.g. `SimDriver` on `Main.unity`) has pinned a value for a `[SerializeField]`, changing the C# default afterward does nothing for that scene instance — verify the *live serialized component value* via `SerializedObject`/`FindProperty` on the active scene object, not just a text grep of the `.unity` YAML (newly-added fields may not even be present on disk yet) or the C# initializer.

## Camera capture caveat: ScreenSpaceOverlay UI

*(from `unity-overlay-camera-capture-caveat.md`)*

`Camera_Capture` can capture the scene camera but may **omit `ScreenSpaceOverlay` uGUI**; `ScreenCapture.CaptureScreenshot` may also be unavailable in MCP environments if classified as requiring user interaction. This creates a real mismatch: runtime metrics can prove an overlay exists while the camera image shows only the scene/board. Workaround for visual-review evidence only: (1) confirm metrics first (overlay active, canvas sorting/order, target bounds, colors/text); (2) in a throwaway runtime command, temporarily set `canvas.renderMode = RenderMode.ScreenSpaceCamera` and `canvas.worldCamera = activeCamera` (preserve/confirm sorting order); (3) capture via `Camera_Capture`; (4) explicitly record the canvas-mode change was runtime-only, not a source change; (5) exit Play Mode/reset scene state before commit. This proves panel pixels/layout/alignment/spacing/modal treatment and source-level sorting metrics; it does **not** fully prove exact normal-GameView pixels under the production `ScreenSpaceOverlay` path or live HUD suppression in the full normal game-controller path if the screenshot used a standalone panel instance. Disclose the caveat explicitly to any design reviewer, and treat a natural full-path GameView capture as an opportunistic follow-up.

## Unity UI: MCP routing, Play-mode capture discipline, and uGUI layout pitfall

*(from `unity-ui-mcp-triad-lessons.md` and `unity-ui-mcp-visual-loop.md` — the layout pitfall is stated once; both files independently describe the same rule with different example UIs)*

- **MCP routing:** prefer a project-specific relay server (e.g. `unity-ledgeboardgame --project-path .../Assets`) over legacy `mcp-for-unity`; if the current session doesn't yet expose new native MCP tools, route through the persistent Claude Code session as the bridge and pick up native tools on the next session/`/reload-mcp` rather than blocking. Run `Unity_GetConsoleLogs` after every writer pass and record the error count — don't rely on self-report alone.
- **Edit-mode is misleading for runtime-instantiated UI.** A scene/edit-mode camera capture can return an empty/gray baseline for UI that only exists at runtime — treat that as evidence a Play-mode baseline is required, not as proof the UI is missing.
- **Play-mode capture procedure:** save relevant PlayerPrefs values first (record prior `hasKey`/value); touch only the narrow keys needed for the target route, then restore them exactly afterward (e.g. clearing `ledge.playerName` alone can force a first-launch Setup flow — also restore `ledge.boardSkin`, `ledge.tutorialNudgeShown`); enter Play mode via safe UI routes/public callbacks/reflection, avoiding Host/Join/network flows unless explicitly requested; capture screenshots to the triad **state folder outside the repo** (e.g. `profiles/<profile>/triads/<workstream>/screenshots/<checkpoint>/...`), never into the game repo; exit Play mode and confirm `isPlaying=false`; run `Unity_GetConsoleLogs`/error-filter check; have the coordinating agent independently open the screenshots with vision before declaring a visual pass verified (don't trust a sub-agent's self-report of what a screenshot shows).
- **uGUI LayoutGroup pitfall (recurring failure mode, two independent worked examples):** children declare desired size via `LayoutElement`, but the parent `HorizontalLayoutGroup`/`VerticalLayoutGroup` has `childControlWidth=false` or `childControlHeight=false` on the relevant axis — result is collapsed panels, vertical one-letter-per-line labels, overlapped rows, or action buttons absorbing slack (observed on both axes: a tutorial overlay's action buttons overlapped body text because a `VerticalLayoutGroup` had `childControlHeight=false`; a setup screen's two panels/skin grid collapsed with one-word-per-line headlines and clipped scroll grids because `childControlWidth=false`). Fix: turn on `childControlWidth`/`childControlHeight` on the parent layout group for whichever axis should honor `LayoutElement` sizes; keep `childForceExpandHeight=false` on action rows/buttons unless vertical fill is intended; give major panels/rows explicit min/preferred dimensions with enough text-wrap headroom; use a get-or-add `LayoutElement` helper to avoid duplicate components on repeated calls; verify with a **Play-mode** screenshot plus `RectTransform`/runtime metrics — not edit-mode scene inspection. `RectTransform` metrics are also a useful backup verification path when the agent itself cannot read back its own screenshot file.
- **Review-packet shape for Unity UI fixes:** pre-fix and post-fix screenshot paths, exact changed files, Unity console error count after compile/domain reload, Play-mode cleanup status (`isPlaying=false`), PlayerPrefs before/during/after if touched, and explicit reviewer focus on layout robustness/resolution fragility/hidden layout regressions vs. deferred aesthetic residuals (e.g. ScrollRect reachability, fixed-width-panel fit at target resolution with an explicit later task for responsive/phone work, missing scrollbar/fade affordance) — these can be deferred once functionality is proven and the pass's target was collapse/overlap, not polish.

## PR follow-up hygiene for visual/UI branches

*(from `unity-ui-fourth-lane-pr-followup-lessons.md`)*

1. Keep a follow-up branch scoped to one visual problem — prove `origin/main...HEAD` is self-contained before pushing even if there's unrelated local dirt.
2. Use the **original** Unity worktree (not a clean sibling `git worktree`) when screenshot truth matters and the open editor/MCP relay is bound to it.
3. Split owner-file conflicts early: if a further requested fix touches dirty/untracked files, defer it and fix only the clean owner file; record the blocked follow-up explicitly instead of mixing partial local work into a visual PR.
4. Upload a Claude Design handoff (before/after screenshots, landscape/regression screenshots, route-cleanup screenshots, `TRIAD_DESIGN_REVIEW` prompt — schema below, shared with `claude-design-fourth-lane-worktable.md`) before packaging/committing a visual change; treat "approve with notes" as mergeable only if the notes are explicitly nonblocking, and carry them into the PR body rather than expanding the branch late.
5. After design approval, run final micro-verifications before commit: a round-trip resize while the panel stays open (for responsive layout changes), a breakpoint-boundary probe, console-clean check, PlayerPrefs restore, and `git diff --check` on the intended files.
6. If Claude Code hits `error_max_turns` after doing real work, inspect actual state (screenshots, `git status`, JSON subtype) and send a no-tools status prompt before deciding whether to continue, commit-only, or retry. (The generic recovery procedure for Claude-Code session/quota exhaustion itself lives in the dedicated session-limits/recovery reference, not here.)
7. Open the PR only after proving the diff: after push/PR-create, run `gh pr diff <n> --name-only`, check PR stats/mergeability/checks. Dirty local files can remain uncommitted if they're excluded from `origin/main...HEAD`.

PR body should preserve scope: exact branch/commit, exact PR diff file list, Unity MCP binding + console status, runtime screenshots/audits, all reviewer verdicts (including Claude Design), an explicit carry-forward list for nonblocking notes, and a note that unrelated dirty local files were excluded.

## Claude Design as the fourth review lane

*(from `claude-design-fourth-lane-worktable.md`)*

Claude Design is a **visual/product-design review lane**, not the compile/runtime/source authority — never ask it to determine Unity compile/runtime truth, PlayerPrefs cleanup, branch cleanliness, or CI correctness.

Loop: writer implements/captures real artifacts from actual runtime/source → coordinator packages screenshots/preview/README/manifest/design-review prompt → upload/verify in the Design project (DesignSync when available) → design review runs, verdict pasted back → coordinator records the verdict as a checkpoint and relays blocking/nonblocking findings alongside the code reviewers' → writer resolves → code reviewers re-check source/runtime risk → Design reviews visual quality again after new screenshots.

Ask Design to review: hierarchy/scan order, density/breathing room, typography/legibility, accessibility/hit-targets, visual consistency across states, mobile/portrait fit, whether deferred polish should block merge, design-system/brand fit, whether the result feels intentional vs. merely clamped/fixed.

Handoff packet (staging directory): `README.md` (PR/task context, what's verified, known deferred items), `design-review-prompt.md` (schema below), `manifest.json` (project ID, target prefix, file sizes/hashes), `screenshots/`/`previews/` (actual runtime captures). Use non-colliding prefixes: `handoff/<workstream>-<checkpoint>-<date>/`, `previews/<workstream>-<checkpoint>-<date>/`.

```text
TRIAD_DESIGN_REVIEW
reviewer: Claude Design
verdict: approve | approve_with_notes | changes_required | blocked
visual_blocking_issues:
  - ...
visual_non_blocking_issues:
  - ...
hierarchy_density_accessibility_notes:
  - ...
design_system_or_brand_fit:
  - ...
recommended_visual_verifications:
  - ...
questions_for_claude:
  - ...
END_TRIAD_DESIGN_REVIEW
```

**Worktable/dirty-worktree lesson:** when a follow-up touches Unity UI with a live Unity MCP relay, prefer the original Unity worktree if that's the path the editor/relay is bound to — a clean sibling `git worktree` can break screenshot truth because Unity remains attached to the original path. If the original worktree is dirty, ask the writer for a read-only ownership/worktable checkpoint before writing; split clean targets from dirty-owned targets rather than blocking everything; stage only explicit intended paths and verify `git show --name-status` after commit to confirm unrelated dirty files didn't sneak in.

**Merge gating:** a pasted Design verdict of "approve to merge; follow-up X/Y" is enough to record the design lane as approved, but merge still requires explicit user approval. After merge, record PR state/merge commit, local/remote branch status, whether unrelated dirty files remain, and the design-approved follow-up priorities so the next checkpoint packet can start from them.
