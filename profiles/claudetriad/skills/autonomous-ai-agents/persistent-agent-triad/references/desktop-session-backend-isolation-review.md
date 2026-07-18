# Desktop session backend isolation triad review pattern

Session-derived reference for using the Claude/Gemini/Codex triad on a Hermes architecture plan before implementation.

## When to use

Use this pattern when a Hermes architecture plan affects Desktop/gateway/backend process behavior, concurrency, isolation, credentials, MCP servers, or recovery semantics. Treat the triad as a design gate, not an implementation launcher.

## Working operating mode from the session

- `tmux` was not available on the Windows Git Bash host, so the workflow used durable CLI/session IDs and one-shot/headless commands rather than persistent panes.
- Create workstream state under the active profile, e.g.:

```text
C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/
  state.json
  README.md
  checkpoints/
  logs/
```

- Record actual IDs after each reviewer run:
  - Claude Code: parse `session_id` from JSON output.
  - Gemini lane (Antigravity `agy`): parse `conversation_id` from JSON output. (Historical Gemini CLI: parsed `session_id`.)
  - Codex CLI: parse `thread_id` from JSONL events.
- Keep the review read-only until the triad and user have resolved design decisions.

## Packet sequence that worked

1. **Claude checkpoint packet**
   - Include the plan under review, user goal, branch/repo path, and explicit `READ-ONLY PLANNING REVIEW` instruction.
   - Ask Claude for exactly one `TRIAD_CHECKPOINT` block.
   - Use Claude Code print mode with read-only tools, e.g. `claude -p --output-format json --max-turns 4 --allowedTools Read ...`.

2. **Reviewer packet**
   - Include Claude's checkpoint plus the original plan.
   - Ask the Gemini lane and Codex independently for exactly one `TRIAD_REVIEW` block.
   - Gemini lane known-good shape (Antigravity `agy`; packet passed by file path, since agy stdin times out):

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p "Read this review packet file and return exactly one TRIAD_REVIEW block: $PWD/packet.md" \
  --mode plan --sandbox --output-format json --print-timeout 120s > logs/gemini.json
```

   - Historical (dead) Gemini CLI shape this replaced:

```bash
# Historical dead Gemini CLI: cat packet.md | GEMINI_CLI_TRUST_WORKSPACE=true gemini -p '<review prompt>' \
#   --session-id <uuid> --approval-mode plan --skip-trust --output-format json > logs/gemini.json
```

   - Codex known-good shape:

```bash
codex exec --sandbox read-only --json -o checkpoints/codex-review.md - < packet.md > logs/codex.jsonl
```

3. **Claude resolution packet**
   - Include the prior Claude checkpoint and both reviewer outputs.
   - Resume the same Claude Code session when possible: `claude -p --resume <session_id> ...`.
   - Ask for exactly one `TRIAD_RESOLUTION` block with addressed/disagreed/needs_user_decision/revised_sequence fields.

4. **State and plan update**
   - Update `state.json` with `current_status`, actual session/thread IDs, and `decisions_needed`.
   - Append a concise triad addendum to the plan if the review changes implementation readiness.
   - Do not implement if Gemini/Codex return `blocked` or `changes_required` and Claude returns `needs_user_decision`; instead surface the decisions to the user.

## Design lessons from the backend-isolation review

For Hermes Desktop same-profile session isolation, the reviewers converged on these blockers before implementation:

- Backend identity must be a first-class descriptor: `{scope, profile, sessionId}`. Bare profile strings are unsafe once session backends exist.
- Primary-profile session isolation must not alias the primary `startHermes()` backend path.
- Registry/reaper logic must fail closed. Process killing requires a Desktop-owned row, verified process start time, install-root match, and Desktop-spawned marker/signature. Missing proof means do not kill.
- Spawn storms are an architecture concern: add a bounded spawn queue and explicit `queued | starting | ready | unresponsive | failed` states.
- Full backend-per-session multiplies stdio MCP servers. Decide MCP strategy before Phase 2: recommended MVP is MCP disabled/stateless allowlist-only in isolated session backends, with full MCP kept on the profile/primary backend.
- Same-profile OAuth refresh across multiple backend processes needs an explicit contract. Recommended: single refresh-owner via primary/profile backend; session backends read/retry instead of racing refresh-token rotation.
- SQLite/FTS multi-process writes are a GO/NO-GO spike, not an assumption. Stress 10 and 16 same-profile writer processes, simultaneous schema init, FTS correctness, checkpoint contention, and p95/p99 write latency.
- For MVP, prefer isolated backends for pop-outs/secondary windows only; keep the primary window on the profile backend unless the user explicitly chooses otherwise.

## User decision gate template

Before revising/implementing the plan, ask the user to choose or accept defaults for:

1. MCP strategy for isolated session backends:
   - A. MCP disabled/stateless allowlist only (recommended MVP)
   - B. duplicate all MCP servers per session (not recommended)
   - C. proxy MCP through profile backend / worker IPC architecture
2. OAuth refresh contract:
   - A. single refresh-owner via primary/profile backend (recommended)
   - B. cross-process file lock + re-read
3. Isolation scope:
   - A. pop-outs/secondary windows only for MVP (recommended)
   - B. primary window can also isolate
4. Concurrency target:
   - A. stress to 16, ship conservative default cap 4–6 (recommended)
   - B. target exactly 10
   - C. custom ceiling/cap
