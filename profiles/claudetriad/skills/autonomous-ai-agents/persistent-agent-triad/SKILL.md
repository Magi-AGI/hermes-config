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

1. **Default to autonomous execution.** The triad's job is to converge and act, not to produce approval checkpoints for Lake. Claude drafts, Codex/agy/Claude-Design review, Claude resolves — repeat until reviewers clear — with NO Lake-facing stop in that loop. Stop and ask Lake ONLY for: (a) irreversible or wide-blast-radius actions (force-push, merge/push to a shared branch, deploy, restart, delete, production writes), (b) an external write with real-world visibility (a public wiki/PR/social post, a paid API call), (c) a product/editorial choice that genuinely blocks progress with no defensible default, (d) information or credentials only Lake can supply, (e) marking an artifact `locked`/final (see principle 8), or (f) the same blocker recurring after a real fix attempt. Everything else — a reviewer clearing, a routine next step, "here's what I found, continuing" — proceeds without a stop. A recommendation Claude has already stated and reviewers have already cleared does not need Lake's rubber stamp on top.
2. **Preserve large contexts.** Do not spin up fresh Claude/Gemini/Codex instances for every task if the user asked for persistent workers. Reuse the same Claude session ID and reviewer session/thread IDs across checkpoints so their context windows reinforce one another. Multiple packets, continuations, reviewer rounds, and context-compression recovery should all resume the established sessions unless the user explicitly requests a fresh worker.
3. **Re-anchor before crossing lanes.** Long triad sessions often move from planning cards to implementation checkpoints to PR/CI work. That can be legitimate, but background notices or preserved todos from another workstream are not active instructions. If a process notification, PR gate, Unity verifier, or compression artifact points away from the user's intended lane, pause and compare the current todo against the earliest user request and the latest explicit correction before acting. If Lake explicitly says to ignore a notice from another lane, record that as a lane boundary and continue the active workstream; do not inspect or revive the unrelated process unless Lake reassigns focus to it. See `references/claude-print-mode-session-limits-and-recovery.md` (§8.3, long-session goal drift) for the detailed pitfall and recovery procedure.
4. **Claude owns implementation.** Claude is the normal repo writer. Hermes should not directly edit repo files in triad mode unless the user explicitly asks. If the user says "continue" after establishing Claude-driven workflow, interpret that as "route the next packet to Claude / relay reviewer feedback," not "Hermes should implement."
5. **Reviewers are read-only.** Gemini and Codex may inspect and critique source/logic. Claude Design, when activated for UI, UX, deck, or visible artifact work, critiques screenshots/previews/artifacts for hierarchy, taste, density, consistency, accessibility, and design-system fit. Reviewers should request permission before writing temp files, modifying repos, or doing exhaustive artifact generation.
6. **Hermes automates relay, not reasoning control.** Hermes packages checkpoint packets, sends them to reviewers, collects verdicts, relays them to Claude, updates state files, and may run verification commands after Claude reports a checkpoint. Hermes should not decide to advance milestones when a reviewer returns `changes_required` or `blocked`; relay those findings back to Claude for resolution — autonomously, without waiting on Lake unless the resolution itself lands in one of principle 1's stop categories.
7. **Hermes must not self-replace its own live install.** For Hermes Desktop/workshop updates, Hermes may prepare the verified merge/install packet and perform read-only post-install checks, but an outside Claude/process should perform the live-install replacement. Do not overwrite the active Hermes runtime checkout from the same Hermes process that is coordinating the work; treat live install as a separate post-merge handoff gate.
8. **Claude authors user-facing substantive messages.** In this user's preferred triad mode, Claude Code is the author of record not only for repo/wiki writes but also for top-level UI prose. Hermes should hand the user's message to Claude and relay Claude's finished response verbatim. Hermes may emit only thin mechanical transport or verification notices when required by the runtime (for example: "forwarding to Claude," "verification running," "tool failed," "continuing same Claude session," or "Claude's wording overstates what the verified source proves"). Keep those notices non-substantive: no independent card/content decisions, no editorial summary, and no final answer authored by Hermes. If Claude's Lake-facing text contains a known evidence overclaim, do not silently relay it as-is; append a narrow verifier caveat grounded in Hermes-side evidence, then ask Claude to author any substantive revision if needed.
9. **Full-fidelity relay means lossless source access, not automatic inline bloat.** Relay packets should preserve the complete authoritative text, not just a handoff summary: Lake's latest instructions, Claude's full checkpoint/resolution, both reviewer reviews, Claude Design paste-backs, decision ledgers, exact diffs/artifact text, and any governing narration/transcript excerpts. Prefer source-handle relay when every downstream lane can read the file: capture the complete response/artifact once, pass a stable path or selector, and make the reviewer smoke-test readability before review. This avoids Hermes reading/re-emitting the body and reduces Hermes-context compaction pressure; the receiving model still spends tokens on whatever it actually reads. Summaries are allowed only as non-authoritative indexes above or beside the complete source bundle. If a path may be outside the reviewer workspace, grant access (`--add-dir`, copied workspace bundle, or inline fallback) and verify it; an unreadable path is worse than a summary. Never let a "suggested handoff" replace the full relay when a downstream agent will make decisions from it. See `references/triad-gates-honesty-and-evidence-audits.md` (§6, full-fidelity relay) for the original failure pattern and `triad-review-workflows` reference `references/hermes-relay-pipe-handoff-and-compaction-coordinator-architecture.md` for the D1-pipe/D3/D4 refinement.
10. **Do not ratify source text or freeze artifacts from summaries.** For narration, deck copy, public prose, code behavior, or any voice/runtime-sensitive artifact, a positive checkpoint summary is not enough to mark text or behavior final. Agent recommendations are `proposed`; Lake's tacit agreement to a description is at most `acknowledged`; only Lake's explicit full-artifact manual review/test event makes it `locked` (for example: reviewed the whole deck, or executed the whole relevant program path). UI/structure work may proceed in a provisional lane, but clean narration/source exports and freeze claims wait for actual text/artifact review and open variants to close.
11. **No public/wiki/shared-branch writes before consensus or explicit authorization.** This is about externally visible writes specifically — a public wiki card, a push/merge to a shared branch — not ordinary local repo/code writes, which proceed under principle 1's autonomous default. For wiki/editorial work, run read-only discovery and drafts first; only write after explicit user approval and triad alignment. When the user explicitly authorizes Claude to publish wiki cards, Claude may perform the Decko runner/write operation while Hermes remains the relay/verifier.
12. **Critical choices still need a real, explicit stop.** For deploy gates, CI-scope changes, merges, production actions, or other principle-1-category decisions, do not rely solely on an interactive `clarify` widget being visible to the user. If the user says they cannot see the options, immediately restate the options in plain text with the recommendation, then require an explicit choice/approval before proceeding. This is the genuine-stop case principle 1 carves out — it is not a template for routine work.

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

