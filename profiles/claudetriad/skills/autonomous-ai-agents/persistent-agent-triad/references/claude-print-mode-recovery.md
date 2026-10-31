# Claude Print-Mode Recovery (lead/writer lane)

Detailed procedures for recovering the Claude lead lane when a `claude -p` run ends ambiguously:
nonzero exit, `error_max_turns`, session-limit/quota, timeout with empty JSON, permission denials,
stalls, orphaned processes, or a session that drifted across a compaction boundary. Read it after the
SKILL.md exit-triage bullets point here. Generic Claude Code CLI flags and JSON fields are covered in
the `claude-code` skill. Generic child-process launch, lock and kill mechanics are in
`agent-cli-process-supervision`. This file covers only what is specific to the triad lead lane.

## 1. Governing rule: the wrapper's status is not the outcome

- A nonzero exit, quota notice or `error_max_turns` does **not** prove no work happened. Claude can
  write part or all of the diff, create a commit, or publish to a wiki, then run out of turns (or lose
  its final-report turn to a permission denial) before emitting any `result` text.
- A zero exit or `subtype: success` does **not** prove work happened. The wrapper can relay a quota
  message successfully and exit cleanly.
- Only disk/external state plus cheap independent verification decide. Never say Claude "did nothing"
  unless both the raw JSON and git status/diff support it. Never say "Claude completed successfully"
  when the lead checkpoint is missing.

### Baseline inspection before any retry

1. Read the raw JSON/log: `subtype`, `is_error`, `terminal_reason`, `stop_reason`,
   `permission_denials`, `api_error_status`, `result`, `session_id`. Keep stderr and the exit code.
2. Confirm single-writer state (section 8): no live print-mode writer or test child from this
   workstream is still running.
3. Inspect the tree:
   ```bash
   git status --short --branch
   git diff --stat
   git diff --name-only
   git ls-files --others --exclude-standard
   ```
   then read the actual diffs of the touched files. Compare against the pre-dispatch state and the
   dispatch start time (dirty-file mtimes) if the tree was already dirty.
4. Decide:
   - intended edits landed: verify from the actual diff instead of rerunning the broad packet;
   - partial edits: send a narrower continuation with only the remaining task, the same scope and
     non-goals, and constrained tools;
   - off-scope or risky edits: do not reset or replace the worktree yourself; that is destructive, so
     ask the user one plain yes/no with a recommendation.

### Preserve before risky continuation

Plain `git diff` omits untracked files. Before continuing over a dirty tree, save a full bundle:
`git diff --binary > bundle.patch` plus `git diff --no-index -- /dev/null <untracked-file>` for each
untracked implementation/test file (or copy them). If a timeout or partial run leaves the tree
unexpectedly reset, test with `git apply --check bundle.patch` and inspect `git stash list` before
assuming work is lost; have Claude re-apply the bundle under a packet that forbids destructive git.

## 2. Session-limit / quota hits (distinct from max-turns)

### Signature

```text
exit_code=1  terminal_reason=api_error  api_error_status=429
subtype=success   (sometimes error_max_turns)
result=You've hit your session limit · resets <time>
```

`subtype=success` here is not acceptance evidence. With a quota notice as `result` and no
checkpoint/resolution block, the lead lane produced no usable output.

### When the limit hits before any checkpoint

1. Preserve `session_id`, raw JSON, stderr, exit code and any extraction file; they are needed to
   resume the same session.
2. Do not send Codex or agy a reviewer packet as if Claude had checkpointed. Those lanes are
   not-started / `no_verdict`.
3. Determine side effects (baseline inspection, mtimes vs dispatch start, process check).
4. No edits landed: record `blocked_claude_session_limit`, queue the same narrow packet for after the
   reset, and report it plainly. Do not retry in a loop. Codex/agy may run interim read-only
   diagnostics if useful; label them as diagnostics, never as a substitute for the lead lane.
5. Edits landed but no checkpoint: treat the tree as an **unreviewed partial writer result**. Bundle
   it and, after reset, ask the same session for a no-tools checkpoint (section 3) before reviewer
   dispatch, or follow the closure path below.
6. Resume the **same** session after reset. If it is rejected or lost, start fresh only with a fully
   embedded packet and record the continuity loss.

