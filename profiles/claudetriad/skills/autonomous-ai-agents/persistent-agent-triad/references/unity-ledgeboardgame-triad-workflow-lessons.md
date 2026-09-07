# Unity LedgeBoardGame / LedgeTCG Triad Workflow Lessons

Scope: Hermes/Claude-triad workflow lessons specific to the LedgeBoardGame and LedgeTCG Unity projects — verification vocabulary, the Unity rules-engine triad process, Unity MCP control-room routing, WIP-branch re-triage mechanics, commit/PR/merge closure discipline, and Windows/MSYS CLI quirks. Two generic (non-Unity) process rules that recur here — the reviewer-quota-gate/`error_max_turns` recovery pattern and the git-diff-polarity footgun — are only summarized below with a pointer to their canonical files; all Unity/LedgeBoardGame-project-specific detail and worked examples are preserved in full. (Sources: ledge-tcg-unity-rules-engine-triad-lessons, cp051, cp053-visitor-overlay-scope [process parts], cp055, cp056-boardviewhud-runtime-pr, cp058 [merge parts], cp059, unity-mcp-control-room, wip-branch-and-hud-overlap-lessons.)

## A. Verification vocabulary (from ledge-tcg-unity-rules-engine-triad-lessons; use precisely everywhere)
- **harness-green**: an out-of-repo or non-Unity harness passed its included tests.
- **Unity-native verified**: Unity EditMode/PlayMode Test Runner actually executed the relevant changed tests and produced a current result artifact.
- **static reviewer-cleared**: reviewers inspected a Unity-only test/code path and found no issue, but it has not executed.
- **meta pending**: new Unity source exists without a generated `.meta` — do not commit yet.

## B. Unity rules-engine triad process pattern
1. Capture user mechanics decisions as governing checkpoint packets *before* asking Claude to code (exact decisions, not paraphrase).
2. Scope one rules slice with explicit non-goals (no content import, no core-card selection, no scene/UI input wiring unless required by compile/tests, no wiki writes, no commit).
3. Demand TDD but treat a `error_max_turns` diff as inspectable partial state, not success/failure; run cheap verification, then ask the same session for a no-write checkpoint from verified evidence.
4. `git diff` omits new files — package **tracked diff + full text of untracked `.cs`/`.meta` files** for reviewers, plus `git status --short --untracked-files=all`, and call out pre-existing dirty files separately.
5. An out-of-repo .NET harness compiling real source by absolute path is useful evidence for Unity-free rules tests but is **not** Unity Test Runner evidence — label exactly which Unity-only EditMode/PlayMode files it excludes.
6. A `test-results.txt` with `Pass=N Fail=0 Skip=0` is evidence only for the run that produced it — don't reuse it if it predates the latest diff or has a lower count than the current suite.
7. **`.meta` files are a commit gate.** New `.cs` files need Unity-generated `.meta` companions; never hand-author GUIDs. After the user opens/imports the project, verify every new `.cs.meta` exists before packaging/commit.
8. Reviewer approve-with-notes on mechanics questions is often decision-bearing, not just nonblocking — relay notes to Claude for a Lake-facing resolution rather than letting Hermes decide (examples: mixed-stack friendly-fire vs whole-space rejection, ownership vs control, execution ordering, UI reachability).
9. Don't say a rules slice is "playable" just because the engine action exists — the scene/controller may still lack an input path.
10. Don't treat incidental `Packages/packages-lock.json` churn as slice-owned; preserve it separately unless asked to revert/inspect.
11. Don't let a `default:` branch in a phase enum silently swallow future phases — prefer explicit cases plus a throw for unknown values once the phase set starts expanding.
12. If a reviewer lane returns a complete `TRIAD_REVIEW` wrapped inside an `ERROR`, retry once in the same conversation with a no-command confirmation prompt; only count the review with a transport caveat if it repeats and is source-grounded.
13. If a Hermes consent gate says not to retry, stop — on a later explicit user restart, focus/reveal the terminal before retrying so the user can see the prompt.

## C. Unity MCP control-room routing pattern (general, not CP-specific)
1. **Probe the agent-owned MCP route before reinstalling tools.** If Claude Code already has a pinned Unity relay MCP server (e.g. `unity-<project>` via `relay_win.exe --mcp --project-path <Project>/Assets`), run a read-only Claude Code print-mode probe with a narrow allowed-tool list before touching Unity packages or restarting the editor:
   ```bash
   cat cp001-unity-mcp-probe.md | claude -p \
     --output-format json \
     --max-turns 6 \
     --allowedTools 'mcp__unity-ledgeboardgame__Unity_GetConsoleLogs' \
     > cp001-claude-result.json
   ```
