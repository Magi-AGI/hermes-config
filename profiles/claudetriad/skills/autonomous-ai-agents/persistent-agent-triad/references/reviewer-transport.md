# Reviewer transport: agy (Gemini) and Codex lanes, verdict hygiene

Detail and recovery procedures for getting a real, current, countable verdict out of the reviewer
CLIs: agy (Gemini via Antigravity) and Codex CLI. The SKILL.md lane quick reference holds the
one-line dispatch/resume shapes; read this file when a lane misbehaves, when a flag shape is
rejected, when a result looks odd, or before building a new packet transport. For generic Codex
usage (install, auth, one-shot coding tasks) load the `codex` skill.

## The rule underneath everything

- A transport failure, quota block, timeout, stale/off-topic answer, CLI syntax error, or wrapper
  error that leaves no complete current-topic review is `no_verdict`, never approval and never rejection.
  A complete verdict inside an error envelope follows the status/content-mismatch confirmation procedure
  below; the envelope alone is not the verdict. `changes_required` is controlling until Claude resolves
  it, however favorable any other signal looks.
- CLI syntax failures (the process exits before the model runs) are `no_verdict_transport`: fix
  the syntax against the installed CLI's `--help` (not remembered flags) and retry the SAME
  packet in the SAME persistent lane.
- Do not harden one hiccup into "agy/Codex cannot do X". Every failure shape below has a
  reliable recovery; change the transport, not the reviewer.
- These are NOT verdicts even though they look like responses: `Current Conversation Details`,
  `conversation://...` or transcript-path text; a clarification request; usage/auth/quota/
  permission boilerplate; an empty `response`; a block reviewing the previous checkpoint.
- A quarantined, quota-blocked or dead Gemini lane is recorded `waived/no_verdict` and the round
  proceeds on Codex's verdict under the user's standing waiver. Do not stop to ask the user for this. If
  the step being gated is itself an external write/deploy, that step is already a user boundary:
  mention the missing lane in the one plain yes/no you would ask anyway.
- Any other missing lane (e.g. Codex auth/quota): on a low-risk internal slice proceed with the
  missing lane recorded as a caveat; on high-risk, final, or external-write scopes the missing
  second opinion is a real gap - raise it once as a plain yes/no (waive / wait / substitute).
- A reviewer verdict never self-authorizes repo edits; findings route back to Claude as sole writer.

## agy (Gemini via Antigravity)

### Flags and version notes

- No `agy run` subcommand (1.1.x): prompts come only from `-p`/`--print`,
  `-i`/`--prompt-interactive`, or stdin. `agy run ...` fails with `unexpected argument "run"`.
- `--conversation <id>` (or `AGY_CONVERSATION` env), not `--conversation-id`.
- A bare positional prompt is ignored (warning, not error) - always use `-p`/`--print`.
- Read-only reviewer posture: `--mode plan --sandbox`. `--output-format json` for parsing,
  `--print-timeout <dur>` to bound the run.
- Naming a path in the prompt does not grant read access. Directories outside the workdir
  (triad checkpoint/state dirs) need `--add-dir <dir>`, or embed the excerpts instead.
- agy has no MCP allowlist (no `--allowed-mcp-server-names` equivalent). Do not build a reviewer
  lane on MCP tools unless the user explicitly wants that connector lane and can approve prompts
  interactively; for headless MCP permission denials see `references/windows-and-mcp-permissions.md`.
- `--disable-slash-commands` can make `--mode plan` advisory-only; when you use it, state the
  read-only requirement in the prompt text as well.
- Preferred dispatcher is the `antigravity-agy-worker.sh` worker; if it is not on PATH use the
  profile template at `skills/autonomous-ai-agents/hermes-subscription-provider-routing/templates/antigravity-agy-worker.sh`
  or direct `agy` with the same posture. Never fall back to the retired `gemini` CLI.

### Flag-ordering gotcha: `-p` swallows the next token

`-p`/`--print` consumes the very next token as the prompt. Confirmed with both `--conversation`
and `--add-dir` getting swallowed - treat it as general agy behavior:

```bash
agy --print --conversation "$CONV" ... "$PROMPT"   # broken: prompt = "--conversation"
agy -p --add-dir "$BASE" ...                         # broken: prompt = "--add-dir"
# stderr: Error: --print took "--conversation" as its prompt, so the intended prompt
# was left as an argument and ignored. Attach the prompt to the flag (--print='your prompt')...
```

Fix: attach with `=` (`--print="$PROMPT"` / `-p="$PROMPT"`) or make `-p "$PROMPT"` the last
tokens. When hit mid-review: classify as transport failure, do not count the empty output, retry
the same packet in the same conversation with the prompt attached, then extract the markdown block.

### Known-good shapes (variants beyond the quick reference)

```bash
unset GOOGLE_API_KEY GEMINI_API_KEY GOOGLE_GENAI_API_KEY   # subscription OAuth, not metered API
agy --conversation "$CONV" --add-dir "$CHECKPOINT_DIR" \
  --mode plan --sandbox --output-format json --print-timeout 15m \
  --print="Read the packet at $ABS_PACKET and return exactly one TRIAD_REVIEW block." \
  >"$OUT" 2>"$ERR"

# inline env form, prompt last:
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation "$CONV" --mode plan --sandbox --output-format json \
  --print-timeout 120s --add-dir "$STATE_DIR" -p "Review this packet file read-only: $ABS_PACKET"

# self-embedded no-tools fallback: stream-json stdin, no -p/--print
python - <<'PY' > "$CKPT/no_tools_review_prompt.jsonl"
import json, pathlib
prompt = pathlib.Path("$CKPT/no_tools_review_prompt.md").read_text(encoding="utf-8")
print(json.dumps({"event":"user","text":prompt,"message":{"role":"user","content":[{"type":"text","text":prompt}]}}))
PY
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation "$CONV" --mode plan --sandbox \
  --input-format stream-json --output-format stream-json --print-timeout 15m \
  < "$CKPT/no_tools_review_prompt.jsonl" > "$OUT" 2> "$ERR"
```