### Handoff artifacts and decision state

Captured bodies and decision state live in the workspace, not in the packet:

```text
<workspace-root>/.triad/<workstream-slug>/     # git root else cwd; gitignored
  <label>.md                                   # `hermes handoff capture` output
  decisions.jsonl                              # proposed / acknowledged / locked
```

Workspace-adjacent is the default so reviewer lanes can open the path with no
working-dir grant — a path the lane cannot read fails *silently*, which is the exact
defect the pipe exists to remove. `triad.handoff_dir` in `config.yaml` or `--dir`
override it; both require a per-lane grant and a readability smoke test first.

Packets reference these by path. See `triad-review-workflows` →
"Operational relay procedure (`hermes handoff`)" for the required pre-dispatch order:
**capture → smoke-test readability from the receiving lane → render decision status →
finish all packet content → `hermes handoff lint --strict` LAST.** Strict lint only
proves something about the artifact actually dispatched; if anything changes after it,
rerun it. Never paste `hermes handoff show` stdout — that stdout is the protected body;
record `lane=… workdir=… show_rc=0` instead. For the profile/template operationalization
case study, see `triad-review-workflows` reference
`references/hermes-relay-pipe-handoff-and-compaction-coordinator-architecture.md`.

## Thin-relay lean checkpoint loop (the default for all triad work)

**Lean mode is the default for every triad workstream, resumed or new, whether or not Lake asks for it.** It is not a special low-overhead mode reserved for when Lake requests it — it is how this triad runs unless the escalation triggers below fire:

1. Keep persistent Claude/Codex/agy sessions; do not spawn fresh reviewers merely to create cleaner docs.
2. Hermes passes Lake's prompt/message to Claude as-is whenever possible. Add only mechanical transport metadata if needed: workstream slug, same Claude session ID, reviewer thread IDs, and requested response marker. Do not add a Hermes-authored source manifest, source handles, creative framing, or substantive plan unless Lake explicitly asks Hermes to do that work.
3. Claude owns source discovery, source-handle/source-bundle assembly, draft authorship, and reviewer-prep content. Hermes relays/captures Claude-produced paths/status and verifies artifacts mechanically.
4. If a transport packet is unavoidable, keep it ≤30 lines and mechanical. No duplicated packet history, no routine `.result.md` restatements, no large body + handle in the same packet.
5. Reviewers inspect the product artifact/diff and the specific unresolved blocker, preferably from Claude-produced handles/artifacts. Prior process docs are archive-only unless needed for a blocker.
6. Batch `approve_with_notes` into one closure pass; keep `changes_required` controlling; record missing agy/Codex/Design output as `no_verdict` unless Lake explicitly waives it.
7. After two `changes_required` rounds on the same artifact, stop and ask Lake/Claude whether this is a scope split instead of continuing a documentation-heavy loop.
8. Preserve D4: only Lake's explicit full-artifact manual review/test event can lock/freeze a decision.

Escalate back to the classic detailed packet loop for production/admin work, destructive operations, novel workflow/tooling changes, source-handle readability failures, repeated reviewer complaints about missing context, Lake explicitly asking Hermes to assemble/curate sources, or source-heavy creative/editorial drift where transcript decisions have not been collapsed into a lockable decision ledger.

### Resource guard for agy/Gemini lane

Do not treat agy as a routine always-on reviewer after a local resource runaway. If agy/Antigravity shows uncontrolled memory growth, quarantine the lane as `no_verdict/resource_guard_required` until a bounded wrapper is in place. Minimum re-enable conditions: preserve the conversation ID, use `--mode plan --sandbox --output-format json`, pass packet paths rather than stdin, grant only the needed checkpoint/source dirs, disable MCP/shell side work unless explicitly approved, set a wall-clock timeout, and run under a process-tree RSS watchdog that kills the lane above an agreed cap. A quarantined agy lane is not approval; proceed only through explicit Lake waiver or substitute-review decision.

Headless agy CLI pitfall observed on Windows in 2026-09 CP037B: `-p` consumes the next token as the prompt, so do not write `agy -p --add-dir ...`; attach the prompt as `-p="$PROMPT"` or use `--print="$PROMPT"` and place `--add-dir` elsewhere. In headless mode, file-path review packets can return `SUCCESS` with empty `response` if a file-read `command` permission is auto-denied; stderr says a `command(<target>)` allow-rule is needed. Do not count that as approval. Retry once with a smaller no-tool self-contained review bundle, or record `no_verdict`/waiver if agy still times out. Only use `--dangerously-skip-permissions` with an external sandbox/time cap and a prompt that forbids host/AWS/network/service/DB/secret actions.

### Modality-aware check-in overlay

Use different return cadence for programming vs creative/wiki work:

