# Reviewer Transport: agy / Gemini / Codex CLI Mechanics

Scope: CLI flag syntax and invocation recipes for the `agy` (Antigravity/Gemini) and Codex reviewer CLIs — session/conversation-id persistence and recovery, OAuth-vs-stale-conversation diagnosis, resume/stdin patterns, reviewer freshness and branch-safety/contamination recovery, the "no verdict ≠ approval" discipline, and private-content sanitization for review packets.

## 1. Governing rule: no-verdict outputs are never approval or rejection

Both `agy` and Codex can exit cleanly, or with an ambiguous wrapper status, while producing no substantive review. **The durable rule is not "this tool is broken" — it is: no-verdict outputs never count as approval or rejection**, and there is a reliable recovery pattern for each failure shape (below). Do not harden any single transport hiccup into "agy/Codex cannot do X."

Things that look like a response but are **not** a review verdict:
- `Current Conversation Details`, `conversation://...`, or transcript-path text.
- A clarification-request message.
- Usage/auth/quota/permission boilerplate.
- Structured JSON with `verdict`/`closure_ready` fields present but `null`, while the human-readable text nonetheless carries a real verdict (e.g. `approve_with_notes` / `Blockers: none`) — **check the markdown body, not just the top-level structured fields.**
- A syntactically valid `TRIAD_REVIEW` block that is actually still reviewing the *previous* checkpoint (stale/resumed-thread topic drift — see §3.3).

**Reviewer CLI syntax failures are always `no_verdict_transport`, never `reject`/`approve`.** If Codex or agy exits *before invoking the model* purely due to CLI argument/flag syntax, classify the run as a transport failure and retry the **same packet** with corrected syntax in the persistent lane — check `--help` for the currently-installed CLI rather than guessing from memory or a prior session's remembered flags. The same rule applies to a headless reviewer that returns CLI-level "SUCCESS" with an empty body because an internal tool/command permission was silently auto-denied (§2.4).

## 2. agy (Gemini via Antigravity) CLI

### 2.1 Version-sensitive syntax notes

agy 1.1.22 has **no `agy run` subcommand** — prompts are read only from `-p`/`--print`, `-i`/`--prompt-interactive`, or stdin. Rejected shape and exact error:

```bash
agy run --conversation-id "$AGY_CONVERSATION_ID" ...
# Error: unexpected argument "run".
# Prompts are read only from -p/--print, -i/--prompt-interactive, or stdin, so this argument would have been ignored.
```

Rules of thumb:
- Use `--conversation`, **not** `--conversation-id`.
- Flag name is `-p`/`--print`, not a bare positional prompt argument — a plain positional prompt is silently ignored (agy warns but does not error the same way).
- Use `--mode plan --sandbox` for read-only review lanes.
- Keep packet content on disk and reference the **absolute path** in the prompt text; do not pipe packets into agy over stdin (unlike Codex, where stdin-piping is the recommended pattern — see §3.1).
- There is no `--list-sessions` equivalent for agy — track `conversation_id` yourself from the JSON response (see §2.6).
- Parse JSON output defensively by checking multiple possible response fields (`response`, `result`, `content`, `text`) before concluding there's no verdict.

### 2.2 Flag-ordering gotcha (critical, recurring)

agy's prompt-consuming flags (`--print`, `-p`) greedily consume **the very next token** on the command line as the prompt text — if any other flag follows immediately, that flag itself gets treated as the prompt and the real prompt is silently dropped/ignored. This has been confirmed with two different accidental "prompts": `--conversation` and `--add-dir`, so treat it as a general `agy` CLI behavior, not a one-off.

Broken shapes (observed):
```bash
# Broken #1 — --conversation gets swallowed as the prompt
agy --print --conversation "$CONV" ... "$PROMPT"
# Broken #2 — --add-dir gets swallowed as the prompt
agy -p --add-dir "$BASE" ...
```
Observed stderr for the first case:
```text
Error: --print took "--conversation" as its prompt, so the intended prompt was left as an argument and ignored.
Attach the prompt to the flag (--print='your prompt') and move --conversation elsewhere on the command line.
```

**Fix: always attach the prompt value directly to the flag with `=`**, and put other flags elsewhere on the line:
```bash
agy \
  --conversation "$CONV" \
  --mode plan \
  --sandbox \
  --output-format json \
  --print-timeout 15m \
  --print="$PROMPT" \
  >"$OUT" 2>"$ERR"
```
or equivalently `-p="$PROMPT"` / `-p "$SELF_CONTAINED_PROMPT"` placed as the last token.

