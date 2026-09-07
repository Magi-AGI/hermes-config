# Claude Print-Mode Session Limits and Recovery

Scope: Claude Code print-mode `error_max_turns`/session-limit/timeout/empty-JSON-result recovery patterns, the "wrapper status ≠ actual outcome" principle, exit-status/wrapper hygiene, quota-reset retry, post-compaction/drift resume discipline, permission-gate/allowlist pitfalls, reviewer-packet hygiene, and the exact `pytest` exit-code-swallowing bug.

## 1. Core principle: wrapper/exit-code status ≠ actual outcome, in either direction

This is the governing rule behind every pattern below:

- A **nonzero exit / quota error / `error_max_turns`** does NOT prove no work happened — Claude (or a reviewer CLI) can have already written part or all of an intended diff, or produced a complete review, before hitting the wall. Claude can spend its allotted turns reading/editing/running tools and exhaust `--max-turns` (or lose its final-report turn to a permission denial) before ever emitting the final report text.
- A **zero exit / `subtype=success`** does NOT prove real work happened — it can just mean the wrapper itself didn't crash while relaying a quota/session-limit message.
- The only reliable signal is inspecting actual disk state (git status/diff, target files) and re-running cheap verification — **never infer completion or failure from the wrapper's self-report alone**, and never say Claude "did nothing" unless both the raw JSON result AND git status/diff support that.

## 2. Baseline inspection sequence (run before any retry)

```bash
git status --short --branch
git diff --stat
git diff --name-only
```
then read the actual diffs of touched files.

If intended edits landed: continue verification from the actual diff rather than rerunning the same broad packet. If edits are partial: send a narrower continuation packet with the exact remaining task, explicit no-commit/no-push scope, and constrained files/tools. If off-scope/risky: stop and ask before resetting or replacing the worktree.

Worked examples:
- **CP072** (LedgeBoardGame visitor-rim floor fix): several Claude print-mode calls exhausted `--max-turns` and wrote an empty final `result`. Git inspection showed Claude had still added the regression test, changed `SpaceView.cs`, and later patched `SpaceView.prefab`. Correct recovery: inspect raw JSON + diff, run the focused Unity XML tests, and continue only with the precise missing step.
- **CP017**: print-mode writer left `claude_cp017_env_cleanup.json` at size 0 (empty), but the intended one-file diff had already landed and verified cleanly. Retrying the writer would have risked duplicate/conflicting edits.

## 3. Session-limit (quota) hits — distinct from max-turns

### 3.1 Trigger signature

A Claude Code print-mode JSON result can look superficially successful while being functionally empty:

```text
exit_code=1
terminal_reason=api_error
api_error_status=429
subtype=success
result=You've hit your session limit · resets <time>
session_id=<uuid>
```

`subtype=success` here is **not** acceptance evidence — if `result` is a quota/session-limit notice and no `TRIAD_CHECKPOINT`/`TRIAD_RESOLUTION` block exists, the lane produced no usable Claude verdict at all.

### 3.2 Required response when session-limit hits before any checkpoint exists

