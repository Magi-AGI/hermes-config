---
name: persistent-agent-triad
description: "Run a persistent Claude/Gemini/Codex triad where Claude orchestrates/writes and Gemini+Codex adversarially review across checkpoints."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Claude, Gemini, Codex, Multi-Agent, Review, Workflow, Session-Management]
    related_skills: [claude-code, codex, hermes-agent]
---

# Persistent Agent Triad Workflow

Use this when the user wants a long-running, adversarial multi-agent loop rather than disposable one-shot workers. The target pattern is a **persistent review council**:

```text
Claude Code   = primary orchestrator + only normal repo writer
Gemini via agy = persistent adversarial reviewer, read-only by default
Codex CLI     = persistent adversarial reviewer, read-only by default
Claude Design = fourth visual/product-design reviewer for UI, UX, deck, and visual artifact work
Hermes        = control room / relay / transcript / state manager
```

## Core principles

1. **Preserve large contexts.** Do not spin up fresh Claude/Gemini/Codex instances for every task if the user asked for persistent workers. Reuse the same Claude session ID and reviewer session/thread IDs across checkpoints so their context windows reinforce one another. Multiple packets, continuations, reviewer rounds, and context-compression recovery should all resume the established sessions unless the user explicitly requests a fresh worker.
2. **Re-anchor before crossing lanes.** Long triad sessions often move from planning cards to implementation checkpoints to PR/CI work. That can be legitimate, but background notices or preserved todos from another workstream are not active instructions. If a process notification, PR gate, Unity verifier, or compression artifact points away from the user's intended lane, pause and compare the current todo against the earliest user request and the latest explicit correction before acting. See `references/session-lane-drift-and-reanchoring.md` for the detailed pitfall and recovery procedure.
2. **Claude owns implementation.** Claude is the normal repo writer. Hermes should not directly edit repo files in triad mode unless the user explicitly asks. If the user says “continue” after establishing Claude-driven workflow, interpret that as “route the next packet to Claude / relay reviewer feedback,” not “Hermes should implement.”
3. **Reviewers are read-only.** Gemini and Codex may inspect and critique source/logic. Claude Design, when activated for UI, UX, deck, or visible artifact work, critiques screenshots/previews/artifacts for hierarchy, taste, density, consistency, accessibility, and design-system fit. Reviewers should request permission before writing temp files, modifying repos, or doing exhaustive artifact generation.
4. **Hermes automates relay, not reasoning control.** Hermes packages checkpoint packets, sends them to reviewers, collects verdicts, relays them to Claude, updates state files, and may run verification commands after Claude reports a checkpoint. Hermes should not decide to advance milestones when a reviewer returns `changes_required` or `blocked`; relay those findings back to Claude for `TRIAD_RESOLUTION`.
5. **Critical choices must be visible and explicit.** For deploy gates, CI-scope changes, merges, production actions, or other owner decisions, do not rely solely on an interactive `clarify` widget being visible to the user. If the user says they cannot see the options, immediately restate the options in plain text with the recommendation, then require an explicit choice/approval before proceeding.
6. **Claude authors user-facing substantive messages.** In this user's preferred triad mode, Claude Code is the author of record not only for repo/wiki writes but also for top-level UI prose. Hermes should hand the user's message to Claude and relay Claude's finished response verbatim. Hermes may emit only thin mechanical transport notices when required by the runtime (for example: "forwarding to Claude," "verification running," "tool failed," or "continuing same Claude session"). Keep those notices non-substantive: no interpretation, no card/content decisions, no summary, no editorial phrasing, and no final answer authored by Hermes. If a final/report message is needed, ask Claude to write it from verified facts.
7. **Full-fidelity relay beats token efficiency.** Relay packets should preserve the complete authoritative text, not just a handoff summary: Lake's latest instructions, Claude's full checkpoint/resolution, both reviewer reviews, Claude Design paste-backs, locked decision ledgers, exact diffs/artifact text, and any governing narration/transcript excerpts. Summaries are allowed only as non-authoritative indexes above or beside the complete source bundle. If the complete bundle is too large for a prompt or shell argument, write it to checkpoint files and ensure each child agent can actually read those files (`--add-dir`, copied workspace bundle, or full inline text). Never let a "suggested handoff" replace the full relay when a downstream agent will make decisions from it. See `references/full-fidelity-relay-and-compression-safety.md` for the failure pattern, packet shape, compression guard, and template hygiene checklist.
8. **No card/repo writes before consensus or explicit authorization.** For wiki/editorial work, run read-only discovery and drafts first; only write after explicit user approval and triad alignment. When the user explicitly authorizes Claude to publish wiki cards, Claude may perform the Decko runner/write operation while Hermes remains the relay/verifier.

## State directory pattern

Create one workstream state directory under the active Hermes profile:

```text
%LOCALAPPDATA%/hermes/profiles/<profile>/triads/<workstream-slug>/
  state.json
  README.md
  checkpoints/
  logs/
```

`state.json` should track:

- workstream name and repo path
- Claude session name/ID
- Gemini/agy worker command (`antigravity-agy-worker.sh`) and `conversation_id`
- Codex thread/session ID
- checkpoint counter
- paths to packets, reviewer packets, results, and resolution logs
- current status and safety notes

## Checkpoint loop

### Lead-presence recovery

If the user says Claude should already be in the mix, or otherwise questions whether the triad is actually Claude-led, pause the substantive task and verify the control-room state before continuing:

1. Inspect the workstream logs/state for Claude Code `session_id` values and recent `TRIAD_CHECKPOINT` / `TRIAD_RESOLUTION` outputs.
2. If no `state.json` exists, create or update one with the repo path, branch, Claude lead session ID, reviewer session/thread IDs, waiver status, current checkpoint, and safety notes.
3. Resume the same Claude Code session for the next decision/writer/final-report packet. Do not let Hermes author substantive decisions or final reports when the user's expected mode is Claude-led.
4. If Claude hits `error_max_turns`, inspect the JSON log and continue the same session with a narrow checkpoint-only or finish-current-decision packet rather than silently switching back to Hermes implementation.
5. Route any corrected Claude checkpoint back through the active reviewer lane(s) before committing/pushing.

1. **Create a checkpoint packet** with the task, live source context, constraints, requested output schema, and the complete authoritative relay bundle. Put any compact summary at the top only as a `NON-AUTHORITATIVE INDEX`; include or attach the full raw Lake/Claude/reviewer/design text that can affect the decision.
2. **Send to Claude** for a proposal/checkpoint. Claude output should end in `TRIAD_CHECKPOINT`.
3. **Create reviewer packets** containing Claude's proposal and specific adversarial review focus. For UI/UX/deck/visible artifact work, create an additional Claude Design packet with screenshots/previews, design-system/brand context, exact locked decisions, and visual-review criteria.
4. **Send to Gemini and Codex independently.** When the work has a visible/design surface, also send the design packet to the Claude Design lane. Require `TRIAD_REVIEW` blocks from Gemini/Codex and `TRIAD_DESIGN_REVIEW` from Claude Design.
5. **Relay reviewer feedback back to Claude.** Include both full reviews verbatim (not just the blocking bullets) and require `TRIAD_RESOLUTION` acknowledging each issue, including any design-lane blocking or nonblocking findings, and setting a revised plan.
6. **Update state.json** with verdicts, paths, session/thread IDs, and next steps.
7. Continue until Gemini and Codex return no blocking issues and Claude's plan is ready for user approval or implementation.

### Recovery when Hermes implemented out of band

If Hermes accidentally implemented or edited before Claude was driving, do not quietly continue. Treat the unreviewed diff as suspect and run an ownership checkpoint:

1. Snapshot `git status --short`, `git diff --stat`, and a complete diff/package for **both tracked and untracked** files. `git diff` alone omits new files; include full contents or equivalent patch text for untracked implementation/tests (for example `git diff --no-index -- /dev/null <untracked-file>`).
2. Send Claude a read-only `TRIAD_CHECKPOINT` packet asking whether to `accept_base`, `revise_first`, `rollback_partial`, `rollback_all`, or `pause_for_review`.
3. Route Claude's checkpoint plus the full artifact bundle to Codex and Gemini as read-only reviewers.
4. Relay both reviews back to Claude for `TRIAD_RESOLUTION` before any further repo writes.
5. Record the recovery verdict in `state.json` and keep Hermes in relay/control-room mode until Claude explicitly starts the next writer packet.
6. For each focused Claude writer pass, scope the packet to one revision ID, state non-goals, require a single `TRIAD_CHECKPOINT`, and have Hermes independently rerun the reported checks. If Claude exits with `error_max_turns`, send a continuation packet to the **same** Claude session with the unchanged scope and current acceptance criteria rather than letting Hermes finish the code. If repeated continuations still hit `error_max_turns` but the working tree appears changed, run control-room verification, then send a **no-tools checkpoint-only** prompt to the same Claude session. Require Claude to declare `complete` or `needs_review`; if `needs_review`, route a narrow finish/fix packet back to Claude instead of inferring completion yourself.
7. Treat a nonzero Claude print-mode exit as an inspectable partial state, not as proof of total failure. Read the JSON log/subtype first, then inspect targeted `git status`/diff and run cheap gates before deciding whether to continue, retry, or checkpoint-only.
8. Before risky continuations on dirty uncommitted work, save a full patch bundle that includes tracked and untracked files (`git diff --binary` plus `git diff --no-index /dev/null <untracked>`). If a timeout/partial run leaves the tree unexpectedly reset, first test recovery with `git apply --check`, then send Claude a recovery packet that forbids destructive git operations and applies the bundle; inspect stashes too before assuming work is lost.
9. Split broad cross-surface writer packets early. If a packet touches config + Electron main/preload + renderer hooks + tests, expect max-turn risk and prefer smaller sequential packets (plumbing, renderer behavior, tests/checkpoint) over one giant task.
9. In Claude packets, explicitly instruct: if turns are running out, stop making new implementation changes and write a minimal checkpoint listing completed files, remaining gaps, and tests not run. Hermes still verifies independently.

### Claude print-mode nonzero / partial-exit triage

Treat Claude Code print-mode exits as a state machine rather than a binary pass/fail:

1. **Exit 0 + checkpoint present** → inspect checkpoint, then run Hermes-side verification.
2. **Nonzero + `error_max_turns` or partial result + diff changed** → read the JSON log/subtype, inspect targeted `git status`/diff, run cheap gates if safe, then send a same-session continuation with unchanged scope and only the remaining gaps.
3. **Nonzero + no diff** → inspect log for auth, permission, tool, model-capacity, rate-limit/session-limit, or stale deferred-tool-marker issues; retry only after adjusting the failing condition. Claude Code can sometimes return JSON `subtype: success` while the `result` is only a quota/session-limit message (for example `You've hit your session limit · resets ...`); treat that as incomplete, record/queue the same narrow packet after the reset, and do not infer task success from the subtype alone.
4. **Implementation appears complete but no checkpoint file** → send a no-tools/checkpoint-only prompt to the same Claude session; do not infer acceptance from the diff alone.
5. **Repeated partial exits on a broad packet** → split the milestone into smaller packets (plumbing, renderer behavior, tests/checkpoint, docs) instead of asking Claude to redo the whole task.
6. **Permission-gated or interrupted writer pass** → do not assume the file tree is clean. Inspect whether Claude wrote any partial edits, write a continuation packet with explicit permissions/tool allowlist if appropriate, and preserve the same session ID.
7. **Reviews disagree** → do not average verdicts. A concrete `changes_required` with source citations is a blocker even if the other reviewer approves; route a narrow fix and request closure review.
8. **Lifecycle/recovery blockers imply bypass audits.** When a reviewer finds a process lifecycle bug (restart/stop/reset/repair/reconnect), do not patch only the named handler. Ask Claude to audit sibling paths that can bypass the same invariant: direct low-level reset calls, repeated retry sequences after the first failure, non-management repair/reset paths, cached-connection paths, and status reporting while blocked. Closure review should explicitly ask whether any non-obvious path still bypasses the new guard.

Hermes must independently verify all accepted work with real commands. Claude’s self-reported tests, especially after a partial/nonzero run, are useful context but not acceptance evidence. If Claude/Gemini/Codex report that a verification command is permission-gated or could not run, treat it as an unverified checkpoint, not a user decision by default: have Hermes try the same command from the control-room shell before asking the user to intervene. Record both the child-agent limitation and Hermes-side result in the next reviewer packet.

### CI auto-fix scope discipline

When a PR/CI loop reveals failures outside the current change slice, do not blindly keep patching to make checks green. First classify the failure:

1. **Current-slice regression** → route a narrow writer packet to Claude, verify locally, then review/push.
2. **Pre-existing or repo-wide CI debt** → capture run IDs/log excerpts, ask Claude for a source-grounded checkpoint, route Codex/Gemini review when available, then ask the user for a scope decision before disabling/removing jobs or experimenting further. Compare exact failing tests/assertions against the base branch run, compare branch diff scope against failing files, and report arithmetic honestly (for example: base `3 failed, 1200 passed`; PR `3 failed, 1345 passed`; unchanged failures plus +145 new passes means the PR added passing coverage without fixing trunk debt). Do **not** say CI passed; say the PR is mechanically red from inherited trunk debt and is not a current-slice regression.
3. **Unvalidated infrastructure/bootstrap sequence** → prefer `blocked` over guessed workflow edits. Do not use `continue-on-error`, `|| true`, or broad skips as fake-green substitutes for owner-approved CI scope changes.
4. **Approved descope** → route the workflow change through Claude and reviewers, preserve the real current-slice signal, add explicit TODO comments or a follow-up issue for skipped debt, rerun CI, and update the PR body/test-plan so it no longer claims disabled coverage.

For GitHub Actions polling, treat `IN_PROGRESS`/`QUEUED`/`PENDING` check runs as active even when `conclusion` is empty; only declare completion when every required check has a terminal status. See `references/ai-server-di-packaging-pr-ci-lessons.md` for the GAIA DI packaging/PR pattern, including exact staging exclusions, push/PR verification, and inherited-CI classification.

## Standard packet schemas

### Claude checkpoint

```text
TRIAD_CHECKPOINT
status: ready_for_review | needs_user | complete
task: ...
summary: ...
proposed_changes: ...
verification_needs:
  - ...
reviewer_focus:
  - ...
next_intended_action: ...
END_TRIAD_CHECKPOINT
```

### Reviewer response

```text
TRIAD_REVIEW
reviewer: Gemini | Codex
verdict: approve | approve_with_notes | changes_required | blocked
blocking_issues:
  - ...
non_blocking_issues:
  - ...
hallucination_or_drift_risks:
  - ...
privacy_or_publication_risks:
  - ...
recommended_verifications:
  - ...
questions_for_claude:
  - ...
END_TRIAD_REVIEW
```

### Claude Design review response

Use this additional lane for UI, UX, deck, screenshot, prototype, visual polish, or presentation work. Claude Design is not a compile/runtime authority; it reviews the visible artifact and design intent.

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

### Claude resolution

```text
TRIAD_RESOLUTION
status: revised_plan_ready | needs_user_decision | blocked
addressed:
  - issue: ...
    resolution: ...
disagreed:
  - issue: ...
    reason: ...
needs_user_decision:
  - ...
revised_blocking_verifications:
  - id: ...
    command_or_source: ...
    purpose: ...
public_draft_safety_rules:
  - ...
next_checkpoint_plan: ...
END_TRIAD_RESOLUTION
```

## Safety and publication hygiene

- Private repo names, credentials, internal branch names, local filesystem paths, and unpublished research plans should not appear in public drafts unless the user explicitly approves.
- Treat README prose as plausible context, not citable fact. For public wiki text, prefer source files, metadata, LICENSE files, manifests, commit SHAs, and live card text.
- If reviewers flag over-specific claims, downgrade them until verified.
- If a public card write is planned, verify external URLs immediately before the write.

## Windows/Git Bash notes