Runtime consent interaction (binding): if the original dispatch was stopped by a Hermes consent/
approval block that says not to retry, stop; do not auto-resume after the reset or reroute the
command. Ask the user plainly. A later message from the user starts a fresh attempt; use a longer approval
window and the exact same scoped packet and safety boundaries.

### Closing a slice whose diff landed before the quota hit

1. Classify the run as **incomplete**, whatever the subtype says; confirm no live writer remains.
2. Capture the complete dirty scope in every affected repo (section 1 bundle, `--name-status`).
3. `git diff --check` plus focused greps: the diff matches the slice and did not leak into non-goals.
4. If a RED test existed before the writer ran, re-prove RED to GREEN against the landed diff with a
   focused run before broad gates.
5. Package the actual diff and test artifacts for reviewers with the caveat "Claude hit quota before
   checkpoint; review the source/test bundle, not Claude's self-report."
6. Run the reviewer lanes. `approve_with_notes` without blockers can support closure; a lane that
   never ran stays `no_verdict` (or `waived/no_verdict` under the user's standing Gemini/agy waiver).
7. Run the full verification the slice requires (for Unity: focused plus full PlayMode and EditMode,
   XML-grounded).
8. If cheap, make one checkpoint-only attempt to the same Claude session. If still quota-blocked,
   carry the missing-lead-checkpoint caveat in the closure note.
9. Commit exactly the reviewed paths locally once reviewers clear (no user stop). Cross-repo slices:
   dependency/package repo first, then the consumer. Pushing to a shared remote needs the user's go-ahead
   (a plain yes counts).

Report it as: diff verified by Hermes, reviewed by Codex, gates passed, committed locally, with the
missing-Claude-checkpoint caveat. Never "Claude completed successfully."

### Retrying after the reset

- Re-check the JSON, tree and process list first (section 8 distinguishes our writer from unrelated
  Claude hosts).
- No useful diff: retry the same narrow packet in the same session with **fresh** log/checkpoint
  filenames so old and new logs are not conflated.
- Partial diff: bundle it, then ask for a continuation or a no-tools checkpoint; never rerun the
  writer blindly over the dirty tree.

### Lead checkpoint missing but the artifact is verifiable

Claude can author the artifact (for example a script), then have its checkpoint attempt return only a
quota notice. Hermes can verify syntax/static audit/dry run and peers can approve, but the lead lane
still has no checkpoint.

- Do not infer a lead checkpoint from artifact existence or peer approval. Record the lead lane as
  `no_verdict_until_reset`.
- Routine local work (edits, local commits) proceeds on Hermes-verified evidence plus reviewer
  clearance, carrying the missing-checkpoint caveat. There is no separate approval checkpoint to wait
  for.
- If the next step is a real boundary (live/destructive execution, deploy, external write) and depends
  on the lead checkpoint, either queue a narrow post-reset job that reruns only the checkpoint, or ask
  the user one plain yes/no whether to proceed without it (recommendation included). If the user waives it,
  label the lane waived/no_verdict, never as Claude approval.
- The post-reset packet must be self-contained: current script hash, mechanical gate outputs, peer
  reviews, exact non-goals, and a strict no-write/no-apply instruction.
- If a job scheduled from a desktop/local session reports `deliver=local`, tell the user the job id and
  that output may be saved to disk rather than posted into the chat.

## 3. `error_max_turns` and empty results

### No-tools checkpoint-only resume

When Claude edited the tree but lost its final-report turn, resume the **same** session with tools
disabled and one turn, then verify its claims independently:

```bash
claude -p --model opus --effort max --resume <session_id> --tools '' \
  --output-format json --max-turns 1 -- \
  "No tools. Give the checkpoint for your just-completed/incomplete pass: status (complete | blocked | needs_review), files changed, commands/results, what remains red/unverified, boundary confirmation."
```

- Store `session_id` from every JSON result so this is possible; redact it from user-facing text.
- If the original JSON is empty/unparseable but the diff is present and independently verified, use
  the same resume and supply the verified facts; the checkpoint must disclose that the implementation
  landed, the original log was empty/interrupted, and Hermes verified the evidence.
- `needs_review` means route a narrow finish packet to Claude; do not infer completion from passing
  baseline tests.

### Decision path for long writer passes that keep hitting max-turns

1. Hermes does not finish the code. Continue the same session: unchanged scope, current acceptance
   criteria, partial signals Hermes observed, instruction to end with the checkpoint.
2. If continuations keep hitting the limit, run control-room verification on the current tree.
3. Then send the no-tools checkpoint-only packet with the verification results, forbidding reads,
   edits and commands.
4. Split the next launch into one role only (micro-edit, rerun, or report-only) and split broad
   cross-surface packets (config + main/preload + renderer + tests) into sequential packets. Tell
   Claude in every writer packet: if turns run low, stop implementing and write a minimal checkpoint
   of completed files, remaining gaps and tests not run.

### Permission denials: no retry loops

Do not relaunch near-identical packets or alternate shell spellings hoping one gets through. Pick one:

- narrow the next packet to edit-only work that needs no denied command;
- have Hermes run the denied verification from the control-room shell after Claude edits (record both
  the child's limitation and Hermes's result in the next reviewer packet);
- correct the allowlist within the already-agreed scope (for example adding `Edit`, or `Bash` with
  explicit denies for destructive operations); this needs no user stop;
- if the task genuinely needs a wider envelope than the agreed scope (new hosts, credentials,
  production endpoints, git push), ask the user one plain yes/no stating the allowed purpose and the hard
  disallows. Example disallow list for a local backup/test-triage envelope: production/public
  endpoints, SSH/curl/wget to public hosts, Docker lifecycle, DB restore/volume deletion,
  browser/Chrome, git staging/commit/push.

A permission-denied or max-turns pass is never a successful checkpoint. Mark it `blocked` or
`needs_review`, keep the artifact, and continue once a no-tools checkpoint or Hermes-verified state
makes the next safe action clear.

### Allowlist pitfalls (common root cause of an empty `result`)

- The final status/report command gets **denied** by an over-narrow `--allowedTools` pattern, which
  burns the last turn and leaves `result` empty even though the work is complete on disk. Inspect the
  worktree, do not assume failure.
- Do not make shell allowlists so narrow that ordinary test/syntax commands are denied.
- The SKILL.md argument-order rules (flags before prompt, `--` after the variadic `--allowedTools`)
  exist because violating them turns the prompt into tool rules or stale deferred-tool-marker errors.
  `Write` alone does not authorize editing an existing file; omit `Edit` and the run ends
  permission-denied part way.
- Grant triad state/artifact dirs with `--add-dir`; if Claude asks for `/add-dir`, rerun with that
  grant rather than retrying unchanged.
- Recovery: read `permission_denials`/`stop_reason`/`subtype`/`terminal_reason`, inspect targeted
  status/diff/untracked files, run cheap Hermes-side checks, then resume the same session with a
  corrected but still scoped allowlist.

## 4. Verifying a claimed commit landed

Claude can stage and commit correctly, then hit `max_turns` producing the report.

1. Read the JSON: is the failure a report/turn-limit, or did a command actually fail?
2. Inspect real git state before any retry:
   ```bash
   git status --short --branch
   git log -1 --stat --name-status --oneline --decorate
   git diff --cached --name-status
   git diff --name-status
   git ls-files --others --exclude-standard
   ```
3. If the intended commit exists and index/worktree are clean, do **not** rerun the commit packet;
   verify the existing commit:
   ```bash
   git log -1 --format=%B
   git show --name-only --format=fuller --no-renames HEAD -- <exact reviewed paths>
   git diff HEAD^ HEAD --check
   ```
   For multi-commit runs, check each commit's contents, not only HEAD.
4. Rerun cheap local tests after the commit. Record unrun integration/runtime gates honestly as later
   promotion gates, not local-commit blockers (unless the user made them blockers).
5. Mark `committed` in state only from git evidence, never from the self-report.

Never recover with a broad `git add .` or by repeating a commit command against unknown state. A local
commit is not a push/deploy/restart go-ahead.

## 5. Timeout with empty JSON, but files were written

The Hermes terminal/wrapper can time out and leave an empty or invalid JSON file while Claude's target
files were written. Treat it as an incomplete **report**, not proof of no work (nor of success).

1. Do not rerun the writer. Read the target paths, expected files and any partial logs first.
2. Verify mechanically: `bash -n`, policy greps, port-binding checks, secret heuristics, actual file
   contents.
3. Hermes may make only narrow mechanical corrections to verifier-flagged static/doc issues inside the
   task's scope, and discloses them; any substantive design change goes back to Claude.
4. Continue with a narrow packet only if real gaps remain; otherwise get a no-tools checkpoint.
5. Closure note: "Claude created files but the print-mode command timed out before returning JSON",
   plus the Hermes verification that stands in for the missing self-report.

## 6. Side-effect sub-cases

### Generator / patch-script artifacts

Applies when Claude's deliverable is a script that produces the real output (workbook, generated
code, audit bundle).