2. **Treat Claude Code as the Unity MCP bridge** when Hermes-native tools for that server are not yet in the current tool catalog. Newly added native MCP servers on the Hermes side (`mcp_<server>_*`) usually need a new session or MCP reload to appear as first-class tools — route through the already-running Claude Code session until then.
3. Use a read-only `Unity_GetConsoleLogs` checkpoint as the first Unity health gate (errorCount/warning summary + exact errors), ending with a `TRIAD_CHECKPOINT`. This verifies MCP routing and compile state without any repo writes.
4. Don't over-generalize a failing MCP route: in one session a project-specific relay entry (`unity-ledgeboardgame`) was healthy while a generic `UnityMCP`/`mcp-for-unity` entry failed — use the working route and record the failing one as a local troubleshooting item only.
5. Persist control-room state (session handles, MCP route, console-log evidence, next questions) outside the repo, e.g. `~/AppData/Local/hermes/profiles/<profile>/triads/<workstream>/state.json`.
6. Minimal read-only probe packet template:
   ```text
   You are Claude Code, acting as the implementation agent for the <project> UI workstream. Hermes is the control-room relay. This is a READ-ONLY probe; do not edit repository files or Unity assets.

   Project: <absolute project path>
   Unity MCP server to use: `<unity-server-name>`

   Task:
   1. Use Unity MCP tool `Unity_GetConsoleLogs` from `<unity-server-name>`.
   2. Determine whether the Unity editor currently appears compile-clean. If logs include errors, list exact error lines.
   3. If the MCP call fails, report exact tool/error details and likely next troubleshooting step. Do not fix or reinstall anything in this probe.

   End with:
   TRIAD_CHECKPOINT
   status: ready_for_review | blocked
   task: Unity MCP console-log probe
   summary: ...
   compile_clean: yes | no | unknown
   mcp_server: <unity-server-name>
   errors:
     - ...
   next_intended_action: ...
   END_TRIAD_CHECKPOINT
   ```
7. Hermes native MCP add/test shape when Hermes itself needs to connect:
   ```bash
   printf 'Y\n' | hermes --profile <profile> mcp add <unity-server-name> \
     --command 'C:/Users/<user>/.unity/relay/relay_win.exe' \
     --args --mcp --project-path '<Project>/Assets'

   hermes --profile <profile> mcp test <unity-server-name>
   ```
   Then expect that a new Hermes session or MCP reload may be needed before the native tools appear in the tool catalog.

## D. WIP-branch re-triage technique (canonical — merges cp051 + cp055 + cp059 + wip-branch-and-hud-overlap)
Use whenever an old local WIP branch survives after several PRs have already landed from it, and the question is "what's left / is it safe to reuse or delete."

**Why a plain merge-base diff lies**: `git diff main...old-branch` (triple-dot, merge-base diff) still makes an old branch look large because the merge-base predates many already-merged PRs. Always ALSO run the **residual tree-to-tree diff** against current `main` (two-dot), which shows what the branch would *actually* change relative to today:
```bash
git diff --stat main...old-branch
git diff --name-status main...old-branch

# The more important residual comparison:
git diff --stat main old-branch
git diff --name-status main old-branch
git diff --summary main old-branch
```

**Git-diff-polarity footgun**: the generic version of this rule (`git diff main old-branch`, two-dot form: `-` lines are current `main`, `+` lines are the old WIP branch; never trust polarity without explicit `main:`/`WIP:` labeling) is canonically documented in `git-branch-worktree-and-fork-visibility-hygiene.md` — see that file for the full rule and general guidance. LedgeBoardGame-specific worked example (CP055): Claude initially misread a WIP removal of per-board hover-wheel zoom as "already rejected/removed on current main," when in fact `main` still had the code and the WIP branch was the one proposing to remove it (a legitimate unresolved UX/design candidate, not a stale regression). For any surprising polarity-dependent claim on this project, verify the live file directly on current `main` with `git grep`/`read_file`, not just the diff, and check whether `main` has touched the file since the WIP merge-base:
```bash
git log --oneline <merge-base>..main -- path/to/File.cs
```
Route the triage through a second reviewer (e.g. Codex) before presenting branch-archive/delete advice on this project — it's specifically good at catching polarity errors and stale-vs-residual misclassification.

