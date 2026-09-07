# Unity MCP relay verification and TestRunner patterns

Consolidated from Inkling/LedgeTCG/general Unity triad checkpoints. Use this whenever a triad
checkpoint needs Unity runtime evidence through a Hermes/Unity MCP relay, regardless of which
Unity project or feature is involved. For Inkling-specific physics/tuning lessons, see
`references/inkling-fluid-thermal-simulation-tuning.md`.

## The three verification tiers — never conflate them

Every Unity checkpoint report should separate:

1. **Source/static checks**: `git diff --check`, serialized scene/asset grep, source invariants.
2. **Unity compile/editor checks**: `Unity_RunCommand`, console logs, compile status.
3. **Playtest/runtime/visual checks**: actual Test Runner results, scenario harness metrics, or a
   real screenshot.

Do not report "runtime green" from tier 1 or 2 alone. A minimal compile/identity probe should log:
`Application.dataPath` (must match the target project's `.../Assets` path — a control room with
multiple Unity MCP entries can be silently pinned to the wrong project), active scene path/name,
`EditorUtility.scriptCompilationFailed == false`, `EditorApplication.isCompiling`/`isUpdating`,
`EditorApplication.isPlaying`, and console error count (classify warnings separately as pre-
existing/tool-induced vs new). If Hermes has no native MCP entry for a project, the relay can be
probed ad hoc over stdio JSON-RPC:

```python
import subprocess, json, threading, queue, time

p = subprocess.Popen([
    'C:/Users/Lake/.unity/relay/relay_win.exe',
    '--mcp',
    '--project-path', 'E:/GitHub/Magi-AGI/Inkling/Inkling/Assets',
], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
   text=True, encoding='utf-8', errors='replace', bufsize=1)
# Start stdout/stderr reader threads into queues.
# Send initialize, then notifications/initialized, then tools/list,
# then tools/call with name Unity_RunCommand / Unity_GetConsoleLogs.
```

A successful `initialize`/`tools/list` only proves the MCP wrapper started — it does not prove
Unity editor command execution is healthy; the live editor side can still have a stale/missing
named pipe. If `Unity_RunCommand` reports repeated `ENOENT` for `\\.\pipe\unity-mcp-*`, record
runtime verification as **blocked** and ask for an editor/relay restart rather than claiming
compile/test evidence or concluding "Unity MCP is broken" in general. Keep no-edit verification
scripts and raw JSON outputs under the triad checkpoint/scripts directory, not in the repo, so
verifier attempts don't dirty Unity assets.

## PlayMode TestRunner callback failures

Dynamic `Unity_RunCommand` callbacks are reliable for bounded editor commands and EditMode-style
probes, but entering Play Mode triggers a Unity **domain reload**, which can tear down the dynamic
command's in-memory TestRunner callback registration. The run can start, compile, and return a run
id while no `RunFinished` result file ever appears. This is a **harness limitation**, not a
project failure and not a pass — do not keep retrying the same relay PlayMode harness when the
editor is otherwise healthy.

Triage order:

1. Bounded relay identity/compile probe (see above) to confirm the editor is actually healthy.
2. If a PlayMode run started but never produced `RunFinished`, inspect console logs for a real
   project error from that run first (e.g. `BatchedInjection.compute: Kernel at index (0)/(1) is
   invalid` can appear before any TestRunner completion file — that is a real compile-shader defect
   to fix, not just a harness timeout).
3. If the issue is narrow, prefer a no-repo-write EditMode GPU/runtime smoke via `Unity_RunCommand`
   that never enters Play Mode or relies on TestRunner callbacks (load the `ComputeShader` via
   `AssetDatabase.LoadAssetAtPath`, `FindKernel` the exact production kernels, create minimal
   `ComputeBuffer`/`RenderTexture` inputs matching production bindings, `Dispatch`, read back a
   tiny output, and only call it a pass if there was no exception, output matches expectation, and
   a fresh console-error probe is zero. Avoid referencing package-specific C# structs from the
   dynamic command assembly unless proven available — a raw stride + float-array readback is more
   robust than importing project/package types into the relay command).
4. For full PlayMode suite evidence, present options in plain text: manual Unity Test Runner run
   in the open editor (most reliable), close the editor and run Unity CLI
   `-runTests -testPlatform PlayMode -testResults <path>.xml` only with explicit permission, or
   waive full PlayMode green and proceed with caveats.

**Durable path instead of ephemeral wrappers.** If manual Test Runner works but relay-triggered
PlayMode never writes a completion artifact, don't keep adding ephemeral `Unity_RunCommand`
callback wrappers — the likely cause is PlayMode domain reload tearing down dynamic relay command
state. Use one of:

1. **Preferred:** add a small repo-side Editor-only TestRunnerApi bridge (with `.meta`) that
   registers `ICallbacks` from a normal project assembly and writes JSON/XML results to a known
   path; keep static references to the `TestRunnerApi` and callbacks so they survive after the
   command returns; Hermes/relay only triggers the persistent bridge and reads the result file.
   Poll for the result file; classify a missing callback file as no-verdict, not pass. Query
   console errors separately from test pass/fail. Note: current Unity 6 `TestRunnerApi.Execute(...)`
   can return a `string` run id — use `var runId = ...`, not `int runId`, or the generated command
   fails with `CS0029`.
2. **CI/fallback:** close the editor and run Unity batchmode `-runTests` (releases the project
   lock, slower).
3. **Manual fallback:** Lake runs the Test Runner UI and reports/exports pass/fail counts and
   failing test names/assertion messages — don't guess stale-expectation vs real regression from
   counts alone.

If the editor is already open, batchmode `-runTests` can exit immediately because the project
holds `Temp/UnityLockfile`. Do not kill Unity processes or delete the lockfile without explicit
user approval (other projects may be open). A provisional fallback: build a throwaway harness
outside the repo that compiles the real source/test files by absolute path (don't copy/edit repo
files), includes only Unity-free EditMode tests, pins NUnit to the Unity-compatible classic API,
and is reported as provisional evidence — not a Test Runner substitute; still require native
EditMode/PlayMode verification before calling a slice fully validated.

## Clean-baseline vs current-mirror worktree comparison

When the live working tree is dirty, a large CP stack is interleaved, and the open editor may have
state skew, classify failures with **two disposable git worktrees** outside the live repo rather
than trusting a manually exported TestRunner run:

1. **Clean baseline worktree** at the committed branch tip/merge-base; run the same batchmode/
   TestRunner command there to catalog pre-existing failures.
2. **Current mirror worktree** at the same commit, then apply the live diff + copy untracked files,
   and run the same command there:
   ```bash
   git diff --binary > <checkpoint>/current-dirty-tracked.patch
   git ls-files --others --exclude-standard > <checkpoint>/current-untracked-files.txt
   git apply --whitespace=nowarn <patch>   # in the mirror
   # then copy every listed untracked file, preserving paths
   ```
3. Run graphics-enabled batchmode where compute/GPU tests matter — `-nographics` output is only
   comparable for non-GPU/non-shader test classes; rerun graphics-enabled before drawing shader
   conclusions.
4. Classify: a failure present in both baseline and mirror is usually baseline debt, not a CP
   blocker, unless the current message points to newly-introduced reflection/serialization drift.
   A failure absent from baseline but present in the mirror is a current-stack blocker or stale
   test expectation. If a manual export disagrees with both worktrees, prefer the reproducible XML
   runs and treat the manual result as "to recheck," not latest truth.
5. Route the summary to the writer as evidence; do not let the control room patch the live repo
   from inside baseline/mirror worktrees — only prepare/re-run evidence there, and make the writer
   edit only the live repo.

## Live-relay recovery sequence

Before restarting Unity or reopening scenes after a timeout/no-verdict state, run a bounded
identity/compile probe:

1. `relay_win.exe --mcp --project-path <project>/Assets`, `tools/list` to confirm expected
   surface.
2. `Unity_RunCommand` logging only: `Application.dataPath`, product name, active scene path,
   `scene.isDirty`, `isCompiling`, `isUpdating`, `scriptCompilationFailed`, `isPlaying`.
3. Treat this as "relay recovered" if `dataPath` is correct, scene is clean or intentionally dirty,
   compile/update are false, and `scriptCompilationFailed=false`.
4. Only escalate to scene reopen / relay bridge restart / editor restart if this bounded probe
   fails — protect unsaved scene edits first. Do not harden an earlier timeout into "Unity relay is
   broken" without this recheck.

## Interaction-feel Play Mode harnesses

For a narrow gesture/interaction slice (mouse wheel zoom, drag-pan, hotkeys, comparison/locked-mode
gates) that has mechanical invariants provable before a human feel-check:

1. Keep the diff narrow; package the exact diff + `git status --short --branch` for reviewers.
2. Verify source shape first: `git diff --name-only` matches the allowed file list, `git diff
   --check` clean, removed/remaining symbols read back.
3. Verify Unity binding/compile via the bounded probe above; final console must be 0 errors, no new
   warnings.
4. Build a temporary Play Mode harness: create temporary `GameObject`/`RectTransform`s, attach the
   real component(s) under test, queue `UnityEngine.InputSystem` mouse/keyboard events directly,
   invoke through Unity message dispatch (e.g. `SendMessage("Update")`) so the production path
   runs, then destroy all temporary objects, exit Play Mode, and confirm the scene is not dirty.
   Compute pointer coordinates from the actual target `RectTransform` — a pointer outside the
   temporary rect will silently exercise a fallback path instead of the intended one.
5. Ask for a hands-on feel gate before commit/PR — harnesses prove mechanics, not taste. Present
   plain-text options (UI choice widgets may not render for every client).