1. Restore single-writer state (no live Claude, child, test or Excel process for the workstream) and
   preserve untracked scripts/outputs (section 1 bundle); `error_max_turns` can leave useful files.
2. Classify generated outputs: hash against the immutable source. A byte-identical copy is disposable;
   a non-identical one may hold partial work, so inspect before overwriting.
3. Ask the same session for a narrow continuation listing verified partial state and only the
   remaining mechanical gaps; no redesign packet unless the state is corrupt.
4. If Claude keeps hitting max-turns on a deterministic run already inside the task's go-ahead, Hermes
   may run the generator mechanically as a disclosed, narrow deviation from Claude-writes/Hermes-
   verifies: no redesign, no stage/commit/push, only direct runtime fixes to the Claude-authored
   script. Route the final diff through reviewers.
5. **Any script edit invalidates earlier outputs.** Regenerate from the immutable source and rerun
   verifiers after the last patch.
6. Reviewer packet asks: were outputs generated after the last script patch, did source hashes stay
   immutable, did control-room fixes turn into unreviewed business logic?
7. If limits interrupt again before regeneration and closure, report mid-build; never present a
   pre-patch run as final evidence.

### Wiki / archive writes

Claude as publisher exits `error_max_turns` with an empty result: assume writes may have happened.

1. Check whether runner processes are still alive; read saved JSON/meta/stdout/stderr.
2. Verify the target cards independently (anonymous/no-cookie rendered readback) for expected and
   forbidden markers. Do not fail a page for harmless site chrome such as the global logo; flag image
   rules only for `data:image`, local paths or poster basenames. See `wiki-publication-verification`.