**Fuller evidence bundle** (cp059) for a formal re-triage:
```bash
git status --short --branch
gh pr list --state open --limit 20 --json number,title,headRefName,baseRefName,url,isDraft,mergeStateStatus
git branch --list --verbose
git rev-parse main origin/main <wip-branch> <stale-branch>
git merge-base --is-ancestor <stale-branch> main && echo stale_is_ancestor=yes || echo stale_is_ancestor=no
git diff --name-status <stale-branch>..main
git merge-base main <wip-branch>
git log --oneline main..<wip-branch>
git log --oneline <wip-branch>..main | head -30
git diff --name-status main..<wip-branch> > cpNN-main-vs-wip-name-status.txt
git diff --stat main..<wip-branch> > cpNN-main-vs-wip-diffstat.txt
git diff --find-renames --find-copies main..<wip-branch> > cpNN-main-vs-wip-full-diff.patch
```
Do not let "diffstat unchanged since prior triage" stand as proof by itself — it can justify carrying forward a prior analysis only after checking intervening `main` history and spot-checking files touched since then.

**Classification discipline**: ask Claude/reviewers for a read-only checkpoint classifying every residual into explicit buckets, e.g.: `obsolete_or_landed`, `residual_candidates` (still potentially valuable and reachable), `stale_or_reject` (would regress current main or introduces unrelated drift), `recommended_next_slice` (one narrow next branch from current main); or (cp059's variant) `already landed/obsoleted`, `viable small next slice`, `needs design or playtest first`, `defer dead/unreachable`, `do not touch without explicit admin/dependency scope`, `needs more source discovery`.

**Wording precision for dead/unreachable UI**: if setup constructs an inactive host or calls an `Ensure*` method, don't say "zero references" — say **"constructed but functionally unreachable — no user-facing `Show*` call site exists."** This avoids overclaiming (the code technically compiles/is referenced) while preserving the real product conclusion (no player can reach it).

**Branch disposition**: a stale feature branch is safe to delete only after confirming it is an ancestor of `main` with no unique content — re-run the ancestor check immediately before deletion. For a preserved WIP branch whose only remaining value is future scaffold code, don't keep it indefinitely by default; present explicit options: (1) export a patch/durable tracking note with commit SHA + relevant paths, then delete the branch; (2) keep with an explicit sunset condition tied to a future milestone; (3) keep indefinitely with bit-rot/clutter risk disclosed. Branch deletion always requires explicit user authorization.

**Slicing compile-coupled features by hunk, not by file** (wip-branch-and-hud-overlap): when a large WIP batch adds several panels through one shared orchestrator (e.g. `GameController.cs`), map hard references from the orchestrator to each new class *before* proposing slices; slice by compile-coherent feature hunks (each slice includes only the orchestrator hunks referencing classes included in that same slice); run a compile check right after hunk staging, before visual QA; treat package/ProjectSettings drift as excluded by default unless source-grounded as required; require per-hunk attribution for files with mixed unattributed hunks.

**Main-is-authoritative re-derivation rule**: a WIP file can contain both useful new hunks and stale hunks that would regress an already-merged PR. Never restore a whole WIP file wholesale as "still needed" or exclude it wholesale as "already landed" — the rule is *main is authoritative for the already-merged fix; re-derive only the needed WIP hunks on top of main*. Concrete example: WIP `BoardViewHud.cs` had a useful `LayoutChanged` subscription/header/height hunk but also reverted an already-merged `HorizontalLayoutGroup.childControlWidth=true` fix back to `false` — correct handling was neither "exclude the file" nor "restore the file," but "preserve `childControlWidth=true` from main, and selectively re-derive only the new functional delta."

**Preserving dirty current state before continuing**: if the user wants the current working state kept, create a clearly-named local WIP branch from the current base and commit the *whole intended project subtree* there (e.g. `git add -- LedgeBoardGame/`, explicitly excluding root-level reference/import dirs like `kit-import/`). Label the commit WIP/not-PR-ready. Branch the next narrow fix from this WIP commit so screenshots reflect the real current editor state — but land the narrow fix by cherry-picking that one commit onto a fresh branch from `origin/main` for a clean one-file PR, keeping the WIP preservation branch separate. After the clean PR merges, treat the WIP branch as historical/provenance only unless the user explicitly wants to keep building on its runtime state.

## E. Reviewer-quota gate — concrete first example (cp051)
The generic reviewer-quota-gate / `error_max_turns` recovery pattern (treat a quota error or print-mode timeout as a reviewer-dispatch failure, not a review verdict; offer waive/wait/substitute/pause; record the failure explicitly in state) is canonically documented in `claude-print-mode-session-limits-and-recovery.md` — see that file for the full rule.

LedgeBoardGame-specific worked example (CP051): the agy/Gemini reviewer lane returned a bare quota error with an empty response:
```text
Individual quota reached ... resets in ~157h
```
On this project, a waived lane must still be recorded as its own explicit **lane status** (not folded silently into "approved"), and the remaining project gates — the writer checkpoint, the other reviewer's source closure, runtime verification, and the design-lane waiver-or-review requirement before commit for visible UI work — all still apply on top of the waiver. Example state wording used here:
```text
gemini: waived_by_lake_due_agy_quota
next_gate: Lake paste back Claude Design TRIAD_DESIGN_REVIEW or explicitly waive design lane before commit
```

## F. Commit / PR / merge closure discipline
- **Comparison-mode active-presenter-count trap** (cp056): don't use active `BoardPresenter` count alone to conclude a multi-seat state wasn't created — Comparison mode hides non-slot boards. Prove seat count with state-level evidence (`PlayerCount`, `Boards.Count`, or `FindObjectsByType<BoardPresenter>(FindObjectsInactive.Include)`), then separately report the active-in-hierarchy count.
- **TMP obsolete-API migration**: replace deprecated `enableWordWrapping = true` with `textWrappingMode = TextWrappingModes.Normal`; verify the console has no `enableWordWrapping`/`CS0618` warning after compile/runtime.
- **Tool-permission gotcha for PR body creation**: if a commit/PR packet only allows `Bash,Read` for Claude, don't ask Claude to author the PR body via its `Write` tool (it will be denied). Either allow `Write` for a temporary PR body file, or explicitly require a Bash-created temp file / stdin body (`printf`/here-doc inside `Bash`, or `gh pr create --body-file -`).
- Treat Claude `error_max_turns` after commit/push/PR as **partial state, not failure** — immediately read back `git status`, `git log -1`, upstream SHA, and `gh pr list/view` before retrying; the actual commit/push/PR frequently already succeeded even though the agent's own final result was an error.
- Full post-PR verification set: PR URL/number/state/draft/mergeable, commit SHA, branch-upstream equality, committed file list, `gh pr checks` (report honestly even when it says no checks configured), local status showing only known unrelated untracked dirs.
- **Squash-merge closure sequence** (cp058): after the user approves the feel/design gate, hand Claude a side-effecting packet that authorizes exactly: stage the allowed file(s), commit, push, open one PR — explicitly excluding persistent untracked import/work dirs. Independently verify: local HEAD equals remote branch and PR head; `gh pr diff --name-only` is exactly the allowed file(s); PR body records Unity/runtime/reviewer evidence; `gh pr checks` reported honestly. Merge only after a *separate* explicit merge instruction naming the PR number, expected head SHA, allowed file count/path, and current mergeable/checks state. After `gh pr merge --squash --delete-branch`, verify (don't assume) cleanup: PR state `MERGED`, merge commit SHA, `origin/main` and local `main` at the merge, merge-commit diff-tree is exactly the one allowed file, remote and local feature branches both absent, tracked tree clean except known untouched untracked dirs. Ask Claude for the final user-facing report built from Hermes-verified facts, not a self-report.
- Comment-only reviewer notes on a tiny slice: a no-tools Claude checkpoint plus a quick second-reviewer closure pass is enough — don't widen the source diff for it.
- Hard-excluded class/file names can accidentally appear in explanatory comments and trip a literal forbidden-symbol grep — reword comments to describe the *convention*, not name the excluded file/class.

## G. Windows/MSYS + `gh`/`git` CLI quirks (wip-branch-and-hud-overlap)
- `gh pr create` prints the PR URL but does not accept `--json` — create first, then run `gh pr view <number-or-branch> --json number,url,state,title,mergeStateStatus,headRefName,baseRefName` for structured state.
- On Windows/MSYS, avoid `/tmp/...` as a cross-tool handoff path between bash redirection and Windows Python `pathlib` — use repo-local/profile-local paths, or parse the `gh pr create` URL directly.
- Use `printf '%s\n' '--- section ---'` for shell section headers; a bare `printf '--- section ---\n'` can be parsed as an option in some environments.
- After merge, independently verify: `gh pr view <n> --json state,mergedAt,mergeCommit`, `git checkout main && git pull --ff-only origin main`, `git show --name-status --oneline HEAD` before starting the next slice.
- On Windows/Git Bash, Codex stdin redirection works with MSYS `/c/...` paths, but `codex exec -o /c/...` can fail because the Windows Codex binary treats the MSYS path literally (cp053-visitor-overlay-scope). Preserve the JSONL event log and, if `-o` fails, extract the final `agent_message` containing the review block from the JSONL and write it to the desired Windows path from Hermes/Python instead.
- **Claude Code session-resume is project-directory scoped.** For a Unity project nested under a repo root (e.g. `E:/GitHub/Magi-AGI/LedgeBoardGame/LedgeBoardGame`), a long-lived Claude session tied to the nested path won't resume from the parent repo root — `claude --resume <session-id>` can return `No conversation found with session ID` even though the JSONL genuinely exists (under `~/.claude/projects/E--GitHub-Magi-AGI-LedgeBoardGame-LedgeBoardGame/`). Resume from the same nested working directory used to create the session; `git` commands still work fine from that subdirectory. If a self-contained commit packet must run from the repo root instead, either intentionally start a fresh Claude session there, or keep the resume in the nested workdir and let it run `git` normally from there.
- If the persistent resume session is genuinely unavailable at the final commit step, don't block landing — send a self-contained commit packet to a fresh Claude Code invocation with exact stage paths, prohibited paths, commit message/body, and verification commands, and record the lost resume handle in closure notes. Hermes still never performs the tracked repo write itself.

## H. Runtime screenshot reliability for practice-mode UI (wip-branch-and-hud-overlap — dense pitfall list)
- Exit Play mode before changing seat count: `GameController.ConfigureNetwork(...)` must run before `Start`; calling it after `_gameState` exists correctly throws — don't fight this, sequence around it.
- In edit mode, disable the lobby-bootstrap component and its canvas if intentionally bypassing title/lobby for practice captures; after entering Play mode, explicitly re-enable the controller if the lobby bootstrap leaves it `enabled=false`, and wait a frame before probing.
- Before accepting a screenshot, probe visible gameplay state (controller enabled, layout in the expected view mode, expected strip/button count, at least one board/presenter/canvas object active) — if the screenshot is visually title/lobby, discard it even if metrics were logged as "runtime."
- Filter every component/color/state probe for `gameObject.activeInHierarchy` on both the target component *and* its parent — otherwise stale inactive duplicate UI objects from earlier Play attempts can mix old/new values and produce false regressions or false passes.
- Prefer the real lobby flow (click Practice → set seat slider → click Start → wait) over direct `ConfigureNetwork()` calls for practice-mode verification, reserving direct calls for narrow test-only bypass scenarios (and note that calling `ConfigureNetwork` after `Start` is expected to throw, not a bug to "fix" in a probe script).
- If Unity MCP screenshot routes fail after otherwise-valid runtime setup, don't silently reuse a stale/title-screen PNG — mark screenshots unavailable, preserve the exact capture failure in the checkpoint, and fall back to source diff + active runtime metrics for source-review approval on a tiny constants-only patch; let Design explicitly decide whether pixels are required before commit/merge.
- If a diagnostic probe script itself fails to compile from a namespace collision (e.g. `Image` resolving as a namespace instead of `UnityEngine.UI.Image`), fix the diagnostic script with fully-qualified types rather than treating it as a project compile failure.
- Avoid loose text searches like `StartsWith("Board ")` when unrelated labels can match (e.g. "Board skin") — this can produce false positives when checking that a specific label updated.
- For button-driven procedural chrome, verify the actual `Button.onClick` path in addition to calling the underlying layout API directly — a reviewer may correctly flag that a click can trigger a rebuild that destroys its own GameObject; exercise `button.onClick.Invoke()` (or a real click) and confirm target state changes, count stability, and a clean console.

## I. Design-lane closure discipline for commit gating (wip-branch-and-hud-overlap, reinforcing section J of the UI/visual-lessons file)
When Design returns `approve_with_notes` with a small `recommended_before_commit` item, don't treat "approve" as license to ignore it if it's cheap and in-scope — route the exact tiny follow-up back to the canonical repo-writer, constrained to the named file/element, keeping other carry-forward items explicitly out of scope. When Design says there are no blocking issues and recommends committing the scoped files as-is, don't expand the branch late for ordinary non-blocking notes — record them as carry-forward polish in the PR body/checkpoint and land the already-approved slice.

## J. User-facing decision UX note
Don't rely only on a UI "clarify" picker for landing/upload choices — if the user reports they can't see the options, restate the choices in normal chat text with a recommended default. For external writes (e.g. DesignSync uploads), require explicit approval after the plain-text options are visible, every time.