Handling rule when this bug is hit mid-review:
1. Classify it as a transport failure / no verdict, NOT a reviewer decision.
2. Do not count the empty JSON/output as approval or rejection.
3. Retry the same packet in the same conversation with the prompt properly attached (`--print="$PROMPT"`).
4. Validate the returned JSON and extract the markdown `TRIAD_REVIEW` block — structured top-level verdict fields can be `null` even when the markdown body carries a real verdict.

### 2.3 Known-good invocation shapes

Persistent-conversation pattern:
```bash
agy \
  --conversation "$AGY_CONVERSATION_ID" \
  --mode plan \
  --sandbox \
  --output-format json \
  --print-timeout 10m \
  -p="Read the packet at $PACKET and return exactly the requested TRIAD_REVIEW block." \
  > "$OUT" 2> "$ERR"
```

Additional confirmed shape (LedgeTCG CP007r2 lane):
```bash
agy --conversation "$CONV" --mode plan --sandbox -p="$PROMPT"
```

Self-embedded fallback shape (see §2.5 for when/why to use this):
```bash
agy --sandbox --mode plan --disable-slash-commands --output-format json --print-timeout 4m -p "<self-contained reviewer prompt plus packet text>"
```
Notes on this shape:
- `--disable-slash-commands` can make `--mode plan` advisory-only in this posture — keep the plan/read-only requirement stated explicitly in the prompt text itself, don't rely on the flag alone.
- `--output-format json` returns the useful review body in the JSON `response` field (which itself may contain a nested JSON blob — parse outer JSON, then inner `response`).
- Keep packet text compact enough for the platform's command-line length limit. If too large, split into smaller review packets, or configure an explicit allow-rule for reading the packet file — do NOT fall back to piping via stdin if the lane's requirement is no-stdin.
- Preserve normal triad boundaries throughout: reviewer stays read-only; Claude remains the sole writer; live dials/deploys still need exact owner approval.

Fuller self-embedded invocation (with credential hygiene and a Windows workaround):
```bash
unset GOOGLE_API_KEY GEMINI_API_KEY GOOGLE_GENAI_API_KEY
agy --conversation <conversation_id> --mode plan --sandbox \
  --output-format json --print-timeout 10m -p "$SELF_CONTAINED_PROMPT"
```
Also acceptable when using `env` inline rather than `unset`:
```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation '<agy-conversation-id>' \
  -p "Review this packet file and stay read-only. Return exactly one TRIAD_REVIEW block: $PWD/checkpoints/NNN-reviewer-packet.md" \
  --mode plan --sandbox --output-format json --print-timeout 120s \
  --add-dir '<triad-state-dir>' \
  > logs/NNN-gemini-review.json
```
- Unsetting `GOOGLE_API_KEY`/`GEMINI_API_KEY`/`GOOGLE_GENAI_API_KEY` forces OAuth/subscription-based routing rather than pay-per-token API routing — confirmed necessary during a CP050 agy migration.
- On Windows/Git Bash, a large `-p` prompt can hit shell-quoting problems or the `CreateProcess` argv length limit (`WinError 206`, see §2.9). A short Python wrapper that resolves the native `agy.exe` path (via `shutil.which('agy')`) and passes `argv` directly can be safer than shell quoting for a large prompt.
- Extract `TRIAD_REVIEW ... END_TRIAD_REVIEW` from the JSON `response`, save it as the reviewer `.md` artifact, and keep the raw JSON alongside it.
- The reviewer may emit capacity/retry warnings but still produce valid JSON — extract `.response` from the JSON log into the checkpoint markdown.
- Do not use `--dangerously-skip-permissions` as the default fix for reviewer file-read trouble; it weakens the read-only reviewer posture and may still fail semantically. Embedding the source bundle is the safe fallback. If a permission bypass is genuinely needed, box it externally: only combine `--dangerously-skip-permissions` with `--sandbox`, a wall-clock timeout, and a prompt that explicitly forbids host/AWS/network/service/DB/secret actions. A timed-out bypass run with empty stdout/stderr is still not approval.

Historical/dead (kept only for rollback context): the old standalone Gemini CLI form (`gemini -p ... --resume '<gemini-session-id>' --skip-trust --approval-mode plan ...`) — this transport was replaced by agy (see §2.8).