3. Writes verified: resume Claude **report-only** with the interrupted-run status, verification
   results per card (status codes, expected/missing/forbidden markers, render errors), "no wiki writes,
   no runner, no uploads", and the required checkpoint shape.
4. Verification fails or cards missing: resume with a narrow finish/cleanup packet (current state,
   failed markers, remaining cards, allowed tools), never the original broad packet.
5. Relay the checkpoint only after side effects are verified, cleanup is done, and the report-only run
   exits with a checkpoint.

## 7. Resume recipes and session IDs

### Scoped continuation (tools re-enabled)

```bash
cat packet.md | claude -p --model opus --effort max --resume '<session-id>' \
  --add-dir '<triad-state-dir>' --output-format json --max-turns 10 \
  --allowedTools 'Read,Grep,Glob,Bash' > logs/NNN-claude.json
```

Stdin avoids the variadic `--allowedTools` trap and command-line limits. Record the concrete session
IDs in the state file so every packet resumes them.

### Expired or unrecoverable session IDs

Recovered session IDs can also expire ("session not found").

1. It is a relay fault, not a model verdict; log the failed ID and error text in state.
2. Prefer another still-recoverable relevant session from the correct project/workdir (resume is
   directory-scoped).
3. Only if nothing is recoverable, start a fallback session with a fully embedded packet and label its
   output recovered/fallback; never claim long-context continuity.
4. Route the fallback output through the normal reviewer/closure flow.

### Read-only stream-json recovery for stalled exact-artifact authoring

Use when the triad needs a Claude-authored exact artifact (packet, script) before reviewer closure, the
persistent or no-tools attempt stalls or returns `rc=0` with empty/partial JSON, and nothing may be
mutated yet. Hermes recovers the artifact; it does not author the gate itself.

```bash
cat packet.md | claude -p --model opus --effort max --no-session-persistence \
  --add-dir "$TRIAD_STATE_DIR" --add-dir "$REPO" \
  --output-format stream-json --include-partial-messages --verbose \
  --max-turns 6 --tools 'Read,Grep,Glob' \
  > response.jsonl 2> response.stderr
```

- Read-only only: `Read,Grep,Glob`, prompt forbids Bash/Write/mutation. Normal permission mode:
  the `--add-dir` grants already allow the reads, and a tool list limits capability, not which
  files can be reached. Never change the permission mode to recover a stall.
- Only for a stall or empty output. If the earlier attempt showed a permission or consent prompt,
  this is not the fix: stop and ask the user (runtime consent blocks, D4).