1. Preserve the `session_id`, raw JSON, stderr, exit code, and any final-extraction file — you'll need these to resume the same session later.
2. Do **not** send Gemini/agy or Codex a reviewer packet as if Claude had already checkpointed. Record those reviewer lanes as not-started / no-verdict.
3. Determine whether Claude made side effects before hitting the limit:
   - compare git status/diff before vs. after the dispatch window;
   - check dirty-file mtimes against the dispatch start time;
   - verify no matching orphan `claude.exe`/wrapper process is still running before launching any continuation (don't kill unrelated Claude processes from other workstreams just because they also contain `claude.exe` in the name).
4. If no new edits landed: record the workstream as `blocked_claude_session_limit` and wait for reset or an explicit user decision. Do not silently retry in a loop.
5. If edits *did* land but no checkpoint exists: treat the tree as an **unreviewed partial writer result**. Package the diff and, after the session resets, ask the *same* Claude session for a no-new-writes checkpoint before dispatching to reviewers (§4.1).
6. Resume the **same** Claude session after reset when possible — do not silently start a fresh lead session; if the stored session is rejected/lost and you must start fresh, explicitly record the continuity loss.

User-facing wording: state plainly that Claude hit the session limit and produced no checkpoint. Offer explicit next options rather than picking one silently — e.g.: wait for reset and resume the same local-only packet; run Codex/agy as interim read-only diagnostics (explicitly not a substitute for Claude's lead approval); or pause entirely.

Consent-gate interaction: if the original dispatch was blocked by a Hermes approval timeout that said not to retry, stop — do not auto-resume. A later explicit user reply can authorize a fresh attempt; when it does, use a longer approval window and keep the exact same scoped packet/safety boundaries as the original attempt.

### 3.3 Full recovery procedure when the writer diff had already landed before the quota hit

Applies once you've confirmed edits are actually on disk (§3.2 step 5), and you want to close out that slice without a Claude self-report.

1. Classify the run as **incomplete**, not success, regardless of confusing JSON subtype/wrapper wording; do not infer acceptance from Claude's missing self-report; do not blindly rerun the writer over dirty work — inspect the tree first.
2. Verify no live/orphan writer or test process is still active before touching the tree.
3. Capture the **complete** dirty scope across all affected repos: tracked diffs via `git diff --binary`, `git diff --name-status`, the untracked file list, and full contents (or patch-equivalents) for untracked implementation/test files.
4. Run cheap static checks (`git diff --check`, focused source greps) to confirm the landed diff matches the intended slice and did not leak into non-goal files.
5. If a RED test existed before the writer ran, **re-prove RED→GREEN** against the landed diff with a focused test run before proceeding to broad gates — don't just trust that the diff "looks right."
6. Package the **actual diff and test artifacts** for reviewers with an explicit caveat: "Claude hit quota before checkpoint; review the source/test bundle, not Claude's self-report."
7. Run the required reviewer lane(s). A reviewer `approve_with_notes` with no blockers can support closure, but any lane that never ran stays `no_verdict` unless the user explicitly waives it.
8. Run full verification appropriate to the slice (e.g., for Unity work: XML-grounded focused + full PlayMode, plus full EditMode).
9. Make **one** narrow checkpoint-only / no-new-writes attempt back to the same Claude session if it's cheap to do so (see §4.1). If still quota-blocked, record that caveat explicitly in the finalization gate rather than treating the slice as fully closed.
10. Only after explicit user approval, commit the exact reviewed paths. **For cross-repo dependency slices, commit dependency/package repos first, then the consuming repo** — never push without explicit approval.

Reporting language — the exact caveat framing matters:

> Good: "Claude hit a session-limit before checkpoint text. Hermes verified the actual diff, Codex reviewed that diff with no blockers, focused RED→GREEN and full XML gates passed, and Lake approved local-only commits. Closure carries the missing-Claude-checkpoint caveat."
>
> Bad: "Claude completed successfully." — this hides the missing lead checkpoint and overstates what the failed writer process actually proved.

### 3.4 Retry after a Claude usage/quota reset (mid-slice recovery)

1. Inspect the failed Claude JSON/log **before** retrying — a nonzero exit with minimal stdout can just be a quota/session-limit response, not a meaningful implementation attempt.
2. Re-check the working tree and process list before launching a new writer: verify whether any partial diff landed, identify active processes by workstream/packet-name strings, and do not kill unrelated Claude processes from other workstreams just because they also contain `claude.exe`.
3. If no useful diff landed and usage has reset, retry the same narrow packet in the **same persistent Claude session**, using fresh checkpoint/log filenames (don't reuse the old ones and risk conflating logs).
4. If partial diffs did land, preserve a full tracked+untracked patch bundle and ask Claude for either a continuation or a no-tools checkpoint (§4.1) — do not simply rerun the writer blindly over the dirty tree.

### 3.5 Quota hit before the formal approval checkpoint (distinct sub-case)

Distinct from `error_max_turns`: this is Claude hitting an actual **account session/quota limit** (`subtype: error_max_turns` OR `subtype: success` whose `result` is only a quota message like "You've hit your session limit · resets ...") before it can produce the formal checkpoint needed for a triad approval gate — even though the artifact it was building is already on disk and otherwise verifiable.

Rules:
- Do not infer a lead/writer checkpoint from artifact existence or from peer-reviewer approval alone — the lead lane's own formal checkpoint is still missing.
- Record the Claude lane as `no_verdict_until_reset` when the formal checkpoint is blocked by quota/session-limit.
- If the next step is side-effecting or approval-bound, ask the user whether to wait for the Claude checkpoint or to explicitly waive that lane for this gate.
- If the user chooses to wait, schedule/queue a narrow post-reset job that reruns only the lead checkpoint — do not present the approval phrase early.
- If scheduling from a local/desktop session reports `deliver=local`, tell the user the job id and that output may be saved rather than pushed into the chat.
- The post-reset packet should be self-contained: current script hash, mechanical gate outputs, peer reviews, exact non-goals, and a strict no-write/no-apply instruction.
- If the user explicitly waives the lead checkpoint, label that as a waiver/no-verdict — never as Claude approval.

Worked example: CP071-C r8 — Claude authored a script, then a no-tool checkpoint attempt returned only `You've hit your session limit · resets ...`. Hermes could mechanically verify syntax/static-audit/dry-run and peer reviewers could approve, but the lead lane still had no formal checkpoint.

## 4. `error_max_turns` / empty-result recovery

### 4.1 No-tools resume for a self-report checkpoint

If Claude edited the tree but lost its final-report turn, resume the **same session** with tools disabled and exactly one turn to get a self-report checkpoint (then independently verify the claims — don't trust the self-report alone):
```bash
claude -p "No tools. Give the checkpoint for your just-completed/incomplete pass: TRIAD_RESOLUTION, files changed, commands/results, what remains red/unverified, and boundary confirmation." \
  --resume <session_id> \
  --tools '' \
  --output-format json \
  --max-turns 1
```
Parse and save the `session_id` from the original JSON result specifically so this resume is possible. Redact `session_id` from user-facing summaries even though it's preserved internally for continuation.

If the original JSON is itself empty/unparseable but the diff is present and independently verified, the same no-tools/`--tools ''` checkpoint-only resume can be used to recover a checkpoint statement — the checkpoint text should explicitly disclose the recovery caveat: implementation landed, the original JSON/log was empty or interrupted, and Hermes verified the evidence independently (not Claude's self-report).

### 4.2 Avoiding permission-denial retry loops

If Claude reports repeated permission denials, do not keep launching near-identical writer prompts or alternate shell spellings hoping one works. Pick one of:
- narrow the next packet to edit-only work that needs no denied command;
- have Hermes/the relay run the denied verification step directly after Claude edits; or
- ask the user through the approval gate for one explicit, temporary, narrowly-scoped permission envelope.

When requesting a widened envelope, state both the allowed purpose and the hard disallows explicitly in the approval text. Example exclusion list used for a local backup/test-triage envelope: explicitly exclude production/public endpoints, SSH/curl/wget to public hosts, Docker lifecycle actions, DB restore/volume deletion, browser/Chrome, and git staging/commit/push.

Do not convert a permission-denied or max-turns pass into a successful triad checkpoint. Mark it `blocked` or `needs_review`, preserve the artifact, and continue only after either a no-tools checkpoint or fresh user approval has clarified the next safe action.

### 4.3 Allowlist / `--allowedTools` pitfall (a common root cause of empty results)

A common concrete cause of an empty final result: the final status/report command gets **denied** because `--allowedTools` patterns were too narrow, which consumes the last available turn and leaves the `result` field empty even though the actual work (code/tests) is scoped and complete on disk. The fix is to inspect the worktree, not to assume the run failed.

For writer/checkpoint packets generally, avoid shell-command allowlists so narrow that ordinary test/syntax commands get denied. If Claude exits nonzero or stops at `tool_use` after partial work:
1. Read the JSON result fields: `permission_denials`, `stop_reason`, `subtype`, `is_error`, `terminal_reason`.
2. Inspect targeted `git status`, the tracked diff, and untracked files.
3. Run cheap Hermes-side verification when it's safe to do so.
4. Resume the *same* Claude session with the same scope, using either a corrected (broader but still scoped) allowlist, or `Bash` generally plus explicit denies for destructive operations.
5. Never infer success or failure from the exit code alone.

### 4.4 Verifying a claimed git commit actually landed

When Claude was asked to create a local commit and the wrapper exits nonzero (especially `error_max_turns`): a nonzero result is not proof no commit happened. Claude can stage and commit correctly, then hit `max_turns` trying to produce the requested final report.

1. Read the Claude JSON log first — note `terminal_reason`, `subtype`, permission denials, and whether the failure is reporting/turn-limit rather than an actual command failure.
2. Before retrying any writer/commit packet, inspect actual git state:
```bash
git status --short --branch
git log -1 --oneline --decorate
git log -1 --stat --name-status --oneline
git diff --cached --name-status
git diff --name-status
git ls-files --others --exclude-standard
```
3. If the intended commit exists and the worktree/index are clean, do **not** rerun the commit packet — verify the existing commit instead.
4. Verify committed scope mechanically:
```bash
git rev-parse HEAD
git log -1 --format=%B
git show --name-only --format=fuller --no-renames HEAD -- <exact reviewed paths>
git diff HEAD^ HEAD --check
```
5. Rerun cheap local tests after the commit where possible. Record any unrun integration/runtime gates honestly as future promotion/deploy gates — do not treat them as local-commit blockers unless the user made them blockers.
6. Update state/todos as `committed` only after git evidence, not from Claude's self-report alone.

Safety notes: do not recover via broad `git add .` or by repeating a commit command against unknown state. Do not push/deploy/restart just because a local commit succeeded. If a desktop consent gate says not to retry, stop and ask the user — this pattern applies only after a command actually ran and produced inspectable git state.

### 4.5 Distinguishing a stale writer process from an unrelated Claude host

Before killing or relaunching anything because a Claude output file looks empty/stalled: a remaining `claude.exe`-type process may be an **older interactive/MCP host**, not the stalled print-mode writer. Inspect process command line, parent process, creation time, and children before acting. If it owns MCP servers or unrelated relay processes, leave it alone — do not launch a duplicate writer just because the JSON output file is empty.

## 5. Timeout with an empty JSON response, but files were actually written

Distinct from the quota-limit case (§3): a Claude Code print-mode run can time out **at the Hermes terminal/wrapper level** and leave an empty or invalid JSON response file, while the requested target files/directories were nonetheless written successfully to disk. Treat the timeout as an incomplete *transport/report*, not as proof that no work happened.

Pattern:
1. Do **not** immediately rerun a timed-out writer — first inspect the target path, expected files, and any response/log artifacts that did get written.
2. Separate side effects from report delivery: an empty/invalid JSON response can coexist with completed file writes; conversely, a nonzero/timeout wrapper status does not by itself prove success either.
3. Verify mechanically before asking Claude again — run static checks (`bash -n`, policy greps, port-binding checks, secret heuristics) and read the actual file contents rather than re-dispatching blindly.
4. Hermes may perform only narrow **mechanical** corrections to verifier-flagged static/doc issues if local prep was already user-authorized; any substantive design change should go back to Claude, not be patched directly.
5. Record the caveat explicitly in closure notes: "Claude created files but the print-mode command timed out before returning JSON," listing the Hermes-side verification evidence that stands in for the missing self-report.

Why this matters: blindly rerunning after a timeout risks clobbering or duplicating already-written work; blindly accepting the timeout as success risks shipping unverified artifacts. The safe middle path is target-artifact readback plus independent mechanical verification, then a narrow continuation only if real gaps remain.

## 6. Sub-case recoveries

### 6.1 Generator/patch-script artifact recovery (deterministic-build sub-case)

Applies when the Claude writer lane leaves partial repo artifacts after a nonzero print-mode exit, especially when the artifact is a generator/patch script that itself creates the true deliverable (a workbook, generated code, an audit bundle, etc.).

1. Do not infer success or failure from the Claude exit code alone — read the JSON `subtype`, then inspect the actual file tree. `error_max_turns` can still leave useful untracked implementation files.
2. Restore single-writer state before doing anything else: check for live Claude/child/test/Excel processes matching the workstream; if an orphan writer remains, stop and clean it up before launching another writer or running verification.
3. Preserve the partial diff before any risky continuation. Plain `git diff` omits untracked scripts/workbooks — also capture `git diff --no-index -- /dev/null <untracked-file>` (or equivalent) for untracked artifacts.
4. Classify partial generated artifacts: if a destination artifact exists, hash/compare it against its immutable source. A byte-identical destination copy is disposable and can be regenerated; a non-identical destination may contain partial work and should be preserved/inspected before overwrite.
5. Ask the same Claude session for a narrow continuation first — a short packet listing verified partial state and only the remaining mechanical gaps. Do not send a full redesign packet unless the partial state is corrupt.
6. If Claude repeatedly hits max-turns on a deterministic run and the user has already authorized the side effect, the control room MAY run the generator mechanically as an explicit, narrow deviation from normal Claude-writes/Hermes-verifies ownership: no redesign, no commit/push/stage — only direct runtime fixes to the writer-authored script — then disclose the deviation and route the final diff through reviewers.
7. **Generator-script edits invalidate previously generated outputs.** If the generator/patch script is patched after a successful run, the workbook/audit/generated files from that previous run are stale — regenerate from the immutable source and rerun verifiers before declaring completion.
8. The reviewer packet after this kind of recovery should specifically ask reviewers to check: final artifacts were generated *after* the last script patch, source hashes stayed immutable, and control-room fixes did not silently become unreviewed business logic changes.
9. If tool-call/session limits interrupt again before regeneration and reviewer closure, report state as mid-build — do not present an earlier successful run as final evidence after post-run script edits.

### 6.2 Wiki/archive write side-effect recovery (external-surface sub-case)

Applies when Claude is acting as writer/publisher (e.g. wiki/archive edits) and exits with `error_max_turns` before a final Lake-facing checkpoint.

1. Inspect process state and saved outputs — confirm whether tracked processes are still running; read saved JSON/meta/stdout/stderr from the Claude runner.
2. If JSON `subtype` is `error_max_turns` and the result body is empty, assume side effects may have happened before the report channel was lost.
3. **Verify the target surfaces independently before retrying** — for wiki/archive writes, run anonymous/no-cookie rendered verification against the exact cards that were supposed to change, checking both expected markers and forbidden markers.
4. Distinguish verifier false positives from real safety issues: site chrome can contain harmless images/text. For image-related rules, only flag poster/local image tags when the tag embeds `data:image`, local paths, or poster basenames — do not fail a page solely for the global site logo.
5. If writes succeeded and verification passes: resume Claude for report-only — a narrow continuation that explicitly forbids writes/runners/uploads and supplies the verified facts, asking only for a final `TRIAD_CHECKPOINT`.
6. If verification fails or cards are missing: resume with a narrow finish/cleanup packet containing exact current state, failed markers, remaining card list, and allowed tools — do not blindly rerun the original broad packet.

Final-report-only packet should contain: prior Claude session id; exact interrupted-run status (`error_max_turns`, no result body, return code if available); independent verification mode and timestamp; exact target cards, status codes, expected/missing/forbidden markers, render errors; an explicit "no wiki writes, no runner, no uploads — report only" instruction; and the required final block shape (`TRIAD_CHECKPOINT` with status, updated cards, summary, verification, caveats, next recommended gate).

Completion criterion: the checkpoint can be relayed only after external side effects are independently verified, any safety cleanup is complete, and the report-only continuation exits successfully with a checkpoint block.

## 7. CLI resume recipes for Claude

### 7.1 Continuation resume (tools re-enabled, scoped)

```bash
cat packet.md | claude -p --resume '<claude-session-id>' \
  --add-dir '<triad-state-dir>' \
  --output-format json --max-turns 10 \
  --allowedTools 'Read,Grep,Glob,Bash' \
  > logs/NNN-claude.json
```

For the no-tools single-turn self-report variant, see §4.1.

### 7.2 `error_max_turns` recovery decision tree for long writer passes

1. If Claude exits with `error_max_turns`, do **not** finish the code in Hermes.
2. Send a continuation packet to the *same* Claude session: unchanged scope, current acceptance criteria, any partial signals Hermes observed, instruction to produce the required `TRIAD_CHECKPOINT`.
3. If repeated continuations still hit `error_max_turns`, run Hermes control-room verification on the current tree directly.
4. Then send a **no-tools, checkpoint-only** packet to the same Claude session (§4.1): include verification results, forbid file reads/edits/commands, require `status: complete | blocked | needs_review`.
5. If Claude returns `needs_review`, route a narrow finish packet to Claude — do not infer completion from passing baseline tests alone.

### 7.3 Recovered/expired session-ID handling

Recovered sessions can also expire. If Claude (or a reviewer CLI resumed the same way) says a `checkpoint_N_recovered_session_id` can't be found:
1. Treat it as a relay/session-management issue, not a substantive model verdict.
2. Record the failed recovered ID and the stderr/error text in checkpoint logs/state.
3. Prefer resuming any other still-recoverable relevant session from the correct project/workdir first.
4. Only if nothing is recoverable, start a checkpoint-specific fallback session with a fully embedded packet, and **label the output as recovered/fallback** — do not pretend original long-context continuity was preserved.
5. Route the recovered/fallback output through the normal reviewer/closure flow.

General principle underlying this and §3/§4: treat each packet as a continuation of the *same* persistent session/thread, not a disposable one-shot — this lets Claude retain architectural/critique context. If the user corrects you ("each session should be continuous, not reopened"), record the concrete session IDs in the packet/state file and confirm future packets will resume them.

### 7.4 Read-only stream-json recovery for stalled exact-artifact authoring

Use when Claude Code print-mode or persistent-session packet authoring appears to hang or returns empty JSON while the task still needs a Claude-authored exact artifact (packet/script) before reviewer closure, and no mutating action is allowed yet — Hermes must recover the artifact and send it to reviewers, not author the gate itself.

**Trigger pattern:** a persistent session or no-tools recovery attempt returns `rc=0` but empty/partial JSON, and the packet is large enough that normal JSON output hides progress or waits silently.

**Recovery pattern:**
1. Keep the operation strictly read-only: give Claude only `Read,Grep,Glob` and explicitly forbid Bash/Write/mutation in the prompt.
2. Use a fresh read-only Claude session if the persistent session is stalled, but record the continuity loss in checkpoint notes.
3. Use stream JSON with verbose output — Claude Code requires `--verbose` whenever `--output-format stream-json` is used, and fails with `Error: When using --print, --output-format=stream-json requires --verbose` otherwise.

Known-good invocation:

```bash
cat packet.md | claude -p --no-session-persistence \
  --add-dir "$TRIAD_STATE_DIR" \
  --add-dir "$REPO" \
  --output-format stream-json \
  --include-partial-messages \
  --verbose \
  --max-turns 6 \
  --tools 'Read,Grep,Glob' \
  --permission-mode bypassPermissions \
  > response.jsonl 2> response.stderr
```

- `bypassPermissions` is acceptable only when the allowed tool set itself is read-only and Bash/Write are absent.
- Stream output may be mostly thinking/progress for several minutes — search for final text markers rather than assuming silence means failure.
- If the output is JSONL, extract assistant `content_block_delta` text deltas into one markdown file, then split explicit `BEGIN_FILE: ...` / `END_FILE` blocks.

Minimal extractor:

```python
import json, pathlib
texts=[]
for line in pathlib.Path('response.jsonl').read_text(encoding='utf-8', errors='replace').splitlines():
    obj=json.loads(line)
    if obj.get('type') == 'stream_event':
        ev=obj.get('event') or {}
        if ev.get('type') == 'content_block_delta':
            delta=ev.get('delta') or {}
            if delta.get('type') == 'text_delta':
                texts.append(delta.get('text',''))
pathlib.Path('extracted.md').write_text(''.join(texts), encoding='utf-8')
```

**Verification before reviewer closure**, after extracting artifacts:
- Run `bash -n` on any shell script.
- Count exact green and blocked sentinels.
- Run comment-stripped dangerous-action audits when raw grep would count comments or explanatory strings.
- Treat privacy-word hits in comments or reviewed synthetic literals differently from runtime-output hits; inspect the exact matching line before escalating.
- Route the exact extracted packet/script plus static-audit evidence through reviewer closure before showing the user an approval phrase.

**Anti-patterns:**
- Do not let Hermes author a substantive approval-bound script in triad mode just because Claude stalls.
- Do not count a no-tools fresh-Claude refusal as a blocker about the technical plan — it may only lack workstream context.
- Do not execute any canary/gate action just because static checks pass; reviewer closure and explicit user approval still gate execution.

## 8. Post-compaction and drift recovery discipline

### 8.1 Post-compaction task revalidation

Rule: **a preserved task list is state, not fresh authorization.** Before executing any preserved pending task after context compression:
1. Reload every governing skill named in pruned-skill markers or required by the pending tasks.
2. Treat the latest user message as the active instruction — historical summaries/preserved todos do not themselves authorize new side effects.
3. For each pending item, do the smallest direct-source recheck that could invalidate/confirm it:
   - PR/GitHub tasks → PR state, head SHA, mergeability, checks/runs for the exact head.
   - local environment tasks → a targeted import/test/manifest probe, not broad setup work.
   - live/prod/deploy tasks → approval state and current gate boundaries; no mutation.
   - secret incidents → safe pattern counts or metadata only; never reproduce values.
4. Update the task list with `still justified` / `cancelled` / `superseded` evidence before continuing.
5. If a task would require a *new* side-effect boundary (merge/rebase/conflict resolution, deploy, restart, live dial, production mutation, secret read), stop at a new explicit gate even if a related push/PR/prep gate was approved earlier.
6. Good closeout language: `"Reloaded pruned skills and rechecked pending items. No pending item was invalidated. No merge/rebase/deploy/restart/live dial/secret read occurred."`
7. Pitfalls: don't resume a historical task just because it's in a compaction summary; don't treat `pending` as `approved`; don't let a prior package/PR approval leak into merge/deploy/live execution; don't preserve environment-specific failures as durable rules — only preserve the revalidation *pattern*.

Related, narrower post-compression discipline (applies whenever a session crosses a compaction boundary mid-slice), before acting on any preserved todo item:
1. Reload any pruned skills that govern the task.
2. Re-check that the todo item is still justified from **current** evidence, not just because it's on the preserved list.
3. Re-read/re-parse the current artifacts that actually control the gate: reviewer verdicts, evidence files, repo status, process list.
4. Resume the exact lane where the in-flight action was paused — don't restart the whole workstream unless current evidence says the prior state is stale.

### 8.2 Lane re-anchoring before side effects (pre-action checklist)

A checkpoint label or approval-like phrase is **not** sufficient to switch workstreams — every individual step can look locally reasonable while the whole lane is wrong (real incident: a `CP022` prompt was mistaken for active Unity work when the session was supposed to stay wiki-only; a local commit happened before the error was caught, though nothing was pushed).

Rule: before any side effect (repo edit, commit, push, deploy, wiki write, production-data export/import, container restart, service mutation) verify all four agree:
1. latest user correction / session identity;
2. workstream slug and state directory;
3. repo path or wiki family;
4. checkpoint/gate label.

If any conflict, stop and ask/re-anchor. A bare "continue" applies to the re-anchored/latest-corrected lane, not a preserved compaction summary or a different checkpoint family.

Recovery if drift already happened: stop the wrong lane immediately; record exact repo/branch/commit/mutation and whether anything was pushed/deployed; clear or replace active todos so they can't pull the session back; re-anchor using read-only status/evidence checks only; do not roll back, amend, deploy, or otherwise mutate the wrong lane unless the user explicitly asks.

### 8.3 Long-session goal drift (whole-session trajectory, not a single-action check)

A session can drift even when every individual step is locally plausible (real incident: a planning session legitimately moved from planning cards → implementation checkpoints → became dominated by PR/CI mechanics → then reacted to an unrelated background-process-kill notification from a different workstream; the user had to ask why the session had switched tracks).

Pitfalls:
- Don't treat background process-termination notices from another workstream as active task-routing instructions; acknowledge only if necessary, don't inspect logs/processes unless asked or the killed process belongs to the current lane.
- Don't keep steering toward the latest PR gate when the user is asking about the broader planning track.
- After context compression, don't assume the preserved active todo equals the session's original strategic purpose — compare it against the earliest user message or latest explicit correction.
- Avoid answer drift: when the user asks for a basic list, give a short chronology first; don't over-justify or re-recommend unrelated gates.

Re-anchor procedure:
1. Identify the active session/workstream name and earliest user request before continuing; if context is compressed, inspect session history/DB or prior checkpoint reports rather than relying on the most recent background notification.
2. Distinguish three categories explicitly: **original strategic goal**, **legitimate implementation continuation** (derived from the original blueprint), and **actual drift** (unrelated to either).
3. Reset todos to the intended lane only after explaining the drift.
4. Don't resume PR/Unity/deploy/merge actions unless the user explicitly reselects that lane.

Archeology technique: indexed `session_search` may lag the current chat. If the user asks for session archeology, read the local profile `state.db` **read-only** to find recent sessions and earliest messages, then summarize the trajectory. Do not write state during archeology.

## 9. Reviewer packet hygiene and closure gates (Claude-side)

### 9.1 Reviewer packet hygiene when the writer's self-report is broken but disk state is verifiable

Include, explicitly, in every reviewer packet built from a partial/interrupted writer run:
- the exact user approval text that authorized the work;
- the full diff artifact path;
- focused *and* full test artifacts;
- the list of known dirty files that must NOT be staged;
- reviewer focus questions specifically about behavior, scope, and state placement;
- an explicit caveat distinguishing verified disk/test state from the writer's interrupted self-report.

If only the final commit step is blocked (writer session unavailable to commit), preserve lane ownership: queue/retry the writer after reset, or explicitly ask the user for alternate-writer authority. Do not let Hermes silently step into the repo-committer role.

### 9.2 Closing reviewer notes before a runtime/finalization gate

When a reviewer returns `approve_with_notes` with no blockers, classify each note — pure caveats can carry forward into the final report as-is; but any note that touches user-visible identity/behavior should be closed through the writer agent as a narrow follow-up packet *before* final evidence collection and finalization. After any post-review code change, run a narrow closure review, or explicitly record why the prior approval still covers the new diff.

### 9.3 Local-only commit gate (generalizes beyond any single project)

After a green static audit, reviewer closure, and evidence collection, ask the writer agent for a **read-only**, user-facing finalization-readiness statement built only from already-verified facts. Present options as restated text in chat, not only as UI picker elements (the user may not see UI choices in all clients). On explicit approval: stage exactly the reviewed paths (including untracked new files and any generated/meta files that belong to the change), run a check for whitespace/diff issues on the staged set, commit locally, then verify branch ahead/clean status. Do not push and do not start the next slice until explicitly asked to.

## 10. Exit-code / wrapper hygiene bugs

### 10.1 TDD/test-evidence exit-code capture bug (subtle, easy to get wrong)

A command like `pytest ... 2>&1 | tail -20` can display genuine RED failure text while the shell records the exit status of `tail`, not `pytest` — because in a pipeline, `$?` reflects the last command. This silently launders a real test failure into a "success" exit code if you check `$?` after the pipe. Prefer bare (unpiped) commands when capturing status in Hermes. If log previewing through `tail`/`head` is operationally necessary, redirect the full output to an artifact file first, capture `$?` from the **bare** command, preview the artifact separately, then exit with the originally captured rc:

```bash
set +e
py -3.12 -m pytest chat/tests/test_slice.py -q > "$CKPT/test_slice.out" 2>&1
rc=$?
set -e
# Optional preview, only AFTER rc is captured:
tail -40 "$CKPT/test_slice.out"
exit "$rc"
```

### 10.2 General wrapper-content mismatch discipline (applies to any lead-agent or reviewer run)

- **No verdict while a reviewer is still running.** If a required reviewer (Codex, Gemini/agy, Claude Design, etc.) has no parseable final block yet, the checkpoint is not triad-closed — report `pending` and resume/harvest the lane before asking for package/PR/merge/deploy approval. Don't let an in-progress lane get silently treated as skipped or approved.
- **Empty/metadata-only reviewer output is always `no_verdict`**, regardless of the process exit code — preserve the raw output and conversation/thread ID for continuity so a retry can resume the same lane.
- **Partial lead-agent exits are inspectable state, not closure.** If the writer agent exits nonzero or is permission-interrupted after writing files, inspect the JSON/subtype, git status/diff, and cheap local tests. If the diff itself looks useful but the final report/checkpoint is missing, ask the *same* session for a no-write checkpoint/final report built from the already-verified evidence, rather than rerunning a broad writer packet from scratch.
- Before relaying any final checkpoint note to the user, run one last focused status/diff/test check (or an editor-state probe, for GUI-adjacent tooling) whenever the session has shown any external-reversion risk — this catches cross-session changes that land after the writer or reviewers have already approved.

## 11. What not to preserve (meta caveat)

Across all the patterns above: do not encode transient path/setup failures as durable rules (e.g., don't harden "the tool always fails this way"). The durable rule is always the recovery *pattern* — inspect actual side effects independently, distinguish unrelated processes, verify mechanically, and only then decide whether to continue the same session, request a no-tools checkpoint, or escalate to the user.