- Packet by absolute path is the default, but only when path access is granted (`--add-dir`).
- **Input transport (reconciled; latest evidence wins).** Never put the packet itself in argv:
  `-p="$(< packet.md)"` fails with `Argument list too long` before agy starts. Default: a short
  `-p` naming the absolute packet path, with its directory granted by `--add-dir`. Fallback when
  headless file reads are denied: a self-embedded prompt that opens with "Do not use tools. Do not
  run commands. Everything needed for review is embedded below.", sent via `--input-format
  stream-json --output-format stream-json` with one `{"event":"user", "text": ..., "message":
  {"role":"user","content":[{"type":"text","text":...}]}}` line and no `-p`/`--print`. Plain
  `--print` consumes an argument and `--print=-` treats `-` as the literal prompt, so do not use
  either for stdin. The older "stdin timed out" note was a `-p '...' < packet.md` combination
  (prompt flag plus redirected packet); don't combine them. The worker script writes stdin to a temp
  file and passes the path, which is the file-path default again.
- **Validate a no-tools fallback reply:** `status: SUCCESS`, non-empty `response` containing a
  complete block with an explicit verdict, `denied_actions` absent/null, and the reply ties back to
  the embedded hashes. `--disable-slash-commands` prints a "--mode plan has no effect" warning; that
  is acceptable only when all the above hold. Recompute hashes and strip stale summary prose before
  embedding, or the reviewer approves the wrong boundary.
- Capacity/retry warnings on stderr can accompany valid JSON - still extract `.response`.

### Parsing agy output

- Save stdout and stderr separately; keep the raw JSON next to the extracted review `.md`.
- Check several fields (`response`, `result`, `content`, `text`) before concluding there is no
  body. `response` may itself hold a nested JSON blob: parse outer JSON, then inner `response`.
- Structured top-level `verdict`/`closure_ready` can be `null` while the markdown body carries a
  real verdict (`approve_with_notes`, `Blockers: none`). Read the `TRIAD_REVIEW ... END_TRIAD_REVIEW`
  block, not just the structured fields.
- Countable = both `TRIAD_REVIEW` and `END_TRIAD_REVIEW` present, verdict + blockers parse, on
  topic. A truncated block is `no_verdict` until a retry returns a complete one.

### Permission-preserving recovery

Keep `--mode plan --sandbox` and the existing permission boundary. If the reviewer tried an
unneeded shell command, retry once in the same conversation with permitted file-reading tools
only and explicitly forbid shell and `RunCommand`. If those reads cannot reach the packet, use
the no-tools embedded transport above and declare exactly which sources it covers. Do not add
`--dangerously-skip-permissions` or widen grants to evade a denial; prompts and time caps do not
enforce read-only access. A tool-level consent block stops the relay until the user requests a
fresh attempt and that attempt's prompt is accepted.

## agy failure shapes and recovery

### "SUCCESS but empty"

Symptom: exit 0 / `status: SUCCESS`, empty `response`; stderr may say a `command(<target>)`
allow-rule is needed. Cause: headless mode silently auto-denied a file-read or command permission
it would prompt for interactively. Record `blocked_no_verdict`.

Options, within the existing authority: remove the unnecessary command and use permitted file reads;
make the packet self-contained so no tool is needed; or ask the user for the specific missing read
permission. Do not change persistent settings or bypass permissions as an automatic retry.

Recovery template:
1. Preserve the failed run's raw JSON/stderr and its `conversation_id`.
2. Retry ONCE in the same conversation with a short corrective prompt: "Do not use tools,
   commands, shell, or file reads"; the packet (or its embedded excerpts) is provided; return
   exactly one `TRIAD_REVIEW` block; if review is impossible from loaded context return
   `verdict: blocked` and say why.
3. Success: record as a recovered review, with the continuity path in closure notes.
4. Still empty: `no_verdict`; retry later, use a fresh self-embedded lane with continuity loss
   disclosed, or record `waived/no_verdict` and proceed on Codex.

### Status/content mismatch: `status: ERROR` with a complete block

Wrapper status and model response are separate facts. An `ERROR` can be a transport/file-offset
problem while `response` holds a complete block.
1. Extract and save the block as advisory; record the wrapper error as a caveat.
2. Check it is source-grounded, not built on a tool call that the log shows failed.
3. Send a same-conversation confirmation: no file reads, no tools, "confirm your prior verdict and
   whether any blocking issues exist" (or a compact self-embedded packet).
4. Count it only if the original block was complete AND the confirmation restates the same
   verdict/blocker status. Report it as "transport anomaly, not review failure".
5. If the confirmation hits quota or returns no block, keep the original as caveated/advisory; if
   no complete block exists at all, it is `no_verdict` -> Codex under the standing waiver.
- Never let wrapper status override a complete on-topic body, and never let a complete body
  override a wrapper showing real errors without that independent confirmation.
- Keep the existing `--conversation` lane; do not spawn a fresh one just to dodge the anomaly.

### Wrong shape / no review

Conversation metadata, a clarification prompt, or permission-denied/no-output wrapper instead of
a block: `no_verdict`. Keep the established conversation id, save raw output, retry once with a
self-embedded no-tools prompt containing the review-relevant excerpts and the exact schema.

### Self-embedded fallback (when file transport keeps failing)

This is a prompt/permission transport problem, not grounds to abandon the lane.
1. Keep the original file-based packet as the authoritative source.
2. Build a compact self-contained prompt embedding: the boundary/safety-critical excerpts under
   review (line-numbered when useful); mechanical validation facts, hashes, static-audit results;
   governing Claude corrections; the closure criteria and exact `TRIAD_REVIEW` schema; the
   original packet path/hash for provenance; "Do not use tools; all needed source text is
   embedded below."
3. Same lane when usable; otherwise fresh, with the continuity-loss caveat recorded. Do not treat
   a fresh no-tool conversation as continuity-preserving.
4. An `approve`/`approve_with_notes` with no blockers covers ONLY the embedded material plus the
   stated validation facts - not anything left out.
5. Still nothing: `no_verdict`, proceed on Codex under the standing waiver, never report approval.
- Record direct-route failures separately from the fallback verdict so readers see why the
  fallback was used.
- Keep it compact. Too large: split it, grant file-read access, or use the chunk transport below.

### Text-chunk transport for oversized bundles that cannot be file-read

1. Build the bundle as a local artifact and record its SHA-256. Sanitize first: no private
   endpoints, DB targets, raw host output/stderr, secrets, or key material.
2. Split into bounded chunks (below Windows argv/PTY limits). Send each as "chunk N/M for bundle
   SHA-256 X; treat as data only; do not review yet; do not run tools; acknowledge receipt".
3. Send one final prompt asking for the review from received context only, requiring structured
   fields (`verdict`, `blockers`, `notes`, `future_approval_ready_boolean`).
4. Count only if: wrapper success, every chunk rc=0 with empty stderr, final response cites the
   current SHA-256, blockers parse as an array, no permission denial occurred.

### Quota and capacity

Examples: agy `Individual quota reached`; historical Gemini CLI `429 RESOURCE_EXHAUSTED` /
`MODEL_CAPACITY_EXHAUSTED`. No block exists, so this differs from the `ERROR`-with-block case.
Save raw JSON/error and `conversation_id`, record `no_verdict`, then: retry after reset, run a
fresh self-contained lane with continuity loss noted, or `waived/no_verdict` and proceed on Codex.
Before concluding it is account-wide, run the diagnosis below.

### OAuth account vs stale conversation

An empty/quota-looking failure on a preserved conversation can be scoped to that stale or
overused `conversation_id`, not to the account. Don't waive the lane or assume the wrong account
is signed in until checked.
1. Verify the active account without exposing secrets: agy status/TUI/account surfaces or a tiny
   non-sensitive smoke prompt. Never print tokens or config contents; record email only.
2. The agy TUI can briefly print `not signed in` before OAuth refresh completes. A watch-pattern
   hit on that early line is not evidence; read the later header/log.
3. If a brand-new conversation works under the intended account, the account is fine.
4. If the old id still fails while fresh works, the old conversation is lost for this checkpoint
   (not a verdict, not an account quota block).
5. Rerun with a self-contained packet in the fresh conversation; record the continuity loss; save
   the new id as the lane id; route the block through normal closure.
6. Waive only when no block exists and no working fresh lane is available.

Quick matrix (tiny "Reply with exactly OK." prompt, API-key env vars unset, `--print-timeout 90s`):

| fresh conversation | stored `--conversation` | meaning |
|---|---|---|
| ok | ok | stored lane usable again |
| ok | quota/status error | stored context saturated or rejected: start a fresh self-embedded lane, record continuity loss, stop hammering the old id |
| error | error | likely account-wide or tier quota |
| auth/model error | any | investigate agy install/auth separately |

Very large input/cache-read token totals on the stored conversation support the saturation reading.
`agy models` proves backend access, but agy has no reliable `whoami`/quota/subscription command:
don't claim the CLI verified which account or tier is in use unless the user confirms it outside agy.
Record: old id + raw error path, verified account (email), smoke result, replacement id,
continuity preserved/lost, final verdict.

### conversation_id persistence and loss

- Capture `conversation_id` from each run's JSON and store it in workstream state; resume with
  `--conversation`. Reuse it even for preliminary (lead-blocked) reviews - adversarial context
  across checkpoints is the point of the persistent lane.
- Do not let an incidental smoke-test or fallback conversation id overwrite the established lane
  id unless the old one is confirmed lost.
- Never reuse an old standalone Gemini CLI `session_id` as an agy conversation id.
- Lost or rejected (`No conversation found`, or nothing recoverable - `agy --help` has no way to
  list sessions): this is reviewer-dispatch recovery, not a verdict and not a task failure.
  Rebuild a fully self-embedded packet from authoritative checkpoint files, record the lost id
  and the continuity loss in the checkpoint note, capture the new id, continue transparently.
  Never report a new lane as continuous context.

### Resource guard (procedure detail)

After a local resource runaway (uncontrolled agy/Antigravity memory growth), quarantine the lane
as `no_verdict/resource_guard_required`; it is not an always-on reviewer until a bounded wrapper
exists. The re-enable conditions are in the SKILL.md quick reference. In practice the wrapper
must: kill the whole process tree (not just the parent) when RSS crosses the agreed cap or the
wall-clock limit expires; save stdout/stderr/rc artifacts even on kill; and leave MCP/shell side
work off unless explicitly approved. A kill by the watchdog is `no_verdict`, handled like quota.
For process-tree supervision mechanics load `agent-cli-process-supervision`.

### Windows argv limits

Long `-p` prompts can exceed the Windows `CreateProcess` limit (`WinError 206`) or break shell
quoting in Git Bash. Prefer packet-by-path, plain-stdin self-embedded prompts, or compact summaries. A short
Python wrapper that resolves the native binary with `shutil.which('agy')` and passes argv as a list
avoids shell quoting. For closure resends send only blockers, revised clauses, closure questions
and the verdict schema - not the original packet.

## Codex CLI

### Resume syntax (version-sensitive)

Run `codex exec resume --help` on the installed build before trusting any remembered shape. Key
facts: `resume` is a subcommand of `codex exec` and accepts a narrower option set than a fresh
`codex exec`; flags placed after `resume`'s positional args are parsed as resume arguments. The
literal `-` prompt argument reads the prompt from stdin.

Confirmed rejected:
```bash
codex exec resume "$THREAD" -s read-only --json -o "$FINAL" "$PROMPT"
# error: unexpected argument '-s' found
# Usage: codex exec resume [OPTIONS] [SESSION_ID] [PROMPT]
```

Observed-working variants (different builds; pick the one `--help` accepts):
```bash
# a) exec-level flags before resume (sandbox as global option of exec)
codex exec --sandbox read-only --json -o "$REVIEW_MD" resume "$THREAD" - < "$PACKET" > "$EVENTS" 2> "$ERR"
codex exec -s read-only -o review.md --json resume --last "$PROMPT"
# b) --json / -o after resume but before the thread id, stdin prompt
codex exec resume --json -o "$REVIEW_MD" "$THREAD" - < "$PACKET" > "$EVENTS" 2> "$ERR"
# c) sandbox/approval via -c config overrides (note the quoted-string value)
codex exec resume -c 'sandbox_mode="read-only"' -c 'approval_policy="never"' -o "$OUT" "$THREAD" "$PROMPT"
codex exec resume -c sandbox_mode='"read-only"' --json -o "$FINAL" "$THREAD" "$PROMPT" > "$JSONL" 2> "$ERR"
# d) out-of-repo workstream dir
codex exec --skip-git-repo-check --json -o "$REVIEW_MD" resume "$THREAD" - < "$PACKET" > "$EVENTS" 2> "$ERR"
# e) piped stdin, flags after the prompt marker (accepted on some builds)
cat "$PACKET" | codex exec resume "$THREAD" - --json -o "$REVIEW_MD" > "$EVENTS" 2> "$ERR"
```

- If `-s`, `-C` or `-a` is rejected in one position, move it before `resume`, switch to the `-c`
  form, or omit it only when the prompt and workdir already constrain a read-only reviewer.
  Record the accepted invocation in state; do not keep retrying a malformed command.
- A fresh adversarial review can pass the repo with `-C <repo>` and out-of-repo checkpoint dirs
  with `--add-dir <checkpoint-dir>`. A repo-only scope can yield a stale/irrelevant review
  because the packet itself is unreadable to Codex.
- Untrusted / not-a-git-repo errors: rerun from the repo workdir with absolute paths, or add
  `--skip-git-repo-check`. That is setup friction, not a verdict.
- Run from the actual repo when reviewing repo diffs; absolute paths for out-of-repo artifacts.
- Preserve the JSONL `thread_id`/session id for state and closure resumes.

### Auth failures

`codex login status` can say logged in while `exec resume` fails with 401 / `refresh_token_reused`
/ `token_expired` / cannot refresh. That is auth state, not a verdict: record `no_verdict`, ask
the user to run `codex login` (or logout/login) - only the user can - then retry the same saved thread.

### Large packets and argv limits

- Do not pass a large self-contained packet as one argv prompt on Windows: `The command line is
  too long.` Use stdin with `-`:
  ```bash
  codex exec -s read-only --json -o "$CP/<cp>-codex-review.md" - < "$CP/<cp>-codex-review-prompt.md" > "$CP/<cp>-codex-review-events.jsonl" 2>&1
  ```
- A short "just read this path" prompt can fail differently: Codex returns a meta response
  asking for the diff. Verify the `-o` file holds the verdict block, not a meta request.
- Avoid `tool -p "$(cat packet.md)"` for any CLI; shell/Node wrappers hit argv limits too.

### Artifacts: `-o` is primary, JSONL is backup and audit

- The `-o`/`--output-last-message` file is the primary artifact; count it only once it contains
  the expected sentinel (`TRIAD_REVIEW` ... `END_TRIAD_REVIEW`).
- Always keep the full JSONL event stream. If `-o` is missing or truncated, recover the final
  `agent_message` from the `item.completed`/`turn.completed` events. The stream also proves which
  prompt/packet files Codex actually read.
- Inspect stderr and the artifacts before retrying; many "failures" already hold a complete review.

### Wrapper alive after a complete review: artifact-first harvest

The artifact contract, not the process handle, is the source of truth for closure. Codex (and
sometimes agy) can write the final `-o` artifact and emit `turn.completed` while the background
wrapper stays alive - often an attached MCP/stdio subprocess under a Windows/Git Bash PTY.

Harvest only when ALL hold: the rc artifact exists with the expected code (where the wrapper
writes one); the final artifact contains the sentinel and matching end marker with a usable
verdict; stderr is empty or already classified as wrapper noise; the verdict is recorded in state.

Sequence: read `-o` first -> if missing, parse JSONL for the latest complete `agent_message`
containing the block -> verify end marker + verdict -> save and count with a transport-anomaly
note -> give the wrapper one short wait -> if still silent, kill ONLY that stuck wrapper (never
before the review is captured). If killing it raises a Hermes consent/destructive-action gate,
stop and report that gate plainly; do not reroute the cleanup through another tool.

Not harvestable: a quota-message wrapper, partial transcript text, a nonzero rc with some prose,
or a stuck-but-silent wrapper. With no complete block anywhere, it is `no_verdict`: one compact
retry, or reroute. This does not change the keep-the-same-thread rule.

### Resumed-thread freshness / stale-topic detection

A resumed thread can emit a syntactically valid block about the PREVIOUS checkpoint. Before
counting any verdict check: does it name the active checkpoint/task, cite current artifacts and
decision terms, and avoid centering files/tests/commits from a prior checkpoint? A stale block is
a dispatch failure, not `approve_with_notes`. Keep the same thread and correct it:

```text
Your previous output for <checkpoint> was INVALID/stale: it reviewed <old topic>, not <current topic>.
Correct it now in the SAME persistent lane. Review ONLY:
- <current packet path>
- <sanitized evidence path>
Out of scope: <old topic/artifacts>
Safety: read-only review; no mutations; no raw prose quotes (names/counts/metrics/paraphrase only).
Return exactly one TRIAD_REVIEW block ...
```

Fresh session only if the stored thread is lost/rejected or the user asks - and disclose the
continuity loss. The same topicality check applies to agy.

## Cross-reviewer rules

### Private-content sanitization for packets

- Raw private bodies (wiki cards, personal data, restricted docs) may live in local/private
  artifacts and reviewers may be pointed at those local artifacts. Every packet, correction
  prompt, and report that is relayed (to the user, other agents, wider logs) uses names, counts,
  hashes, similarity metrics and high-level paraphrase only. Forbid quoting raw prose, headings,
  body lines or long substrings in anything leaving the private boundary.
- Weak lexical signals (raw counts of words like "source", "merge", "rationale") are often just
  topical vocabulary. Separate real packet-content evidence from them before reporting risk.

### Superseding stale reviewer artifacts

When a lane's transport changes mid-checkpoint (e.g. retired `gemini` CLI -> agy), the transport
correction is controlling: a review produced through the retired path is historical/superseded
once the current lane is available.
1. Keep the old artifact, labeled historical/superseded for this checkpoint.
2. Rerun through the current lane (agy by absolute packet path, `--add-dir` for out-of-repo
   dirs, credentials unset); save raw JSON + extracted block; store the new conversation id.
3. Repoint downstream packets/handoffs at the new review.
4. If an external handoff was already published from the old review, do not overwrite it: publish
   the corrected bundle under a new non-colliding prefix (e.g. append `-agy/`), record the old
   prefix as untouched/historical, and keep the upload result (exact file count, no extras,
   `deletes: []`). Overwrite only if the user says so.
5. State plainly which review superseded which.

### Branch safety: read-only reviewer CLIs can still mutate a checkout

A lane prompted as read-only can still mutate the working branch if the CLI has broader local git
permission or follows stale session state (confirmed: a Codex reviewer cherry-picked an unrelated
parked commit onto the active branch). Treat reported or noticed contamination as a real blocker
until independently rechecked.
1. Before every dispatch record branch + HEAD, `origin/main..HEAD`, tracked diff name-status,
   and known untracked-noise exceptions.
2. On any contamination report or suspicious state, run an independent git recheck first.
3. If confirmed: save the intended scoped diff; create a backup branch at the contaminated HEAD
   (keep the accidental commit, don't ship it); recreate the branch from the intended base;
   reapply only the intended diff; prove `origin/main..HEAD` and the tracked diff are scoped
   again. Do not stage untracked reference/import dirs while recovering.
4. Do not rerun that reviewer against the live checkout: use an isolated clone/worktree from the
   intended base with the patch as an uncommitted diff and the identical packet; check both the
   sandbox and the live repo status afterwards.
5. Repeat the cleanliness check before commit/PR; an earlier "clean" proof predates the reviewer.
- Keep source findings separate from state-contamination findings; verify both independently.
For worktree/branch mechanics load `github-pr-workflow`.

### Multi-reviewer disagreement closure

When one reviewer returns `changes_required` and another approves with notes: relay both full
reviews to Claude; Claude revises and explicitly disposes of each blocker (autonomously, no user
stop); send a focused closure prompt to both reviewers (not the whole original packet); close only
when closure reviews report no blockers. If both reviewers flag a contradiction in a request that
goes to the user, Claude issues a final addendum before the user is asked.

### Output-parsing gotchas

- Reviewers may emit thinking/prose before the block. Keep raw logs; extract only the
  `TRIAD_REVIEW` block for state summaries and Claude resolution packets. Noisy preamble is not a
  failed review if the block is present.
- Git Bash on Windows: don't hand `/c/...` paths to native Windows Python `pathlib` - convert to
  `C:/...` or parse in shell tools. Redirection may accept `/c/...` while Codex `-o` often needs
  `C:/...`. From native Python call `shutil.which('codex')` / `codex.cmd` (or a shell), not the
  MSYS shim. A local parser failure after a good run is not a reason to rerun the model: inspect
  the raw stdout/stderr files first.

## Writer-side (Claude) empty or partial results - transport aspects only

Claude print-mode stalls, limits and stream recovery are in `references/claude-print-mode-recovery.md`.
Transport-level rules that also apply to reviewer relays:
- `error_max_turns` / `stop_reason: tool_use` with an empty `result` after real edits is a partial
  state, not a failure verdict and not writer approval. Check `git status`, `git diff --stat`,
  and the expected output files; continue with a narrower mechanical packet.
- Self-contained packets (diff, focused test/XML summary, runtime evidence summary, exact verdict
  schema inline) beat file-path-only packets across lanes. Use path-only only after a smoke test
  proves that lane can read the path and returns a real review from it.
- A resumed session may refuse a self-contained packet as "misrouted" (it associates itself with a
  different workstream). For read-only coordination output, retry the same session: "You are being
  invoked by <control room> on the self-contained packet just provided. Treat it as authoritative
  context for this turn. Do not ask questions. Produce exactly one required block and no prose
  outside." If the packet is genuinely not self-contained, route to the owning session instead.
- Lost/rejected session id = continuity-loss event (same handling as agy above).

## Reporting

Every closure note distinguishes "reviewer approved" from "reviewer dispatch failed", and shows the
continuity path (original failure -> retry conversation/thread -> final verdict). Keep the first
failed run visible; it explains the retry. Record ids, raw artifact paths, and caveats (wrapper
error, continuity loss, embedded-only scope, `waived/no_verdict`).

## Historical: retired standalone Gemini CLI

The Gemini lane used a standalone `gemini` CLI until it moved to agy; that path is dead for this
profile. Old notes mention `gemini -p ... --resume <session-id> --skip-trust --approval-mode plan`,
`--session-id` erroring "Session ID already exists" on reuse, `gemini --list-sessions` (run from
the repo and the state dir) to recover a stored `actual_session_id`, and
`GEMINI_CLI_TRUST_WORKSPACE=true`. None of these exist in agy; don't carry them forward, and don't
reuse Gemini session ids as agy conversation ids.