### 2.4 "SUCCESS but empty" and status/content mismatches are not verdicts

`agy` can exit 0 / report `status: SUCCESS` with an **empty `response`** field when headless (non-interactive) mode auto-denies a file-read or command permission it would normally prompt for interactively. Stderr may say a `command(<target>)` permission allow-rule is needed. This is **not** a review verdict — record it as `blocked_no_verdict` / dispatch failure.

Conversely, `agy` can return JSON with `status: "ERROR"` while the `response` field still contains a complete, well-formed `TRIAD_REVIEW` block. This is also a transport anomaly, not automatic approval or rejection: extract and save the block, check whether it's source-grounded (not built on a claimed-but-failed tool call), then either retry in the same `--conversation`, mark it transport-caveated in the closure report, or ask the user for an explicit waiver. **Never let wrapper/status fields override a complete, on-topic review body — and never let a complete body override a wrapper that shows real errors without independent verification.**

Recovery template for the "SUCCESS but literally no content" class (CLI status says `SUCCESS`/exits 0, but response/final text is empty, and/or stderr indicates a silently auto-denied permission; output lacks the `TRIAD_REVIEW`/`END_TRIAD_REVIEW` envelope or is only usage/auth/quota/permission boilerplate):
1. Preserve the failed run's raw JSON/stderr/meta artifact.
2. Record the reviewer's `conversation_id`/session ID if one was returned.
3. Retry **once**, in the *same* reviewer conversation, with a short corrective prompt that:
   - explicitly says "Do not use tools, commands, shell, or file reads";
   - states the packet was already provided in prior context;
   - asks for exactly one `TRIAD_REVIEW` block;
   - instructs that if review is impossible from loaded context, return `verdict: blocked` and explain why.
4. If the retry succeeds, record it as a recovered review and preserve the continuity id in the closure notes.
5. If it still fails, report `no_verdict` and either retry later, use a fresh lane with continuity loss explicitly disclosed, or ask the user whether to waive that lane.

Reporting requirement: distinguish "reviewer approved" from "reviewer dispatch failed" in every closure note; always include the continuity path (original failure → retry conversation/session → final verdict) — don't hide the first failed run, since it explains why a retry happened.

### 2.5 Self-contained embedded-prompt fallback recovery pattern

Agy review routing is a **prompt/permission transport problem**, not a reason to abandon the Gemini/agy lane. The reliable fallback is to change the review packet's transport (embed the text) rather than declaring the reviewer broken.

Recovery pattern:
1. Keep the original file-based review packet as the authoritative source (do not discard it).
2. Build a compact, self-contained fallback prompt that embeds:
   - the exact boundary-critical/safety-critical excerpts under review (line-numbered when useful);
   - mechanical validation facts / hashes / static-audit results from the authoritative artifact;
   - any Claude correction/result snippets that govern the review;
   - the closure criteria / exact `TRIAD_REVIEW` schema the reviewer must confirm or reject;
   - an explicit "Do not use tools; all needed source text is embedded below" / no-stdin instruction.
3. Run agy in a fresh or resumed self-contained lane, and explicitly record the continuity-loss caveat if a new conversation had to be started.
4. If the fallback review returns `approve` / `approve_with_notes` with no blockers, treat that as a valid closure review **only for the embedded material plus the stated validation facts** — not as blanket approval of anything not embedded.
5. If the fallback still produces no substantive response, stop and surface the missing review or ask the user for a waiver; do not silently proceed.

See §2.3 for the known-good fallback command shapes and §2.9 for the Windows argv workaround.

Verification checklist for any agy reviewer call:
- Save stdout and stderr separately.
- Parse the outer JSON, then the inner `response` JSON.
- Require non-empty `response`, `verdict`, `closure_ready`, and blocker fields before treating it as a real verdict.
- Preserve `conversation_id` when available, but do not treat a fresh no-tool fallback conversation as continuity-preserving unless the prior conversation was genuinely unusable.
- Record direct-route failures separately from the fallback verdict so later readers understand why the fallback path was used.

### 2.6 Conversation/session-id persistence