1. **Programming / testable-file work:** if the primary artifact is code or repo files with objective tests, Claude may stay checked out until there is a testable version, a failing/blocking verification, or a product/design decision. Hermes verifies reported tests before final status.
2. **Creative / wiki / editorial work:** if the primary artifact is wiki cards, GM/session plans, deck/narration, worldbuilding, or other creative/editorial output, Claude should check in at direction/outline/provisional-draft boundaries before doing a long finalization/review/publication pass.
3. **Prompt passthrough first:** for creative/wiki planning, Hermes should pass Lake's original prompt to Claude as-is and ask Claude to assemble source handles/sources. Hermes should not spend the first minutes doing its own source discovery unless Lake explicitly asks.
4. **Unity game MCP-first stepwise mode:** when Lake starts a Unity game implementation and asks for project-specific MCP tooling, begin with only the tooling/control-room layer: configure/verify the MCP route, prove the live Unity identity, then do bounded read-only design/code orientation. Do **not** front-load broad triad synthesis, gameplay implementation, content import, or deadline-driven scope proposals before Lake has chosen the next single rules/content question. Treat passed deadlines as historical unless Lake renews them. See `references/unity-mcp-and-ui-review-lanes.md` (MCP-first workflow cadence).
5. **Show Claude's first plan as soon as it exists.** As soon as the lead returns a provisional plan, relay the path or short excerpt to Lake as `provisional — review running`. Do not wait for Codex+agy+Claude-resolution before Lake can see and steer the direction.
6. **Live creative deadline override:** when Lake is about to use narration/dialogue at the table, prioritize a fast Claude-authored runnable artifact over a full review loop. Send a narrow read/write packet to the existing Claude lead session, ask for in-character/in-world read-aloud text, save it to a checkpoint file, and relay the text immediately. If Lake critiques tone, format, or AI-isms, include prior same-class artifacts in the packet and ask Claude to infer the in-world protocol before rewriting; for captain's logs, briefings, reports, and similar institutional prose, protocol fidelity comes before punchy recap phrasing. For room/encounter/scene beats, keep the packet narrow and table-runnable, include current map/wiki/canon handles, and explicitly distinguish objective vs subjective chronology when relevant. Run reviewers later only if the artifact will become a durable/wiki/public version. See `references/gm-tabletop-session-planning.md` (live narration/voice-pass and live scene-beat-drafting sections).
7. **Run reviewers after visibility.** Codex/agy review remains mandatory for final status unless Lake waives a lane, but it can run after the first draft is visible. `changes_required` still blocks finalization.
8. **Skip known-dead reviewer probes.** If agy/Gemini is already quota-blocked and Lake pre-waived it, record the no-verdict/waiver and proceed to Codex rather than spending a reviewer dispatch attempt. For the claudetriad profile, Lake has a standing waiver to skip/waive the Gemini/Antigravity lane when it is blocked specifically by quota or usage exhaustion; still save the raw error/conversation ID when available and label the lane `waived/no_verdict`, not `approved`.
9. **No routine duplicate finals.** If Codex returns only `approve_with_notes`, either batch notes into a concise closure addendum or ask Claude for a narrow patch/final only when the notes materially change the runnable artifact.
10. **State correctness.** When lean rollout is active, new workstream `state.json` must set `lean_triad_mode` truthy at creation; do not overwrite rollout markers with `false`.

## Checkpoint loop

### Lead-presence recovery

If the user says Claude should already be in the mix, or otherwise questions whether the triad is actually Claude-led, pause the substantive task and verify the control-room state before continuing:

1. Inspect the workstream logs/state for Claude Code `session_id` values and recent `TRIAD_CHECKPOINT` / `TRIAD_RESOLUTION` outputs.
2. If no `state.json` exists, create or update one with the repo path, branch, Claude lead session ID, reviewer session/thread IDs, waiver status, current checkpoint, and safety notes.
3. Resume the same Claude Code session for the next decision/writer/final-report packet. Do not let Hermes author substantive decisions or final reports when the user's expected mode is Claude-led.
4. If Claude hits `error_max_turns`, inspect the JSON log and continue the same session with a narrow checkpoint-only or finish-current-decision packet rather than silently switching back to Hermes implementation.
5. Route any corrected Claude checkpoint back through the active reviewer lane(s) before committing/pushing.

This loop runs **autonomously, start to finish, with no Lake-facing stop** unless the artifact/action itself lands in one of principle 1's stop categories. "Reviewers cleared" is the exit condition, not a cue to also ask Lake.

1. **Create a checkpoint packet** with the task, live source context, constraints, and the complete authoritative relay bundle (a stable path/handle when the receiving lane can read it — see principle 9 — not necessarily inline text).
2. **Send to Claude** for a proposal/checkpoint.
3. **Create reviewer packets** containing Claude's proposal and specific adversarial review focus. For UI/UX/deck/visible artifact work, create an additional Claude Design packet with screenshots/previews, design-system/brand context, exact locked decisions, and visual-review criteria.
4. **Send to Gemini and Codex independently.** When the work has a visible/design surface, also send the design packet to the Claude Design lane.
5. **Relay reviewer feedback back to Claude** by path/handle when the lane can already read it; full inline text only when it can't. Require Claude to address each issue and set a revised plan.
6. **Update state.json** with verdicts, paths, session/thread IDs, and next steps.
7. **Repeat 1-6 until Gemini and Codex return no blocking issues, then proceed directly to implementation.** Ask Lake first only if the plan itself is one of principle 1's stop categories (irreversible/wide-blast-radius, external write, blocking product/editorial choice, missing credentials/info, a `locked` claim, or a repeated unresolved blocker) — not as a default final step.

### Recovery when Hermes implemented out of band

If Hermes accidentally implemented or edited before Claude was driving, do not quietly continue. Treat the unreviewed diff as suspect and run an ownership checkpoint:

1. Snapshot `git status --short`, `git diff --stat`, and a complete diff/package for **both tracked and untracked** files. `git diff` alone omits new files; include full contents or equivalent patch text for untracked implementation/tests (for example `git diff --no-index -- /dev/null <untracked-file>`).
2. Send Claude a read-only `TRIAD_CHECKPOINT` packet asking whether to `accept_base`, `revise_first`, `rollback_partial`, `rollback_all`, or `pause_for_review`.
3. Route Claude's checkpoint plus the full artifact bundle to Codex and Gemini as read-only reviewers.
4. Relay both reviews back to Claude for `TRIAD_RESOLUTION` before any further repo writes.
5. Record the recovery verdict in `state.json` and keep Hermes in relay/control-room mode until Claude explicitly starts the next writer packet.
6. For each focused Claude writer pass, scope the packet to one revision ID, state non-goals, and have Hermes independently rerun the reported checks. A clean pass does not need its own checkpoint — checkpoint only on a blocker, a partial/nonzero result, a review handoff, or final verification. If Claude exits with `error_max_turns`, send a continuation packet to the **same** Claude session with the unchanged scope and current acceptance criteria rather than letting Hermes finish the code. If repeated continuations still hit `error_max_turns` but the working tree appears changed, run control-room verification, then send a **no-tools checkpoint-only** prompt to the same Claude session. Require Claude to declare `complete` or `needs_review`; if `needs_review`, route a narrow finish/fix packet back to Claude instead of inferring completion yourself.
7. Treat a nonzero Claude print-mode exit as an inspectable partial state, not as proof of total failure. Read the JSON log/subtype first, then inspect targeted `git status`/diff and run cheap gates before deciding whether to continue, retry, or checkpoint-only.
8. Before risky continuations on dirty uncommitted work, save a full patch bundle that includes tracked and untracked files (`git diff --binary` plus `git diff --no-index /dev/null <untracked>`). If a timeout/partial run leaves the tree unexpectedly reset, first test recovery with `git apply --check`, then send Claude a recovery packet that forbids destructive git operations and applies the bundle; inspect stashes too before assuming work is lost.
9. Split broad cross-surface writer packets early. If a packet touches config + Electron main/preload + renderer hooks + tests, expect max-turn risk and prefer smaller sequential packets (plumbing, renderer behavior, tests/checkpoint) over one giant task.
10. In Claude packets, explicitly instruct: if turns are running out, stop making new implementation changes and write a minimal checkpoint listing completed files, remaining gaps, and tests not run. Hermes still verifies independently.

### Claude print-mode nonzero / partial-exit triage

Treat Claude Code print-mode exits as a state machine rather than a binary pass/fail:

1. **Exit 0 + checkpoint present** → inspect checkpoint, then run Hermes-side verification.
2. **Nonzero + `error_max_turns` or partial result + diff changed** → read the JSON log/subtype, inspect targeted `git status`/diff, run cheap gates if safe, then send a same-session continuation with unchanged scope and only the remaining gaps. If the partial run may have created commits or other durable side effects, verify the actual branch/log/per-commit contents directly before retrying; a missing Claude self-report is not proof of failure or success. When the side effects are correct but the report is missing, ask Claude for a no-write final report from Hermes-verified evidence rather than rerunning the writer packet.
3. **Nonzero + no diff** → inspect log for auth, permission, tool, model-capacity, rate-limit/session-limit, or stale deferred-tool-marker issues; retry only after adjusting the failing condition. Claude Code can sometimes return JSON `subtype: success` while the `result` is only a quota/session-limit message (for example `You've hit your session limit · resets ...`); treat that as incomplete, record/queue the same narrow packet after the reset, and do not infer task success from the subtype alone.
4. **Implementation appears complete but no checkpoint file** → send a no-tools/checkpoint-only prompt to the same Claude session; do not infer acceptance from the diff alone.
5. **Repeated partial exits on a broad packet** → split the milestone into smaller packets (plumbing, renderer behavior, tests/checkpoint, docs) instead of asking Claude to redo the whole task.
6. **Permission-gated or interrupted writer pass** → do not assume the file tree is clean. Inspect whether Claude wrote any partial edits, write a continuation packet with explicit permissions/tool allowlist if appropriate, and preserve the same session ID. If the Hermes terminal itself returns a destructive-action/consent gate such as `BLOCKED: Command timed out without user response` and explicitly says not to retry or route around it, stop the workflow and report the exact gated action; a chat approval after the fact does not override the tool's no-retry instruction unless a later user message starts a fresh attempt and the desktop approval prompt is actually accepted. If a later fresh attempt leaves an empty/invalid Claude JSON log but the targeted diff landed, do not rerun blindly: inspect git state and process lineage, distinguish unrelated persistent Claude/MCP hosts from the print-mode writer, verify the diff independently, then ask the same Claude session for a no-tools checkpoint-only report from verified evidence. See `references/claude-print-mode-session-limits-and-recovery.md` (baseline inspection sequence and no-tools checkpoint recovery) and `references/git-branch-worktree-and-fork-visibility-hygiene.md` (Hermes Desktop consent-gate handling).
7. **Reviews disagree** → do not average verdicts. A concrete `changes_required` with source citations is a blocker even if the other reviewer approves; route a narrow fix and request closure review.
8. **Lifecycle/recovery blockers imply bypass audits.** When a reviewer finds a process lifecycle bug (restart/stop/reset/repair/reconnect), do not patch only the named handler. Ask Claude to audit sibling paths that can bypass the same invariant: direct low-level reset calls, repeated retry sequences after the first failure, non-management repair/reset paths, cached-connection paths, and status reporting while blocked. Closure review should explicitly ask whether any non-obvious path still bypasses the new guard.

Hermes must independently verify all accepted work with real commands. Claude’s self-reported tests, especially after a partial/nonzero run, are useful context but not acceptance evidence. If Claude/Gemini/Codex report that a verification command is permission-gated or could not run, treat it as an unverified checkpoint, not a user decision by default: have Hermes try the same command from the control-room shell before asking the user to intervene. Record both the child-agent limitation and Hermes-side result in the next reviewer packet.

For live/server gates with exact command packets, the packet’s static-audit section is itself an artifact that needs verification: run the exact grep/count/sentinel commands mechanically before reviewer dispatch and before user approval, split dangerous-action greps from expected literal/read-only counts, avoid self-referential comments that inflate counted literals, and pin install artifacts before copying. For env-grant/read-exposure gates, also verify shell-safe or correctly quoted env values before sourcing/writing them, prefer noninteractive service commands such as `sudo -n systemctl ...`, and label composition-only proofs separately from true end-to-end smokes. See `references/triad-gates-honesty-and-evidence-audits.md` (exact-packet audit discipline) and `references/misc-domain-specific-lessons.md` (env-file grant-exposure security gates).