- Record the continuity loss of the fresh session. `stream-json` with `-p` requires `--verbose`.
- Output can be thinking/progress for minutes; search for final markers before calling it dead.
- **Extract from one text channel only.** The stream can repeat the answer as deltas, full assistant
  messages and the final `result`; concatenating channels duplicates fragments and corrupts exact
  artifacts. Prefer a complete final `result` or last full assistant text; otherwise rebuild only from
  `stream_event` / `content_block_delta` / `text_delta`. Validate expected headings/sentinels, then
  split `BEGIN_FILE:` / `END_FILE` blocks.
- Before reviewer closure: `bash -n` on shell scripts; count exact green/blocked sentinels; run
  dangerous-action audits on comment-stripped text; inspect each privacy-word hit (a comment or
  reviewed synthetic literal is not a runtime-output leak). Route the exact extracted artifact plus
  audit evidence to Codex closure.
- Do not let Hermes author a substantive gate script because Claude stalls. Do not read a fresh
  no-tools Claude's refusal as a technical blocker; it may just lack workstream context. Passing static
  checks is not permission to execute: reviewer closure gates it, and a live/destructive action still
  needs the user's go-ahead (a plain yes counts).
- If Hermes's own terminal raises a consent block during local extraction/staging and says not to
  retry, stop, do not reroute through another tool, and ask the user plainly.

## 8. Process state: stale writer, unrelated host, Windows orphans

### Stale writer vs unrelated Claude host

A remaining `claude.exe` may be an older interactive session or MCP host, not the stalled writer.
Before killing or relaunching, inspect command line, parent, creation time and children. If it owns MCP
servers, relay processes, or another workstream's packet, leave it alone, and do not launch a
duplicate writer just because the JSON output file is empty. Never kill by process name.

### Orphaned native `claude.exe` after a Hermes-level kill (Windows / Git Bash)

Killing the Hermes background wrapper can stop the MSYS wrapper while the native `claude.exe` child
keeps editing the repo: a silent second writer.

Signs: files keep changing after the kill; concurrent-writer conflicts or content drift; `ps -ef`
still shows `...\.local\bin\claude.exe` on old packet text while logs are stale.

1. Stop launching writer packets.
2. Find native children for this workstream (match packet/workstream/state-dir strings, not the name
   `claude`; build needles so the grep cannot match itself):
   ```bash
   ps -ef | grep -E 'workstream-slug|triad-state-dir' \
     | grep -E 'claude\.exe|\.claude/shell-snapshots|pytest|npm run' | grep -v grep
   ```
3. Kill only trees you can prove this workflow launched (command line plus start time re-checked just
   before the kill): `taskkill.exe /PID <pid> /T /F`. If ownership cannot be proven, ask the user one
   plain yes/no. If a consent block stops the kill, stop and report.
4. Re-check no matching writer/test process remains.
5. Capture stabilized state:
   ```bash
   git status --short --branch
   git diff --name-only --diff-filter=U
   git grep -nE '^(<{7}|={7}|>{7})( |$)' -- . ':!*.md' ':!uv.lock' || true
   git diff --check
   ```
6. Resume with exactly one writer, preferably an observable stream-json launch whose wrapper records
   the native PID and kills it on exit:
   ```bash
   cleanup_child() { [ -n "${child_pid:-}" ] && taskkill.exe /PID "$child_pid" /T /F >/dev/null 2>&1; }
   trap cleanup_child TERM INT EXIT
   claude -p --output-format stream-json --include-partial-messages --verbose ... > events.jsonl 2> stderr &
   child_pid=$!; echo "$child_pid" > logs/claude-child.pid
   wait "$child_pid"; rc=$?; trap - TERM INT EXIT; exit "$rc"
   ```

Test/build output produced during the orphan period is a clue, not acceptance evidence; rerun the
gates once single-writer state is restored.

## 9. Compaction, lane re-anchoring and goal drift

### Post-compaction revalidation

A preserved task list is state, not fresh authorization.

1. Reload every governing skill named in pruned-skill markers or needed by the pending tasks.
2. The latest message from the user is the active instruction; summaries and preserved todos authorize
   nothing by themselves.
3. Do the smallest direct-source recheck per pending item: PR tasks (state, head SHA, mergeability,
   checks for that exact head); local env tasks (a targeted import/test/manifest probe); live/deploy
   tasks (current go-ahead scope, no mutation); secret incidents (pattern counts/metadata only, never
   values). Re-read the artifacts that control the gate: reviewer verdicts, evidence files, repo
   status, process list.