- Pass the prior JSON `conversation_id` back in with `--conversation <conversation_id>` (or `AGY_CONVERSATION` env var) to resume the same reviewer lane across checkpoints.
- There is **no `--list-sessions` equivalent** for agy. If the conversation ID is lost or rejected, run a fresh, fully self-contained packet and explicitly record that continuity was lost — do not silently substitute.
- Do not overwrite a persistent Gemini/agy lane's established `conversation_id` with an incidental smoke-test or new-conversation ID; resume the established one whenever possible.
- Never reuse an old standalone-Gemini-CLI `session_id` as an agy `conversation_id` — they are not compatible/equivalent identifiers.
- Reuse the existing Gemini/agy `conversation_id` for reviewer lanes rather than starting fresh sessions, even when relaying a "preliminary" (lead-blocked) review — this preserves adversarial/architectural context across checkpoints. The same principle applies to the Codex thread ID (§3.1).

### 2.7 OAuth-account vs stale-conversation diagnosis

A quota-looking agy failure (empty response / apparent quota error on a *preserved* conversation) can be scoped to a **stale or overused `conversation_id`**, not the active OAuth account. Do not immediately waive the Gemini/agy lane or assume Hermes is signed into the wrong account.

Recovery pattern:
1. **Verify the active account without exposing secrets** — use agy status/TUI/account surfaces or a tiny non-sensitive smoke prompt. Never print tokens or config file contents.
2. **Beware transient startup text**: the agy TUI can briefly print `not signed in` before OAuth refresh/account display completes. A watch-pattern hit on that early line is not final evidence — read the later header/log before concluding anything.
3. **Run a fresh smoke test** if safe. If the same shell can start a brand-new agy conversation under the intended account, the account itself is confirmed usable.
4. **Classify the old conversation**: if the preserved `conversation_id` still returns empty/quota-looking output while a fresh conversation works fine, treat the *old conversation* as rejected/lost for this checkpoint — not as a reviewer verdict, and not as evidence of an account-wide quota block.
5. **Rerun the review with a self-contained packet** under the verified OAuth account in a fresh conversation; record the continuity loss; save the new `conversation_id`; route the resulting `TRIAD_REVIEW` through the normal closure path.
6. **Only waive the lane** when no review block exists and no working fresh lane is available, or when the user explicitly waives it. Label waived lanes `no_verdict`, never `approved`.

State to record on this recovery: old rejected `conversation_id` + raw error/log path; verified OAuth account identity (email only, never credentials); fresh smoke-test result; replacement `conversation_id`; whether continuity was preserved or lost; final verdict from the replacement lane.

### 2.8 Migrating from retired standalone Gemini CLI to Antigravity agy

The Gemini reviewer lane migrated from a standalone `gemini` CLI to Antigravity `agy`. If a review is discovered to have been routed through the **retired standalone Gemini CLI** after the claudetriad Gemini lane had already moved to `agy`, the backend/transport correction is controlling — treat any existing review produced by the old standalone `gemini` CLI as **historical/superseded**, not current closure evidence, once agy is available.

Recovery pattern:
1. Keep the old review artifact but label it historical/superseded for the current checkpoint.
2. Rerun the Gemini-equivalent lane through Antigravity `agy`:
   - Worker/template: `antigravity-agy-worker.sh`; if not on PATH, use the profile template path under `skills/autonomous-ai-agents/hermes-subscription-provider-routing/templates/antigravity-agy-worker.sh` rather than falling back to the retired Gemini CLI.
   - Read-only posture: `--mode plan --sandbox`.
   - Packet passing: an explicit absolute packet file path named in the prompt — not stdin. Do not pipe packet text into agy's stdin for new reviewer dispatch.
   - Workspace: add packet/state directories via `--add-dir` (or the equivalent worker env var) when they're outside the repo.
   - Persistence: pass the prior JSON `conversation_id` with `--conversation <conversation_id>` / `AGY_CONVERSATION`. No old Gemini `session_id` should ever be reused as an agy conversation id.
   - Credentials: unset `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` so the lane uses the subscription/OAuth path rather than a metered API key.
3. Save both the raw JSON and the extracted review block.
4. Record the JSON `conversation_id` in workstream state; resume future Gemini-lane reviews with `--conversation <conversation_id>`.
5. Update downstream packets/handoffs that cite reviewer status so they point at the agy-based review, not the retired-CLI one.
6. If an external handoff (e.g. Claude Design/DesignSync upload) was already made citing the old review, prefer a new non-colliding filename/prefix over silently overwriting, unless the user explicitly authorizes overwrite (see §4.3 for the general non-overwrite handoff pattern).