- Use POSIX paths in shell commands (`/c/...`, `/e/...`) when using the Hermes terminal's Git Bash shell. But if that shell launches native Windows Python/Node code, pass native or slash-normalized Windows paths (`C:/Users/...`, `E:/...`) inside the script; `pathlib.Path('/c/...')` becomes `\\c\\...` and fails because MSYS path conversion does not apply inside Python string literals.
- **Cloud-storage safety:** Do not recursively search `C:/Users/<user>` / `$HOME` to find repos or context files on Windows. OneDrive/Dropbox cloud placeholders can hydrate/download during `rg.exe`/`search_files` traversal and lock the user's system. Use explicit repo paths, Project paths, known triad state paths, or clone known GitHub repos into `C:/Users/Lake/repos/`. If a broad home scan is unavoidable, warn the user and get explicit approval first; load `windows-safe-file-search`.
- **Line-ending cleanup after external agents:** Claude/Gemini/Codex edits on Windows can reintroduce CRLF into TS/JS files and make `git diff --check` report every added line as trailing whitespace. If the only failure is CRLF/trailing-whitespace after otherwise green tests, do a mechanical byte-level LF normalization of the touched text files and rerun `git diff --check`; do not treat that as a semantic implementation change. Avoid Python f-strings containing backslashes inside expressions when writing the normalizer.
- Standalone Node CLI shims may appear as `.CMD` to Python `subprocess`; invoking them directly from Python on Windows may need `cmd.exe /c` or a shell command rather than a raw argv list.
- If the prompt is large, avoid command-line length limits by feeding packet files through stdin where supported.
- Unity AI relay MCP multi-editor pinning pitfall: `relay_win.exe --mcp --project-path` should use the Unity editor `Application.dataPath` exactly (forward slashes and `/Assets`), not the project root. When multiple editors are open, verify binding with `Unity_RunCommand` logging `Application.productName`, `Application.dataPath`, and active scene before trusting console/tool results. See `references/unity-mcp-game-tuning-lessons.md`.
- For Claude Code non-interactive resume, put flags/options before the prompt and keep the prompt last. If using `--allowedTools` / `--allowed-tools`, remember it is variadic: terminate options with `--` before the prompt or pipe the packet through stdin. Known-good forms:
  - `claude -p --resume <session-id> --add-dir <state-dir> --output-format json --allowedTools 'Read,Grep,Glob' -- "$(<packet.md)"`
  - `cat packet.md | claude -p --resume <session-id> --add-dir <state-dir> --output-format json --allowedTools 'Read,Grep,Glob'`
  If argument order is wrong, Claude may treat prompt text as tool rules or fail with stale deferred-tool marker errors.
- For Claude-led publication flows, prefer giving Claude a narrow packet with the exact authorized scope and letting Claude run the side-effecting commands. Hermes then independently verifies with read-only tools. If Claude hits `error_max_turns`, do not infer success; read back the target artifact or resume Claude with a narrow continuation packet. See `references/claude-led-wiki-publish-and-relay-mode.md` for the Magi Archive Decko runner pattern and relay-mode lessons.
- **The Gemini reviewer lane runs on Antigravity `agy`, not the `gemini` CLI** (as of 2026-07-12; the Gemini CLI path is dead for this profile). Prefer the agy worker `antigravity-agy-worker.sh` when present; if it is not on PATH, use direct `agy` with the same posture (`--conversation <id> --add-dir <checkpoint-dir> --mode plan --sandbox --output-format json --print-timeout ... -p "Read this packet file: <abs-path>"`). The lane is still conceptually "Gemini" — the model is Gemini — but every dispatch/resume command differs from Gemini CLI. Read-only reviewer posture is `--mode plan --sandbox`; do not add `--dangerously-skip-permissions` to reviewer defaults. Always unset `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` before invoking `agy` so the lane stays on subscription OAuth rather than metered API billing.
- **agy packet pitfall: pass a file path, never stdin.** Piping a packet into agy (`agy -p '...' < packet.md`) fails with `status: ERROR` / "timeout waiting for response". Name the absolute packet path inside the prompt instead: `agy -p "Read this review packet file and return exactly one TRIAD_REVIEW block: <abs-path>" --mode plan --sandbox --output-format json --print-timeout 120s`. `--output-format json` works even though `agy --help` does not list it; read `conversation_id` and the response out of that JSON.
- **agy reviewer workspace pitfall:** naming a path in the packet does not by itself grant read access to it. If the packet references triad checkpoint/log paths outside the workdir, expose them with `--add-dir <dir>` or embed the relevant excerpts directly in the packet. agy has **no MCP allowlist** (`--allowed-mcp-server-names` has no equivalent), so do not build the reviewer lane on MCP tools: keep packets self-contained with filesystem-readable source/diff bundles.
- **agy reviewer-session mechanism: resume with `--conversation <conversation_id>`**, using the ID captured from a previous run's JSON output. Treat this as the replacement for the old Gemini CLI reviewer-session mechanism. There is **no list-sessions equivalent** — nothing in `agy --help` recovers a lost ID. If the `conversation_id` is lost or rejected, this is a reviewer-dispatch recovery, not a review verdict: run a fresh agy review with a **fully self-embedded packet**, explicitly record the lost/failed ID and the loss of session continuity in the checkpoint note, and route the resulting review through the normal closure path. Do not silently start a new lane and report it as continuous reviewer context.
- **Mid-checkpoint Gemini-lane transport correction:** if a backend/user update says the reviewer lane moved to agy after a historical Gemini CLI review already ran, treat that old review as superseded. Rerun the current packet through agy by absolute packet path, save the agy JSON + extracted review, update state with the `conversation_id`, and if a Claude Design handoff was already uploaded, create a new non-overwriting prefix (for example `-agy/`) containing the corrected review bundle. See `references/cp050-agy-reviewer-reroute-and-designsync-handoff.md`.
- **agy status/error hygiene:** agy JSON can contain a complete `TRIAD_REVIEW` in `response` while the wrapper `status` is `ERROR` because a sandboxed command/tool step was canceled after or during review. Treat this as a transport anomaly that needs inspection, not an automatic approval or rejection. First extract and save the block, then reroute a compact no-command/self-embedded packet in the same `--conversation` with the explicit packet path. If the same complete block returns and the code review content is source-grounded, record the status/error in the checkpoint and let the reviewer verdict count with that caveat; if no complete block is present, or the block depends on a failed tool claim, treat it as a dispatch failure and do not advance without user waiver.
- Reviewer capacity/quota pitfall: a persistent Gemini/agy-lane review may hit subscription or model-capacity limits with no `TRIAD_REVIEW` (for example agy `Individual quota reached` or historical Gemini CLI `429 RESOURCE_EXHAUSTED / MODEL_CAPACITY_EXHAUSTED`). Treat this as a reviewer-dispatch failure, not approval or rejection. Save the raw JSON/error and `conversation_id`, record that the lane produced **no verdict**, then either retry after reset, route a fresh self-contained reviewer lane with continuity-loss noted, or get an explicit user waiver. Do not advance a milestone on Codex approval alone unless the user explicitly waives Gemini review. This differs from the `status: ERROR` transport-anomaly case above: empty response means no `TRIAD_REVIEW` block exists to count.
- *(Historical, Gemini CLI era — kept so older session lessons remain readable.)* The retired lane used `gemini --resume <session-id>` to reuse a session (passing an already-used ID with `--session-id` errored with "Session ID already exists"), `gemini --list-sessions` from both the repo workdir and the triad state directory to recover a stored `actual_session_id` that had become invalid, and `--skip-trust` / `GEMINI_CLI_TRUST_WORKSPACE=true` for untrusted workspaces. None of those flags exist in `agy`; do not carry them forward.
- For Codex reviewer resume with stdin packets, `exec`-level flags must come **before** the `resume` subcommand. Use `codex exec --sandbox read-only --json -o <result.md> resume <thread-id> - < packet.md` so the `-` prompt marker reads stdin and `-o` captures the final response. Do not put `--sandbox` after `resume <thread-id>`; Codex CLI rejects it as an unexpected argument. If Codex rejects the current state directory as not trusted/not a git repo, rerun from the actual repo workdir with absolute packet/output paths and add `--skip-git-repo-check` when appropriate; see `references/hyperon-wiki-mork-review-triad-dispatch.md`. On Windows/Git Bash, Codex may be a native Windows binary even though the shell path syntax is MSYS: stdin/stdout redirection often works with `/c/...`, while `-o/--output-last-message` may fail on `/c/...` and need `C:/...`. Always preserve `--json` events; if `-o` fails but the JSONL contains the final `agent_message`, extract the `TRIAD_REVIEW` block from the event log instead of rerunning blindly.