For external compilers or embedded DSLs that Hermes cannot run directly, treat the user's compile/reload report as the authoritative red/green loop. Static XML/JSON/YAML checks prove only container well-formedness, not embedded script validity. When an error reports an embedded script line (for example Hero Lab `<eval><![CDATA[...]]></eval>`), re-number the embedded body from line 1, map the exact failing expression, and route a narrow Claude fix plus Codex closure review before asking for a retry. See `references/misc-domain-specific-lessons.md` for the Hero Lab nested `minimum(round(...))` parser failure and threshold-ladder fix pattern.

### CI auto-fix scope discipline

When a PR/CI loop reveals failures outside the current change slice, do not blindly keep patching to make checks green. First classify the failure:

1. **Current-slice regression** → route a narrow writer packet to Claude, verify locally, then review/push.
2. **Pre-existing or repo-wide CI debt** → capture run IDs/log excerpts, ask Claude for a source-grounded checkpoint, route Codex/Gemini review when available, then ask the user for a scope decision before disabling/removing jobs or experimenting further. Compare exact failing tests/assertions against the base branch run, compare branch diff scope against failing files, and report arithmetic honestly (for example: base `3 failed, 1200 passed`; PR `3 failed, 1345 passed`; unchanged failures plus +145 new passes means the PR added passing coverage without fixing trunk debt). Do **not** say CI passed; say the PR is mechanically red from inherited trunk debt and is not a current-slice regression.
3. **Unvalidated infrastructure/bootstrap sequence** → prefer `blocked` over guessed workflow edits. Do not use `continue-on-error`, `|| true`, or broad skips as fake-green substitutes for owner-approved CI scope changes.
4. **Approved descope** → route the workflow change through Claude and reviewers, preserve the real current-slice signal, add explicit TODO comments or a follow-up issue for skipped debt, rerun CI, and update the PR body/test-plan so it no longer claims disabled coverage.

For GitHub Actions polling, treat `IN_PROGRESS`/`QUEUED`/`PENDING` check runs as active even when `conclusion` is empty; only declare completion when every required check has a terminal status. See `references/ai-server-di-transport-and-workflow-lessons.md` for the GAIA DI packaging/PR pattern, including exact staging exclusions, push/PR verification, inherited-CI classification, PR merge-result schema-pin/base-drift repair gates, and post-merge workflow/deploy evidence readback.

## Packet format

**Default (routine work): three plain Markdown sections, no ASCII boundary tokens, no rigid schema.**

1. **Proposed changes / commits** — what's being done and why.
2. **Verification & test evidence** — what was actually run and what it showed.
3. **Blockers / open tradeoffs** — anything that isn't resolved yet.

That's the whole format. A reviewer replies with a verdict (approve, or specific blocking issues to fix) in plain prose. Do not require verbatim keyword compliance (`APPROVE`, `REAFFIRM`, `changes_required`, etc.) — a reviewer's own words stating their verdict are exactly as valid as matching a template.

### Classic/full-audit mode (opt-in — production, destructive ops, publication finality, or when Lake asks for the paper trail)

For the categories in principle 1 (irreversible actions, external writes, `locked` claims) or when Lake explicitly wants full audit formality, use the structured schemas below instead of the lightweight format.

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

Claude Design uses the same shape as `TRIAD_DESIGN_REVIEW` (reviewer: Claude Design; `visual_blocking_issues`, `visual_non_blocking_issues`, `hierarchy_density_accessibility_notes`, `design_system_or_brand_fit`, `recommended_visual_verifications`, `questions_for_claude`) for UI/UX/deck/screenshot/prototype/visual-polish work — it reviews the visible artifact and design intent, not compile/runtime correctness.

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
- **Nested Git Bash status false positives:** On this Windows/Git-Bash host, a native Python process that runs `bash -lc 'git status/diff ...'` from a repo can invoke a different line-ending path and falsely report clean repos as entirely modified (mass equal insertions/deletions). For checkpoint evidence, prefer direct native `git` subprocess calls from Python or top-level terminal `git` commands, and treat nested-shell all-files-modified output as suspect until cross-checked.
- Standalone Node CLI shims may appear as `.CMD` to Python `subprocess`; invoking them directly from Python on Windows may need `cmd.exe /c` or a shell command rather than a raw argv list.
- If the prompt is large, avoid command-line length limits by feeding packet files through stdin where supported.
- **Windows Claude Code orphan-writer hazard:** on Git Bash/Windows, killing a Hermes background wrapper may leave native `claude.exe` children alive. Before launching a recovery writer after a stalled/killed Claude run, inspect `ps -ef` for `claude.exe`, `.claude/shell-snapshots`, pytest, npm, and packet/workstream strings; kill stale child trees with `taskkill.exe /PID <pid> /T /F`; re-check no matching writer/test processes remain; then capture `git status`, conflict markers, and `git diff --check`. Do not accept tests from the concurrent/orphan period as final evidence; rerun after single-writer state is restored. See `references/windows-cli-and-dependency-pitfalls.md` (Windows process cleanup).
- Unity AI relay MCP multi-editor pinning pitfall: `relay_win.exe --mcp --project-path` should use the Unity editor `Application.dataPath` exactly (forward slashes and `/Assets`), not the project root. When multiple editors are open, verify binding with `Unity_RunCommand` logging `Application.productName`, `Application.dataPath`, and active scene before trusting console/tool results. If a `Unity_RunCommand` starts `TestRunnerApi.Execute` and returns `isCompilationSuccessful=true` / `isExecutionSuccessful=true` with a run id, that proves the command compiled and launched, **not** that tests passed. Require the callback/result file or a completed TestRunner artifact before reporting pass/fail; if the callback never writes, record it as a TestRunner callback stall, capture console errors/warnings and the raw run id, and either retry with a smaller focused slice or route the caveat to Claude/reviewers. See `references/unity-mcp-and-ui-review-lanes.md`.
- For Claude Code non-interactive resume, put flags/options before the prompt and keep the prompt last. If using `--allowedTools` / `--allowed-tools`, remember it is variadic: terminate options with `--` before the prompt or pipe the packet through stdin. When the packet asks Claude to read/write local triad artifacts outside the repo workdir, grant the exact artifact directory with `--add-dir` up front; if Claude returns a sandbox refusal and asks for `/add-dir`, rerun with `--add-dir` yourself rather than stopping for the user. Known-good forms:
  - `claude -p --resume <session-id> --add-dir <state-dir> --output-format json --allowedTools 'Read,Grep,Glob' -- "$(<packet.md)"`
  - `claude -p --add-dir <artifact-dir> --output-format json --allowedTools 'Read,Write,Grep,Glob' -- "$(<packet.md)"`
  - `cat packet.md | claude -p --resume <session-id> --add-dir <state-dir> --output-format json --allowedTools 'Read,Grep,Glob'`
  If argument order is wrong, Claude may treat prompt text as tool rules or fail with stale deferred-tool marker errors.