Worked example (LedgeBoardGame CP050): ran an agy smoke test to capture `conversation_id` → reran the CP050 source-review packet through agy with an explicit absolute packet path → saved `cp050-agy-gemini-source-review.md` plus raw JSON → marked the earlier CLI review historical/superseded → updated `state.json` with the agy conversation ID → replaced the handoff's `gemini-source-review.md` → uploaded a new DesignSync prefix ending in `-agy/` rather than overwriting the old prefix. (This is the most product-specific example in this file — the generalizable rule is the migration procedure above, not the LedgeBoardGame/DesignSync proper nouns.)

### 2.9 Windows argv-length limits

Long `-p` prompts can exceed the Windows `CreateProcess` argv length limit (`WinError 206`). Prefer file-path prompts, or compact self-contained closure summaries, for agy on Windows. For a closure-review re-send specifically, resend only the prior blockers, the exact revised clauses, closure questions, and the verdict schema — not the entire original packet. See §2.3 for the Python-wrapper workaround (resolve `agy.exe` via `shutil.which('agy')` and pass `argv` directly instead of shell-quoting a large `-p` string).

## 3. Codex CLI

### 3.1 Resume syntax (version-sensitive; check `--help` before trusting old flags)

Global/sandbox options go **before** the subcommand args for `codex exec resume`, not mixed in with the session id/prompt. Confirmed rejected shape:

```bash
codex exec resume "$CODEX_THREAD_ID" -s read-only --json -o "$FINAL" "$PROMPT"
# error: unexpected argument '-s' found
# Usage: codex exec resume [OPTIONS] [SESSION_ID] [PROMPT]
```

Known-good shapes (Codex CLI 0.149 / 0.149.0):

```bash
# Prompt from a file via stdin, "-" as prompt marker:
codex exec resume --json -o "$OUT_MD" "$THREAD_ID" - < "$PACKET_MD" > "$EVENTS_JSONL" 2> "$STDERR_TXT"

# Prompt as literal string, read-only sandbox + no-prompt approval policy:
codex exec resume \
  -c 'sandbox_mode="read-only"' \
  -c 'approval_policy="never"' \
  -o "$OUT" \
  "$CODEX_SESSION_ID" \
  "$PROMPT"

# Alternate accepted form (note JSON-string quoting of the -c value):
codex exec resume \
  -c sandbox_mode='"read-only"' \
  --json \
  -o "$FINAL" \
  "$CODEX_THREAD_ID" \
  "$PROMPT" > "$JSONL" 2> "$ERR"
```

Also observed elsewhere as a durable pattern for adversarial read-only Codex review (note the `-s`/`--sandbox` flag here precedes the `resume` subcommand itself, i.e. is a global option to `codex exec`, not an argument to `resume` — a different placement than the rejected shape above; if a currently-installed build rejects it, fall back to the `-c 'sandbox_mode=...'` form and check `--help`):
```bash
codex exec -s read-only --json -o <review.md> resume <thread-id> <prompt>
```
with the repo passed as `-C` and the checkpoint directory exposed via `--add-dir`.

Stdin-packet variant with explicit final-output and JSONL log paths:
```bash
codex exec --sandbox read-only --json -o checkpoints/NNN-codex-review.md \
  resume '<codex-thread-id>' - < checkpoints/NNN-reviewer-packet.md \
  > logs/NNN-codex-review.jsonl
```

Rules of thumb:
- `resume` is a subcommand under `codex exec`; it accepts a **narrower** option set than top-level `codex exec` — flags valid on a fresh one-shot call may be rejected on `resume`.
- `--json` and `-o`/`--output-last-message` go **after** `resume` but **before** `SESSION_ID`/`THREAD_ID`.
- The literal `-` prompt argument reads the prompt from stdin — use this for large/packet-file prompts instead of trying to inline them.
- Preserve **both** the `-o` final-message file and the full JSONL event stream; if the output-file plumbing changes or truncates, the final `agent_message` can be recovered from the JSONL `item.completed`/`turn.completed` event.
- Run from the actual repo working directory when reviewing repo diffs; use absolute paths for packet/output artifacts that live outside the repo.
- If an installed Codex build rejects a documented shape, run `codex exec resume --help` and adapt rather than blindly retrying the same failed invocation.
- The `review.md` output-last-message file is the primary artifact. Only count the review once it contains the expected sentinel/header (e.g. `TRIAD_REVIEW`).
- The JSONL stdout stream is useful for audit — it can show Codex actually reading the exact prompt/revised-packet files it was pointed at.
- Keep Codex strictly read-only; its findings route back to Claude/the writer. A reviewer verdict never self-authorizes repo edits.