## References

- See `references/local-work-preservation-before-installer-update.md` for the urgent preservation pattern before a self-updater/installer/reclone may rewrite a dirty repo: inspect/fetch without merge, make a pre-preserve branch, secret-scan, create a broad WIP preservation commit, branch stashes without dropping them, push all local-only branches to a controlled fork, and report config files that live outside repo coverage.
- See `references/python-dependency-lockfile-review.md` for the dependency-pin/lockfile review gate learned from the Hermes STT durability patch: after `pyproject.toml`, lazy-deps, extras, or SDK pin changes, run `uv lock --check`, use a temporary `UV_CACHE_DIR` on Windows cache-permission failures, regenerate narrowly with `uv lock --upgrade-package <pkg>`, and require reviewers to check lockfile/direct-extra consistency.
- See `references/hermes-migration-worktree-and-review-lane-lessons.md` for the Hermes self-migration pattern: strict separation between a live runtime checkout and a dedicated migration worktree sharing the same `.git`, fresh keeper commits on latest upstream rather than cherry-picking divergent history, Claude `error_max_turns` partial-diff recovery, handling a required Gemini review lane that fails before review as a user-gated blocker rather than silent approval/substitution, final tracked+untracked commit gates, B/E/F keeper reconciliation, Windows cloud-root `find -prune` review pitfalls, and source-backed config-key honor notes.
- See `references/compaction-queue-spec-review-lessons.md` for the Hermes architecture-spec review pattern from the compaction queue workstream: spec-only untracked doc visibility via `git add -N`, route-vs-provider privacy guards, source anchoring on the actual runtime path, broad-exception/fallback audits for privacy abort sentinels, fail-open coordinator vs fail-closed provider semantics, and resolving `approve_with_notes` ambiguity before final reporting.
- See `references/ai-server-t0-safe-sync-and-review-lessons.md` for the safe-sync/bootstrap pattern from the GAIA DI ai-server T0 checkpoint: preserve local `.claude/settings.local.json`, handle verified-stale `.git/index.lock` without taking over implementation, avoid malformed reviewer-packet verification snippets, and use PTY/fallback recovery for historical Gemini CLI reviews; current claudetriad Gemini-lane reviews use agy by file path instead.
- See `references/ai-server-di-incremental-runtime-lessons.md` for GAIA DI ai-server T1–T4 runtime and packaging lessons: packaging untracked files for reviewers, Windows `env PYTHONPATH=...` pytest hygiene, protobuf-boundary guards, append-only RuntimeStateStore invariants, subjective context/cache invalidation semantics, string-key/objective-patch hardening, listener-exception characterization, and the packaging/commit gate that stages exactly reviewed scaffold paths while excluding `.claude/settings.local.json`.
- See `references/claude-led-wiki-publish-and-relay-mode.md` for the Claude-as-author/minimal-Hermes relay pattern and a concrete Magi Archive Decko runner publication workflow: narrow authorization packets, production env loading for SSH runner shells, max-turn continuation handling, and read-only Hermes verification after Claude-led writes.
- See `references/triad-control-room-recovery.md` for the recovery loop when Hermes accidentally implemented ahead of the Claude-led triad: package full tracked/untracked diffs, hand ownership back to Claude, route Codex/Gemini reviews, then require Claude resolution before more writes.
- See `references/triad-continuation-and-gate-recovery.md` for the continuous-session pattern, `error_max_turns` continuation/no-tools-checkpoint recovery, and milestone gate-opening workflow with acceptance criteria carried forward.
- See `references/ws8-hyperon-wiki-meta-plan.md` for a concrete session example of the Claude → Gemini/Codex → Claude resolution loop, including reviewer findings and source-verification rules.
- See `references/desktop-session-backend-isolation.md` for the Hermes Desktop same-profile session isolation planning pattern: profile-backend MCP broker for Magi tools, cap-10 concurrency, provider OAuth lock/re-read, and required pre-implementation tests.
- See `references/desktop-session-backend-isolation-review.md` for a concrete Hermes architecture-plan review using one-shot Claude/Gemini/Codex CLI sessions when `tmux` is unavailable, including how to record session/thread IDs, append a triad addendum, and handle a `blocked`/`changes_required` verdict before implementation.
- See `references/desktop-session-backend-isolation-v2-review.md` for the follow-up v2 review lessons: MCP registry fidelity, per-server MCP serialization, provider OAuth lock gaps for external token files, Windows reaper ownership markers, and CLI resume pitfalls.
- See `references/desktop-session-backend-isolation-gate0.md` for the Gate 0 evidence pattern before implementation: temp SQLite stress, static MCP registry-fidelity harnesses, OAuth refresh-race harnesses, live MCP smoke plus fake broker concurrency spikes, fake-process reaper safety, and guarded spawn-concurrency simulations.
- See `references/desktop-session-backend-isolation-implementation-recovery.md` for the concrete recovery/control-room pattern used after Hermes accidentally implemented ahead of Claude: package tracked + untracked diffs, route ownership/reviews, use focused Claude writer packets, handle Claude `error_max_turns` continuations, and work around Gemini workspace/model issues.
- See `references/desktop-session-backend-isolation-m4-task9a-lessons.md` for later implementation lessons from M4/Task 9a: session backend options must be threaded through every reconnect/recovery/keepalive surface, stored-route resume invariants, Codex/Gemini disagreement handling, full-shape TS test fixtures, and the backend-status-model slice pattern.
- See `references/desktop-session-backend-isolation-task10-lifecycle-lessons.md` for Task 10 process-lifecycle hardening lessons: fail-closed teardown, unconfirmed-primary latches, repeated retry safety, direct reset-helper audits, and closure-review prompts that look for sibling bypass paths beyond the named IPC handler.
- See `references/desktop-session-backend-isolation-task11-14-lessons.md` for late-phase isolation implementation lessons: OS-process `SessionDB` stress tests, Electron failure-isolation simulation, safe simulated manual stress scripts, config schema alias/null/default reconciliation, and approve-with-notes follow-up handling.
- See `references/unity-mcp-game-tuning-lessons.md` for Unity AI relay multi-editor pinning and live game-feel tuning checkpoint hygiene: use `Application.dataPath` + `/Assets`, verify Unity binding with `Unity_RunCommand`, keep reaction-matrix/non-goal diffs out of narrow tuning commits, and wait for user playtest before committing.
- See `references/unity-reaction-matrix-inspector-tuning.md` for Unity ScriptableObject reaction-matrix tuning lessons: when adding designer-facing serialized fields under a `[CustomEditor]`, update the inspector/drawer too; separate concentration conversion matrices from reaction-motion matrices; verify new fields with `SerializedObject.FindProperty`; and have reviewers check clamp/saturation when local coefficients and global strength both increase.
- See `references/unity-ink-simulation-tuning-debugging.md` for Unity ink/fluid simulation tuning diagnostics: separate authored values, scene overrides, runtime clamps, and render mapping; debug plant-white artifacts via raw plant channels/gradients before blaming dissipation; and treat direct reaction impulse as a crude stopgap before heat/buoyancy/curl/turbulence modeling.
- See `references/unity-plant-growth-rendering-lessons.md` for plant-specific Unity ink lessons: PlantSeeded vs PlantGrown rendering, dedicated grown-plant gradients, raw plant diagnostic modes, direct maturation vs neighbor spread semantics, water-gated growth thresholds, ScriptableObject default serialization, and honest verification when Test Runner execution is unavailable.
- See `references/unity-ink-affinity-conservation.md` for affinity-matrix runaway analysis: balanced product columns can still mint mass when neighborhood adjacency products drive rates but local per-channel clamps pay consumption; use event-level limiting, local-only conservative reactions, or explicit sink groups.
- See `references/inkling-heat-thermal-interactions-checkpoints.md` for the Inkling heat-layer checkpoint path and CP5 thermal-interactions lessons: heat as a separate scalar RT, obstacle-aware transport, Inkling-only local phase changes, snapshot-first condensation, per-threshold heat budgets, scene compute-reference assignment, and Unity relay GPU smoke pitfalls.
- See `references/inkling-cp8e-contact-quench-and-unity-relay-recovery.md` for the Inkling CP8e/CP8f/CP8g thermal tuning pattern: use a narrow contact `AffinityGroup` when Fire+Water must produce Steam across active-group slot boundaries, keep authored thermal arrays empty to preserve baked defaults, tune obstacle heat diffusion/plant ignition thresholds separately, add typed ink temperature defaults through the injection-temperature context hook, model Ice as one-shot cold on painting/freezing rather than a continuous thermal source, and recover Unity MCP verification by minimal probe → narrow source/runtime verifier → Test Runner filtered suite after editor reload or relay executor trouble.
- See `references/unity-ui-mcp-triad-lessons.md` for a concrete Unity UI triad pattern: project-specific Unity MCP relay routing, Play-mode screenshot capture with PlayerPrefs restore, uGUI `LayoutGroup`/`LayoutElement` collapse fixes, and reviewer packets for visual verification.
- See `references/unity-ui-mcp-visual-loop.md` for the Unity UI control-room loop: verify Unity MCP routing through Claude Code, capture Play-mode screenshots outside the repo, clean up Play mode after max-turn partials, and route narrow uGUI layout fixes through reviewer packets.
- See `references/unity-overlay-camera-capture-caveat.md` for the CP050 uGUI capture workaround when `Camera_Capture` omits `ScreenSpaceOverlay` UI and direct `ScreenCapture` is blocked: use a runtime-only `ScreenSpaceCamera` canvas switch, disclose the caveat, and carry forward a natural full-path capture if needed.
- See `references/unity-mcp-relay-pinning.md` for Unity triad sessions that need Claude Code MCP access to one of multiple open Unity editors: exact `Application.dataPath` `/Assets` project-path matching, bridge JSON discovery, real tool-list checks, identity `Unity_RunCommand` probes, and console-log verification before continuing work.
- See `references/ledgeboardgame-unity-mcp-control-room.md` for the Unity-project control-room pattern: probe a project-specific Claude Code Unity MCP relay first, use Claude Code as a bridge when Hermes native MCP tools are not yet in the current catalog, then add/test the relay server in Hermes and require a new session or MCP reload before expecting native `mcp_<server>_*` tools.
- See `references/ledgeboardgame-control-handoff-visual-tuning.md` for the Unity game-UI pattern used to tune hard-to-trigger visual states: capture baseline, inject through public runtime APIs when needed, verify screenshot + console + set/clear/move lifecycle, and route focused visual/code review to Gemini/Codex.
- See `references/ledgeboardgame-integrated-ui-walkthrough-lessons.md` for the post-fix Unity UI walkthrough pattern: capture title/setup/tutorial/gameplay/settings screenshots, rank cross-surface regressions, handle Claude `error_max_turns` partials with cleanup/status prompts, repair uGUI settings rows with deterministic anchored bands when nested layout groups overlap, and carry responsive/localization debt forward after reviewer acceptance.
- See `references/dirty-worktree-pr-triage.md` for the pre-push/PR control-room pattern when a branch is committed but the worktree remains dirty: prove `origin/main...HEAD` is self-contained, categorize unrelated dirt, detect committed references to untracked files, add missing Unity `.cs/.meta` dependencies in a narrow packaging commit, and only then push/open the PR.
- See `references/dirty-worktree-visual-polish-triage.md` for the post-merge Unity UI follow-up pattern when the original Unity/MCP worktree remains dirty: identify compile-coupled WIP batches, decide whether HUD/gameplay or clean visual-polish slices are safe, choose original-vs-stash-vs-sibling-worktree verification provenance, and path-scope commits without mutating user WIP.
- See `references/dirty-wip-branch-before-next-slice.md` for the follow-on pattern when the user wants to preserve current dirty Unity state before continuing: create a clearly-named WIP branch/commit, stage only the intended project subtree, exclude reference/import dirs, label the commit as not PR-ready, and branch the next fix from that WIP base.
- See `references/claude-design-fourth-lane-worktable.md` for the fourth-lane visual review loop: package runtime screenshots/previews for Claude Design, record pasted `TRIAD_DESIGN_REVIEW` verdicts, merge only after explicit user approval, and choose original-Unity-worktree vs clean-worktree based on MCP screenshot truth and dirty-file ownership.
- See `references/ledgeboardgame-cp029-portrait-setup-lessons.md` for a concrete Unity portrait follow-up using the fourth lane: dirty-file ownership split, in-place branch for MCP screenshot truth, uGUI row-to-stack responsive switching without competing layout groups, partial/max-turn capture recovery, and holding commit until Claude Design paste-back.
- See `references/unity-ui-fourth-lane-pr-followup-lessons.md` for the reusable class-level pattern from that follow-up: narrow dirty-worktree-safe Unity UI branches, Claude Design paste-back prompts, final responsive micro-verifications, and PR scope proof before push/open.
- See `references/ledgeboardgame-wip-branch-and-hud-overlap-lessons.md` for the follow-on pattern when a dirty Unity WIP batch should be preserved before the next slice, plus the cp036 uGUI `HorizontalLayoutGroup.childControlWidth` HUD-overflow fix, rect-metric verification, and the pitfall that DesignSync approval options must be restated in normal chat text if the picker may not be visible.
- See `references/magi-assistant-mobile-coordination.md` for the mobile/hardware RC control-room pattern: stale handoff re-grounding across sibling repos, hardware evidence gates, keeping debug logs through RC tests, build-vs-dev triage, Android SharedFlow/delta-resync caveats, and Gemini/Codex Windows path pitfalls.
- See `references/hyperon-wiki-atomspace-phase5-golive.md` for the production go-live control-room pattern for the Hyperon Wiki AtomSpace mirror: read-only inventory before activation, env-before-bootstrap write-capture hazard, read readiness gates, fail-closed PyListSpace rebuild semantics, provenance durability decisions, and socket/user topology checks.
- See `references/magi-archive-decko-publication-via-claude.md` for the Claude-led Magi Archive card publication pattern: Hermes stages/verifies, Claude owns authorized `ssh`/`scp`/`decko runner`, load `~/magi-archive/.env.production` for production DB env in bare SSH shells, and use stdin continuation if Claude resume hits the deferred-tool-marker pitfall.
- See `references/hyperon-wiki-mork-review-triad-dispatch.md` for the exact-edit wiki review loop from the MORK pass: recover/fallback Gemini sessions with explicit audit notes, run Codex from a trusted repo workdir with absolute state paths, parse Claude exact packets into machine-checkable JSON, preflight old-string uniqueness, and send reviewers the parsed packet plus scan evidence before live wiki writes.
- See `references/hyperon-wiki-exact-packet-review-addendum.md` for the follow-on MORK Packet B lessons: split broad exact-edit requests after timeout, parse only the `edits:` section to avoid `RQ-*` false positives, patch reviewer wording fixes into the parsed JSON, and treat Codex `changes_required` as a blocker even when Gemini approves.
- See `references/mcp-tool-bridge-weekly-summary.md` for the pattern where Hermes lacks a dedicated MCP tool but Claude/Gemini/Codex expose it: route a narrow local-MCP preview call through the agent, save complete raw JSON/Markdown outputs, and use those as the audit baseline before curating wiki weekly summaries.
- See `references/recovered-session-and-review-output-hygiene.md` for the recovery pattern when even checkpoint-specific recovered sessions become unavailable, Windows `/c/...` vs `C:/...` log parsing pitfalls, noisy reviewer preambles before `TRIAD_REVIEW`, and partial-closure reporting when only some reviewers have run.
- See `references/agy-gemini-reviewer-lane-corrections.md` for the current claudetriad Gemini-lane correction pattern: old standalone Gemini CLI reviews are historical only after an agy transport update, rerun through `antigravity-agy-worker.sh` with explicit absolute packet paths, persist `conversation_id`, and re-upload external handoffs under a new non-colliding prefix if they already contained the stale review.
- See `references/cp050-agy-reviewer-reroute-and-designsync-handoff.md` for a concrete LedgeBoardGame CP050 example of superseding a historical Gemini CLI review with an agy review, updating state, and re-uploading Claude Design handoff files under a non-overwriting `-agy/` prefix.
- See `references/ledgeboardgame-cp051-wip-retriage-and-quota-gate.md` for the CP051 post-merge WIP re-triage pattern: compare old branch trees directly to current `main`, classify already-landed vs residual vs stale hunks, defer unreachable takeback UI, and gate progress when the agy Gemini lane quota-blocks without a verdict.
- See `references/ledgeboardgame-cp052-compact-youpanel-lessons.md` for the CP052 compact You-panel pattern: waived reviewer lanes recorded as non-verdicts, Unity compact-mode caption/state-order verification, idempotent UI mode setters, layout-event subscription hardening, and the controlled DesignSync no-`planId` retry/bypass pattern for fixed empty-prefix handoffs.
- See `references/ledgeboardgame-cp053-visitor-overlay-scope.md` for the CP053 visitor-overlay triage pattern: distinguish present-but-dead rendering code from activation wiring, avoid claiming remote-network coverage when authoritative echoes lack from/to action data, add explicit clear points for undo/game-over/state replacement, and keep stale WIP skin-chip/strip hunks out of narrow activation slices.
- See `references/ledgeboardgame-cp053-designsync-and-unity-verification.md` for the CP053 Unity runtime/design handoff pattern: asynchronous Play Mode polling, menu/lobby-vs-gameplay screenshot traps, public `BoardPresenter.SetVisitor/ClearVisitor` injected visual evidence, and DesignSync permission-bypass retries that must resume the same approved session.
- See `references/ledgeboardgame-cp054-visitor-overlay-polish-lessons.md` for the CP054 follow-up polish lessons: screenshot evidence must be visually spot-checked because gameplay can render behind an active title/lobby canvas; quarantine invalid captures; disclose static-PNG limitations for pulsing UI; close design questions on concrete source thresholds when possible; distinguish board-space anchoring from screen-space HUD impressions; treat NoWrap/ContentSizeFitter long-name success as separate from arbitrary-name hardening; and present explicit user gates for DesignSync no-`planId` permission prompts plus agy/Gemini quota non-verdicts.
- See `references/ledgeboardgame-cp055-wip-retriage-polarity.md` for the CP055 old-WIP re-triage lesson: tree diffs like `git diff main wip` have `-` as current main and `+` as WIP, so label diff polarity explicitly, verify surprising classifications against live source, route Codex closure before archive/delete advice, and keep WIP branches alive while they are the only saved source for unresolved UX alternatives.
- See `references/ledgeboardgame-cp056-runtime-closure-lessons.md` for the CP056 Unity UI closure pattern: close source-review notes before runtime, recover Claude max-turn Unity MCP partials with cleanup/status packets, prove 6-seat Comparison via game-state/player count rather than active presenter count alone, cross-check layout metrics with actual PNG inspection, and record portrait/narrow as an explicit nonblocking risk when landscape evidence is clean. See also `references/ledgeboardgame-cp056-boardviewhud-runtime-pr.md` for the commit/PR finalization addendum: avoid Claude PR-body temp-file `Write` denials when only `Bash,Read` are allowed, and read back git/PR state before retrying after `error_max_turns`.
- See `references/ledgeboardgame-cp058-ux-feel-gates.md` for the CP058 Unity interaction-feel gate pattern: reviewer lanes can prove a tiny one-file gesture diff is source-safe, but subjective UX changes still need a Lake hands-on playtest; Gemini/agy quota blocks are `no_verdict`, so proceed only through an explicit waive/wait/substitute/local-experiment gate.