Pitfalls: dynamic MCP command assemblies may not define the same preprocessor symbols as project
assemblies (`#if ENABLE_INPUT_SYSTEM` can skip a harness that would otherwise compile fine if
referenced directly); reflection-heavy dynamic scripts can trip the command wrapper even when
direct type binding works — prefer direct types over reflection when reflection isn't essential;
`dotnet build` on generated Unity solutions can fail on missing local VS/Plastic/VisualScripting
analyzer references — treat that as environment noise unless the failure cites the changed source,
and use Unity's own compile/console status as the authoritative C# gate; if Play Mode entry/exit is
async, wait and recheck `isPlaying` before reporting cleanup.

**Commit/PR/merge closure for a feel-gated slice**, once the user explicitly approves the feel
check: (1) authorize the writer to stage exactly the allowed files, commit, push, and open one PR,
naming any untracked directories that must stay untouched, with a final block giving commit SHA,
branch, PR URL, pushed status, checks, and remaining dirty state; (2) independently verify local
HEAD equals the remote branch and PR head, `gh pr diff --name-only` is exactly the allowed list, PR
is open/mergeable, PR body records the Unity/runtime/reviewer evidence, and `gh pr checks` is
reported honestly even when "no checks configured"; (3) treat merge as a **separate** gate — wait
for explicit merge instruction naming the PR number, expected head SHA, base branch, and current
mergeable/checks state; (4) after `gh pr merge --squash --delete-branch`, verify PR state `MERGED`,
merge commit SHA, `origin/main`/local `main` at that commit, merge diff-tree contains only the
allowed files, remote and local feature branches are gone, and the tree is otherwise clean; (5) ask
the writer for the final Lake-facing report from these Hermes-verified facts — don't infer branch
cleanup or main update from the `gh pr merge` success message alone.

## UI: runtime metrics are not the same as pixels

For Unity UI slices, source, runtime geometry, and actual rendered pixels can all disagree:

- Package new files explicitly for reviewers (`git diff` omits untracked `.cs`/`.meta` — use
  staged diffs, `git diff --no-index /dev/null <file>`, or full contents).
- Re-run source reviewers after every source fold-in; a layout fix made after a Gemini/Codex
  approval invalidates that approval — reroute a focused packet with only the new diff.
- **Metrics cannot replace pixels for visible UI.** Non-zero `RectTransform` bounds prove
  active/non-zero size, not that rows fit inside a panel or that buttons don't collide with text.
  Capture and inspect a real screenshot before any design handoff that changes visible layout, and
  treat a screenshot finding that contradicts metrics as a blocker.
- Route screenshots to a design reviewer *after* code reviewers — source reviewers own compile/API/
  scope; visible hierarchy, empty placeholders, overlay opacity, and underlying-HUD visibility
  belong to a design pass.
- Known Unity layout pitfalls: `ContentSizeFitter` can collapse a host when its child chain is
  stretch-anchored (`Panel -> Content -> VerticalLayoutGroup`) — a deterministic `LayoutElement` +
  `RectTransform.sizeDelta.y` on the host is safer for small dynamic panels;
  `VerticalLayoutGroup.childControlHeight = false` can make child `LayoutElement` heights get
  ignored, leaving default rect heights and overlap even when the host height is non-zero; give a
  rows container its own explicit `LayoutElement` preferred/min height (`rowHeight * rowCount`);
  account for row top/bottom padding in that height; visually verify hidden optional elements
  (count active labels in the screenshot, don't trust the code branch alone).
- Verification checklist before design handoff: `git diff --check`, `git status --short --branch`,
  Unity compile probe, console errors = 0 (warnings classified), runtime metrics for the target
  bounds, a real screenshot of the target state, screenshot inspection notes (clipping, overlap,
  blank placeholders, background bleed-through, readability), and reviewers re-run if source
  changed since their last verdict.

## Narrow-scope Unity rules-engine / content workflow discipline

For a Claude-led triad making a narrow rules-engine or content change where the user has corrected
sequencing (e.g. "answer rules questions one topic at a time before touching content"): treat that
correction as governing source material, write it into the checkpoint packet, and keep the first
slice narrow and reversible (one rules topic, one author packet, explicit non-goals, no content/
import/UI expansion until approved). Writer packets should include the exact user decisions
(quoted/transcribed faithfully), current repo status with known pre-existing dirty files, behavior
split into small testable outcomes, explicit non-goals, and an exact checkpoint/verification
schema. If a foreground writer run times out with useful partial tests/files, don't restart from
scratch — inspect status, preserve partials, and resume the same session with a continuation packet
describing what exists and what remains. New `.cs` files without `.meta` are a non-blocking review
note but a pre-commit requirement — let Unity generate them; don't hand-author GUIDs without a
deliberate asset-guid-recovery reason. Preserve the reviewer's `conversation_id` across rounds.