### 3.2 Wrapper stays alive after a complete review — artifact-first harvest

When persistent reviewer wrappers (Codex or agy background processes) write explicit output artifacts, **the artifact contract is the source of truth for review closure — not the process handle**. This has happened at least twice with Codex: a background wrapper appeared live/stale after its rc/out/stderr artifacts already showed a complete `TRIAD_REVIEW`; the correct move was to harvest the artifact, then stop the stale process.

Symptom detail (Codex specifically): the `-o`/`--output-last-message` file contains a complete `TRIAD_REVIEW ... END_TRIAD_REVIEW` block, and/or the JSONL stream has a final `agent_message` plus a `turn.completed`/`item.completed` event — but the surrounding Hermes background-PTY process wrapper does not exit promptly, often because an MCP/stdio subprocess is still attached (Windows/Git Bash PTY nuance).

Use artifact-first harvest only when ALL of the following hold:
1. The reviewer rc artifact exists and records the expected command return code.
2. The final review artifact exists and contains the expected sentinel/delimiter (`TRIAD_REVIEW`, `END_TRIAD_REVIEW`, or the checkpoint's declared equivalent).
3. Stderr is empty, or already classified as wrapper noise rather than a substantive blocker.
4. The verdict is parsed from the final artifact and recorded in triad state.
5. The stale wrapper process is stopped after harvest so it doesn't pollute later process lists.

Safe handling sequence:
1. Read the `-o` output file first.
2. If missing/incomplete, parse the JSONL for the latest complete `agent_message` containing `TRIAD_REVIEW`.
3. Verify the block has a matching `END_TRIAD_REVIEW` and a usable verdict.
4. Save/count that review, with a transport-anomaly note.
5. Give the wrapper one short additional wait to exit on its own.
6. If it remains running with no new output, kill **only** the stuck wrapper process — after the complete review is already captured, never before.

If any artifact is missing/incomplete, keep monitoring or mark dispatch failure. Do not count a quota-message wrapper, a partial transcript, or a nonzero rc as approval just because *some* review text exists. This is a different failure class from quota/no-output failures: if there is **no** complete review block in either artifact, record `no_verdict` and reroute/retry — do not count a stuck-but-silent wrapper as anything.

This complements — but does not replace — the rule to keep the same Codex/Gemini conversation IDs across checkpoints unless the stored session is lost/rejected (§2.6).

### 3.3 Resumed-thread freshness / stale-topic detection

A persistent reviewer thread (e.g. Codex resumed via `codex exec resume`) can emit a *syntactically valid* `TRIAD_REVIEW` block that is actually still talking about the **previous** checkpoint, not the one just submitted. Treat this as invalid/stale — not as `approve_with_notes` — even though the envelope parses cleanly.

Recovery: keep the **same thread ID** (don't spin up a fresh session — that loses adversarial continuity) and send a correction prompt in this shape:

```text
Your previous output for <checkpoint> was INVALID/stale: it reviewed <old topic>, not <current topic>.
Please correct now in the SAME persistent Codex lane.
Review ONLY these packet paths:
- <current packet>
- <sanitized evidence>

Out of scope:
- <old topic/artifacts>

Safety:
- read-only review only;
- no mutations;
- do not quote raw prose; use names/counts/metrics/paraphrase only.

Return exactly one TRIAD_REVIEW block ...
```

Only fall back to a fresh reviewer session if the stored thread is lost/rejected by the CLI, or the user explicitly asks for a fresh one — and disclose the continuity loss when you do.

## 4. Cross-reviewer discipline (agy + Codex + any reviewer CLI)

### 4.1 Private/sensitive-content sanitization rule for review packets

For any review lane touching private or sensitive raw content (e.g. wiki card bodies, personal data, restricted docs): raw source bodies may be stored and inspected in **local/private** artifacts, and reviewer prompts may allow the author/reviewer to inspect those local artifacts directly — but every **packet and final report that gets relayed** (to the user, to other agents, to logs meant for wider visibility) must use card/file names, counts, hashes, similarity metrics, and high-level paraphrase only. Explicitly forbid quoting raw prose, headings, body lines, or long substrings in anything that leaves the private-artifact boundary.

Also: weak lexical signals (e.g. a raw substring count of words like "source", "merge", "rationale") can just be topical vocabulary rather than real evidence of packet-content leakage or risk — don't treat them as calibrated discriminators. Separate genuine packet-content evidence from these weak lexical indicators before reporting risk level or recommending action.

### 4.2 Superseding a stale/historical reviewer artifact without breaking the audit trail

When a reviewer-lane transport changes mid-checkpoint (e.g. `gemini` CLI → `agy`, §2.8) and a downstream handoff artifact was already published from the old review:
1. Do not overwrite the old published artifact/prefix.
2. Publish the corrected review bundle under a **new, non-colliding prefix** (e.g. append `-agy/` to the old prefix name).
3. Record the old prefix explicitly as untouched/historical, and the new prefix as the one to hand to the downstream consumer.
4. Preserve verification artifacts for the handoff: the raw JSON result (including `conversation_id`/`status`), the extracted review markdown, and the upload result showing exact file count with no extras and `deletes: []`.
5. State plainly in the closure note which review superseded which — don't just quietly swap prefixes.

### 4.3 Reviewer branch-safety: "read-only" CLI tooling can still mutate the live checkout

A reviewer lane configured/prompted as read-only can still mutate the actual working branch if its underlying CLI/tooling has broader local git permissions than the prompt implies, or if it follows stale session/context state. Confirmed real incident: a Codex reviewer run against the live repo cherry-picked an unrelated parked commit onto the active checkpoint branch, despite being asked for read-only review. **Treat any reviewer-reported (or externally-noticed) branch contamination as a real blocker until independently rechecked** — never dismiss it just because the reviewer "should have been read-only."

Safe review pattern:
1. Before every reviewer dispatch, record fresh branch status: branch name + HEAD, the `origin/main..HEAD` commit list, tracked-diff name-status, and any known untracked-noise exceptions.
2. If any reviewer reports contamination (or you notice suspicious branch state), immediately run an independent git recheck before accepting or dismissing the report.
3. If contamination is confirmed:
   - save the intended working-tree diff for the scoped files;
   - create a backup branch at the contaminated HEAD (don't lose the accidental commit — just don't ship it);
   - reset/recreate the active branch from the intended base;
   - reapply only the intended diff;
   - prove `origin/main..HEAD` is empty again and the tracked diff is scoped to what was intended.
4. Do **not** rerun that same reviewer against the live checkout again. Instead use an isolated local clone or worktree: clone from the intended base, apply the same patch as an uncommitted diff, give the reviewer the identical packet/artifacts, and verify both the sandbox and the live repo's status after the run.
5. Before commit/PR, repeat the branch-cleanliness gate — do not rely on an earlier "clean" proof from before the reviewer ran.

Reporting: keep source findings separate from transport/state-contamination findings — a reviewer can be technically wrong about the implementation and simultaneously right (or wrong) about git state; verify both independently. Do not stage untracked reference/import directories while recovering a contaminated branch.

### 4.4 Reviewer closure-loop rule (multi-reviewer disagreement)

When one reviewer returns `changes_required` and another approves with notes:
1. Relay both full reviews to Claude/the writer.
2. Have Claude produce a revised packet that explicitly disposes of each blocker.
3. Send a focused closure prompt to both reviewers (not the whole original packet).
4. Only mark the planning/closure gate closed once the closure reviews report no blocking issues.
5. If both reviewers flag an approval-phrase contradiction, have Claude issue a final addendum before presenting the approval phrase to the user.

### 4.5 Path-handling and reviewer-output parsing gotchas

- **Windows/Git Bash path bug**: when post-processing CLI JSON logs from Git Bash on Windows, avoid passing `/c/...`-style paths into a Python `pathlib` running as native Windows Python — convert to `C:/...` first, or keep parsing entirely in shell tools. A successful agent run can be followed by a local parser failure purely from mixed path styles; inspect raw/stdout/stderr files before retrying the model call itself.
- **Reviewer preamble vs. verdict extraction**: Gemini/Codex may emit thinking/prose before the requested `TRIAD_REVIEW` block. Preserve raw logs, but for state summaries and Claude resolution packets, extract the actual `TRIAD_REVIEW` block and ignore preamble/thought text. A noisy preamble is not a failed review if the verdict block is present.