- **Claude read-only stream recovery for exact packets:** when persistent/no-tools Claude attempts stall or produce empty JSON but the triad still needs Claude-authored exact artifacts, rerun as a fresh read-only stream with `--tools 'Read,Grep,Glob'`, no Bash/Write, `--permission-mode bypassPermissions`, `--output-format stream-json --include-partial-messages --verbose`, and extract assistant `text_delta` blocks from the JSONL. `stream-json` requires `--verbose`; without it Claude exits with a flag error. Use this only for read-only source verification/authoring, then run static audits and Codex closure before any approval phrase. If Hermes raises a consent gate during local artifact extraction or staging and says not to retry, pause and ask for explicit local-staging approval; do not reroute the same extraction through another tool merely because it is local-only. See `references/claude-print-mode-session-limits-and-recovery.md` (§7.4, read-only stream-json recovery).
- For Claude-led publication flows, prefer giving Claude a narrow packet with the exact authorized scope and letting Claude run the side-effecting commands. Hermes then independently verifies with read-only tools. If Claude hits `error_max_turns`, do not infer success; read back the target artifact or resume Claude with a narrow continuation packet. See `references/wiki-editorial-and-publication.md` for the Magi Archive Decko runner pattern and relay-mode lessons.
- **The Gemini reviewer lane runs on Antigravity `agy`, not the `gemini` CLI** (as of 2026-07-12; the Gemini CLI path is dead for this profile). Prefer the agy worker `antigravity-agy-worker.sh` when present; if it is not on PATH, use direct `agy` with the same posture (`--conversation <id> --add-dir <checkpoint-dir> --mode plan --sandbox --output-format json --print-timeout ... -p "Read this packet file: <abs-path>"`). The lane is still conceptually "Gemini" — the model is Gemini — but every dispatch/resume command differs from Gemini CLI. Read-only reviewer posture is `--mode plan --sandbox`; do not add `--dangerously-skip-permissions` to reviewer defaults. Always unset `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` before invoking `agy` so the lane stays on subscription OAuth rather than metered API billing.
- **agy packet pitfall: pass a file path, never stdin.** Piping a packet into agy (`agy -p '...' < packet.md`) fails with `status: ERROR` / "timeout waiting for response". Name the absolute packet path inside the prompt instead: `agy -p "Read this review packet file and return exactly one TRIAD_REVIEW block: <abs-path>" --mode plan --sandbox --output-format json --print-timeout 120s`. `--output-format json` works even though `agy --help` does not list it; read `conversation_id` and the response out of that JSON.
- **agy reviewer workspace pitfall:** naming a path in the packet does not by itself grant read access to it. If the packet references triad checkpoint/log paths outside the workdir, expose them with `--add-dir <dir>` or embed the relevant excerpts directly in the packet. agy has **no MCP allowlist** (`--allowed-mcp-server-names` has no equivalent), so do not build the reviewer lane on MCP tools unless Lake explicitly wants that connector lane and can approve prompts interactively; keep normal reviewer packets self-contained with filesystem-readable source/diff bundles.
- **Visible MCP-permission prompt recovery:** headless Claude/agy runs can surface MCP authorization as invisible denials (`haven't granted it yet`, `headless mode cannot prompt`, or Hermes consent timeouts). When Lake asks to see/approve the prompt, stop headless retries, reveal/focus the terminal pane, and run the agent interactively from the narrow workstream directory, not `/` or `C:\`. First accept only that scoped workspace-trust prompt. Then approve read/search MCP tools one-time or "always allow in this conversation" if repeated; do not persist to `settings.json` unless Lake explicitly authorizes it. Deny shell/remote-bash/write tools in read-only source pulls and tell the agent to produce a partial/no-verdict block from already collected results. See `references/browser-control-mcp-routing-and-permissions.md` (generic MCP connector permission-prompt handling).
- **agy reviewer-session mechanism: resume with `--conversation <conversation_id>`**, using the ID captured from a previous run's JSON output. Treat this as the replacement for the old Gemini CLI reviewer-session mechanism. There is **no list-sessions equivalent** — nothing in `agy --help` recovers a lost ID. If the `conversation_id` is lost or rejected, this is a reviewer-dispatch recovery, not a review verdict: run a fresh agy review with a **fully self-embedded packet**, explicitly record the lost/failed ID and the loss of session continuity in the checkpoint note, and route the resulting review through the normal closure path. Do not silently start a new lane and report it as continuous reviewer context.
- **Mid-checkpoint Gemini-lane transport correction:** if a backend/user update says the reviewer lane moved to agy after a historical Gemini CLI review already ran, treat that old review as superseded. Rerun the current packet through agy by absolute packet path, save the agy JSON + extracted review, update state with the `conversation_id`, and if a Claude Design handoff was already uploaded, create a new non-overwriting prefix (for example `-agy/`) containing the corrected review bundle. See `references/reviewer-transport-agy-gemini-codex.md` (Gemini-to-agy migration worked example).
- **agy status/error hygiene:** agy JSON can contain a complete `TRIAD_REVIEW` in `response` while the wrapper `status` is `ERROR` because a sandboxed command/tool step was canceled after or during review. Treat this as a transport anomaly that needs inspection, not an automatic approval or rejection. First extract and save the block, then reroute a compact no-command/self-embedded packet in the same `--conversation` with the explicit packet path. If the same complete block returns and the code review content is source-grounded, record the status/error in the checkpoint and let the reviewer verdict count with that caveat; if no complete block is present, or the block depends on a failed tool claim, treat it as a dispatch failure and do not advance without user waiver.
- **agy wrong-shape / no-review recovery:** if the Gemini lane returns conversation metadata, a clarification prompt, empty output, or a permission-denied/no-output wrapper instead of a `TRIAD_REVIEW`, treat it as `no_verdict`, not approval. Preserve the established `--conversation` ID, save the raw output, and retry once with a self-embedded, no-tools prompt containing the review-relevant artifact excerpts plus the exact schema. Do not let an incidental smoke-test/new-conversation ID replace the persistent lane ID. Do not default to `--dangerously-skip-permissions` just so a read-only reviewer can open files; embedding the authoritative packet is safer. See `references/reviewer-transport-agy-gemini-codex.md` (self-embedded fallback pattern).
- Reviewer capacity/quota pitfall: a persistent Gemini/agy-lane review may hit subscription or model-capacity limits with no `TRIAD_REVIEW` (for example agy `Individual quota reached` or historical Gemini CLI `429 RESOURCE_EXHAUSTED / MODEL_CAPACITY_EXHAUSTED`). Treat this as a reviewer-dispatch failure, not approval or rejection. Save the raw JSON/error and `conversation_id`, record that the lane produced **no verdict**, then either retry after reset, route a fresh self-contained reviewer lane with continuity-loss noted, or get an explicit user waiver. Do not advance a milestone on Codex approval alone unless the user explicitly waives Gemini review. This differs from the `status: ERROR` transport-anomaly case above: empty response means no `TRIAD_REVIEW` block exists to count.
- *(Historical, Gemini CLI era — kept so older session lessons remain readable.)* The retired lane used `gemini --resume <session-id>` to reuse a session (passing an already-used ID with `--session-id` errored with "Session ID already exists"), `gemini --list-sessions` from both the repo workdir and the triad state directory to recover a stored `actual_session_id` that had become invalid, and `--skip-trust` / `GEMINI_CLI_TRUST_WORKSPACE=true` for untrusted workspaces. None of those flags exist in `agy`; do not carry them forward.
- For Codex reviewer resume with stdin packets, check the installed `codex exec resume --help` because flag placement has shifted across CLI versions. Known-good shapes:
  - Older/global-flag style: `codex exec --sandbox read-only --json -o <result.md> resume <thread-id> - < packet.md`.
  - Codex CLI 0.145 subcommand style: `cat <packet.md> | codex exec resume <thread-id> - --json -o <result.md> > <events.jsonl> 2> <stderr>`.
  The `-` prompt marker reads stdin and `-o` captures the final response; always preserve JSONL events because the final `agent_message` can be extracted from them if output-file handling changes. Be careful with `--sandbox`: if the installed `resume` subcommand rejects it after `<thread-id>`, move it before `resume` or omit only when the reviewer is otherwise constrained by prompt/workdir and is not asked to execute. If Codex rejects the current state directory as not trusted/not a git repo, rerun from the actual repo workdir with absolute packet/output paths and add `--skip-git-repo-check` when appropriate; see `references/wiki-editorial-and-publication.md` (exact-edit packet workflow). On Windows/Git Bash, Codex may be a native Windows binary even though the shell path syntax is MSYS: stdin/stdout redirection often works with `/c/...`, while `-o/--output-last-message` may fail on `/c/...` and need `C:/...`. If a Python wrapper launches Codex, do not reuse the MSYS shim path returned by `command -v codex` (for example `/c/Users/.../npm/codex`) as a raw `subprocess.run([...])` executable; native Windows Python may raise `FileNotFoundError`. Use `shutil.which('codex')` from the same Python process when available, explicitly call `C:/Users/<user>/AppData/Roaming/npm/codex.cmd`, or run through the shell.

## References

The reference library was consolidated on 2026-09-06 from 210 dated/per-incident files down to 20 topical files. Each bullet below covers what was previously many separate checkpoint-numbered write-ups on the same subject.

- See `references/reviewer-transport-agy-gemini-codex.md` for agy/Gemini/Codex reviewer-CLI transport mechanics: exact flag syntax and known-good invocation shapes, session/conversation-id recovery, OAuth-vs-stale-conversation diagnosis, resume/stdin patterns, reviewer freshness and branch-safety/contamination recovery, private-content sanitization for review packets, and the governing "quota/empty response = no verdict, never approval" rule.
- See `references/claude-print-mode-session-limits-and-recovery.md` for Claude Code print-mode recovery: the "wrapper status ≠ actual outcome" principle, session-limit/quota-hit vs `error_max_turns` handling, timeout-with-empty-JSON recovery, exit-status/wrapper hygiene (including a `pytest | tail` exit-code-swallowing bug), permission-gate/allowlist pitfalls, post-compaction/drift resume discipline, CLI resume recipes, reviewer-packet hygiene, and the read-only stream-json recovery pattern for stalled exact-artifact authoring.
- See `references/triad-gates-honesty-and-evidence-audits.md` for triad gate/lane sequencing discipline, evidence-audit mechanics (including bash-audit-script bug taxonomies), honesty-in-status-reporting rules, parallel-agent interference attribution, write-scope (draft-before-review) discipline, and communicating status during long or paused work.
- See `references/git-branch-worktree-and-fork-visibility-hygiene.md` for git/branch/worktree hygiene: dirty-worktree/WIP-branch triage, the WIP-branch residual-diff retriage technique and the `git diff main wip` polarity footgun, PR scope/ancestry cleanliness, branch retirement via tree-hash equality, commit-consent gates, and private/public fork/mirror visibility gating.
- See `references/windows-cli-and-dependency-pitfalls.md` for Windows-specific CLI pitfalls: orphaned native `claude.exe` surviving a Hermes-level kill, Python/`uv.lock` dependency and lazy-install-target pitfalls, local-work preservation before an installer/self-update, and Windows/MSYS `git`/`gh`/Codex path quirks.
- See `references/unity-inkling-simulation-tuning.md` for Inkling fluid/ink simulation tuning: the heat/thermal layer architecture (CP1-CP8 staged rollout), obstacle conduction-vs-advection, the ink-affinity neighborhood-product mass-minting bug and its event-level-limiter fix, electricity substrate spread and the metal-boundary question, `ifloat`/precision-alias GPU migration guardrails, plant growth/rendering diagnostics, and the "no XML/marker = no verdict" PlayMode evidence rule.
- See `references/unity-mcp-and-ui-review-lanes.md` for Unity MCP/relay and UI review-lane mechanics: relay project-path pinning, MCP-first workflow cadence, TestRunner-API harness-drift pitfalls, reaction-impulse authoring, the ScreenSpaceOverlay camera-capture caveat, uGUI layout pitfalls, PR follow-up hygiene, and Claude Design as the fourth review lane.
- See `references/unity-ledgetcg-rules-engine-architecture.md` for the LedgeTCG rules-engine architecture: board-order/DFS traversal design, stack/priority/APNAP expectations, the free-move-per-turn limiter lesson, and the recommended Board Order Specification planning artifact.
- See `references/unity-ledgeboardgame-ui-visual-lessons.md` for LedgeBoardGame UI/visual implementation lessons: the evidence-discipline vocabulary (rendering/local-trigger/network-trigger/pixel evidence), Unity MCP runtime-binding verification, screenshot/visual-evidence pitfalls, concrete uGUI bugs and fixes, injected-state harness recipes, feel-first UX discipline, the DesignSync handoff process, and the end-to-end UI-QA walkthrough loop.
- See `references/unity-ledgeboardgame-triad-workflow-lessons.md` for LedgeBoardGame-specific triad workflow lessons: verification vocabulary, the Unity rules-engine triad process pattern, Unity MCP control-room routing, the `.meta`-file commit gate, and project-specific worked examples of the WIP-retriage and reviewer-quota-gate rules (see the git-hygiene and print-mode files above for the general rules).
- See `references/ai-server-di-transport-and-workflow-lessons.md` for the ai-server dependency-injection project: transport-seam engineering patterns, two-layer gate agreements, the shadow-bridge first-live-turn pattern, concrete transport-closure checkpoints (oracle/websocket/command), packaging/PR/CI lifecycle classification, and rollback/salvage procedures.
- See `references/hermes-desktop-session-backend-isolation.md` for the Hermes Desktop session-backend-isolation feature: architecture, the Gate 0 evidence pattern, the triad review process for architecture plans, control-room implementation-recovery pattern, and phased implementation lessons (M4/Task9a through Task 11-14).
- See `references/hermes-fork-reconciliation-and-migration.md` for Hermes fork-to-upstream reconciliation: the overlay-branch method, the Bucket B+ verification gate, CI/E2E guard-contract lessons, Windows single-writer recovery and review-closure discipline, migration-worktree lessons, and compaction-queue spec/implementation review lessons.
- See `references/gaia-project-and-triad-workflow-patterns.md` for generic cross-project triad-process rules distilled from the GAIA/Differentiable-Intelligence project's checkpoints (caveated reviewer results, PR-packaging-vs-merge-gate distinction, review-bundle refresh discipline) plus GAIA/DI domain knowledge. Note: GAIA uses "HERMES" as the name of an internal DI sub-component unrelated to the Hermes agent runtime this skill documents — don't conflate the two.
- See `references/wiki-editorial-and-publication.md` for Hyperon Wiki/Magi Archive editorial and publication patterns: the Claude-led relay/publish workflow, Decko runner env pitfalls, exact-edit packet workflows, anonymous-route verification, Markdown/autolink bugs, redaction guardrails, Gate-0 cleanup methodology, the MCP tool bridge pattern for weekly summaries, and AtomSpace mirror go-live lessons.
- See `references/qcellect-rag-and-aws-archive-lessons.md` for the qcellect RAG/AWS-archive project: the M0/PHI gate, AWS risk classification and provenance-audit commands, the AWS/Decko cutover checklist, dependency-ordered commit packaging, the shared-state re-anchor pattern, and the Windows Ruby/Bundler workaround.
- See `references/gm-tabletop-session-planning.md` for GM/tabletop live-session planning: the creative-planning-followup pattern after detailed user steering, the live-narration voice-pass pattern, live scene-beat drafting, and the dual-purpose episode-opener pattern.
- See `references/browser-control-mcp-routing-and-permissions.md` for browser-control MCP routing and permissions: the Firefox-over-Chrome routing preference, when to use Playwright vs the browser-control MCP, the rule that MCP connection and Claude Code tool permission are separate gates, and generic MCP-connector permission-prompt handling in headless triad runs.
- See `references/magi-assistant-operations.md` for Magi Assistant ecosystem operations: MCP transport-drift auditing across Discord/Foundry/Wiki edges, mobile/hardware RC coordination, post-incident operational cleanup, the prod-restart/MCP-reconnect-hardening runbook, and the multi-repo/multi-layer state-audit methodology.
- See `references/misc-domain-specific-lessons.md` for three narrow-but-real standalone lessons: opaque embedded-DSL debugging (Hero Lab eval-script CDATA line numbering and the threshold-ladder-over-closed-form-formula pattern), the mission/wording finalist-review scorecard procedure, and env-file grant-exposure security gates (shell-injection-safe env writes, `/proc/<pid>/environ` post-restart verification).