4. Mark each item still justified / cancelled / superseded, then resume the exact lane where the
   in-flight action paused; do not restart the whole workstream unless evidence says state is stale.
5. Local, in-scope work continues after the recheck. A task that crosses a real boundary (merge to a
   shared branch, deploy, restart, live change, production mutation, secret read) not covered by
   the user's current go-ahead gets one plain yes/no; a go-ahead for push/PR prep does not extend to
   merge/deploy.
6. Closeout line: "Reloaded skills, rechecked pending items; none invalidated; no merge/deploy/
   restart/live change/secret read occurred."

### Lane re-anchoring before side effects

A checkpoint label or approval-like phrase is not enough to switch workstreams; every step can look
locally reasonable while the lane is wrong (a prompt from another checkpoint family was taken as
active work and a local commit landed in the wrong repo before anyone noticed).

Before any side effect (repo edit, commit, push, deploy, wiki write, data export/import, restart),
check that all four agree: The user's latest correction / session identity; workstream slug and state
directory; repo path or wiki family; checkpoint label. On conflict, re-anchor from evidence; ask the user
only if the evidence cannot tell which lane is intended. A bare "continue" applies to the re-anchored
lane, not to a compaction summary or another checkpoint family.

If drift already happened: stop the wrong lane; record exact repo/branch/commit/mutation and whether
anything was pushed/deployed; clear or replace todos that would pull the session back; re-anchor with
read-only checks; do not roll back, amend or deploy the wrong lane unless the user asks.

### Long-session goal drift

Sessions drift through plausible steps (planning, then implementation, then PR/CI mechanics, then a
reaction to another workstream's process-kill notice).

- Another workstream's background notices are not routing instructions; don't inspect them unless
  asked. Don't keep steering to the latest PR gate when the user asks about the broader track. When asked
  for a basic list, give a short chronology, not re-recommended gates.

Re-anchor from the user's goal, latest correction and permitted handoff/current artifacts; separate
continuation from drift and reset todos. Never backfill a handoff-only restart from old chats or session
databases: ask for missing facts instead. Resume a different lane only when the user reselects it.

## 10. Reviewer packets and closure after a broken self-report

Every reviewer packet built from an interrupted writer run includes:

- the instruction/go-ahead that scoped the work (quoted as given, not as a required phrase);
- the full diff artifact path and focused plus full test artifacts;
- known dirty files that must not be staged;
- focus questions on behavior, scope and state placement;
- an explicit caveat separating verified disk/test state from the writer's interrupted self-report.

Closure:

- `approve_with_notes` without blockers: pure caveats carry into the report; notes that touch
  user-visible identity/behavior go back to Claude as a narrow follow-up before final evidence. After
  any post-review change, run a narrow closure review or record why the prior approval covers it.
- Once reviewers clear, stage exactly the reviewed paths (including new untracked and generated/meta
  files that belong to the change), `git diff --cached --check`, commit locally, verify ahead/clean.
  No user stop for this. Pushing to a shared remote needs the user's go-ahead.
- Lane ownership: if only the commit step is blocked because the writer session is unavailable, queue
  the writer after reset or ask the user once whether Hermes should commit; Hermes does not silently become
  the repo committer.
- Before relaying a final checkpoint, run one last focused status/diff/test check when the session has
  shown any risk of external reversion. Reviewer-lane verdict states: `references/reviewer-transport.md`.

## 11. Exit-code capture bugs

`pytest ... 2>&1 | tail -20` shows real RED output while `$?` is `tail`'s status, laundering a failure
into success. Capture the bare command's status, then preview:

```bash
set +e
py -3.12 -m pytest tests/test_slice.py -q > "$CKPT/test_slice.out" 2>&1
rc=$?
set -e
tail -40 "$CKPT/test_slice.out"   # preview only after rc is captured
exit "$rc"
```

(`set -o pipefail` also works in bash, but an artifact file keeps the full log for reviewers.)

## 12. What not to preserve

Do not turn one-off path/setup failures into rules ("the tool always fails this way"). The durable
rule is the recovery pattern: inspect side effects independently, separate our processes from
unrelated ones, verify mechanically, then choose continuation, a no-tools checkpoint, or one plain
question to the user.
