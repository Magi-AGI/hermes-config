# Claude triad control-room pattern

Use when the user wants Claude Code to remain the primary orchestrator on Claude Max/subscription auth, while the agy-backed Gemini lane and Codex CLI remain persistent adversarial reviewers with their own large contexts. Hermes is used as a UI/control room/session tracker, not as the reasoning orchestrator.

## Topology

```text
Hermes UI/profile = control room / relay / transcript manager
Claude Code       = persistent orchestrator + only normal tracked-repo writer
Gemini via agy    = persistent adversarial reviewer, read-only by default (Antigravity CLI)
Codex CLI         = persistent adversarial reviewer, read-only by default
```

The Gemini reviewer lane is still "Gemini" conceptually; as of 2026-07-12 its transport is the Antigravity CLI (`agy`), because the standalone `gemini` CLI path is dead for this profile.

This is different from disposable delegation. Do not spawn fresh Gemini/Codex sessions for each checkpoint unless the user explicitly asks; preserving each reviewer’s long context is the point.

## Runtime decision from the Windows setup session

On the user’s Windows Git Bash environment, `tmux` was missing and package managers (`pacman`, Scoop, Chocolatey) were not available. WSL2 Ubuntu existed. The chosen operating model was:

1. **Do not bolt MSYS2 `tmux.exe` into Git-for-Windows Git Bash** as a default. Mixed MSYS runtimes can be brittle.
2. Use durable CLI session/thread IDs as the identity layer.
3. Use Hermes background PTY process handles only for live control inside one Hermes process.
4. Store workstream state under the active profile, e.g. `profiles/claudetriad/triads/<workstream>/state.json`.
5. Consider WSL Ubuntu + `sudo apt install tmux` only as a deliberate later migration, which would require separate Linux installs/logins/config for Claude, Gemini, Codex, and MCPs.

## Workstream state shape

```json
{
  "workstream": "Hyperon Wiki Meta-Plan",
  "slug": "hyperon-wiki-meta-plan",
  "mode": "manual-relay-initial",
  "repo": {"path_windows": "E:\\GitHub\\Magi-AGI\\hyperon-wiki"},
  "agents": {
    "claude": {
      "role": "orchestrator",
      "write_policy": "only normal tracked repo writer",
      "session_name": "triad-<slug>-claude",
      "planned_session_id": "<uuid>",
      "actual_session_id": null
    },
    "gemini": {
      "role": "persistent adversarial reviewer",
      "transport": "antigravity-agy",
      "write_policy": "read-only-by-default (--mode plan --sandbox); request permission for writes",
      "session_name": "triad-<slug>-gemini",
      "conversation_id": null
    },
    "codex": {
      "role": "persistent adversarial reviewer",
      "write_policy": "read-only-by-default; request permission for writes",
      "session_name": "triad-<slug>-codex",
      "thread_id": null
    }
  },
  "checkpoint_counter": 0,
  "current_status": "initialized; agents not yet seeded"
}
```

Do not store secrets in triad state directories.

## Working smoke-test commands from the session

Use current CLI help before relying on flags. These were known-good on the user’s machine during the 2026-06 setup:

```bash
claude -p 'Reply with exactly OK.' --output-format json --max-turns 1 --name triad-smoke-claude < /dev/null

env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p 'Reply with exactly OK.' \
  --mode plan \
  --sandbox \
  --output-format json \
  --print-timeout 90s

codex exec --skip-git-repo-check -s read-only --json 'Reply with exactly OK.' < /dev/null
```

For Codex 0.141.x, `codex exec` used `-s read-only`; an attempted `--ask-for-approval` flag on `codex exec` was stale/unsupported. Check `codex exec --help` before scripting.

### Gemini lane dispatch via agy (current, verified 2026-07-12 on agy 1.1.1)

The Gemini reviewer lane is dispatched through the Antigravity CLI (`agy`), not the `gemini` CLI. Three rules matter:

1. **Packets go by file path, never stdin.** `agy -p '...' < packet.md` returns `status: ERROR` / "timeout waiting for response". Name the absolute path inside the prompt instead.
2. **`--output-format json` works** even though it is not listed in `agy --help`. Read `conversation_id` and the response text out of that JSON.
3. **Resume with `--conversation <conversation_id>`**, using the ID captured from a previous run's JSON. There is no list-sessions equivalent; if the ID is lost or rejected, run a fresh fully self-embedded packet and record the loss explicitly in the checkpoint.
4. **Inspect `status: ERROR` before discarding the review.** agy can return a complete `TRIAD_REVIEW` block in `response` while JSON `status` is `ERROR` because a sandboxed ShellExecute/tool step was canceled. Treat this as a transport anomaly: save the block, reroute a compact no-command/self-contained packet in the same `--conversation`, and count the reviewer verdict only if the repeated block is complete and source-grounded; otherwise treat it as dispatch failure.

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p "Read this review packet file and return exactly one TRIAD_REVIEW block: C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/checkpoints/NNN-reviewer-packet.md" \
  --mode plan \
  --sandbox \
  --output-format json \
  --print-timeout 120s \
  > logs/NNN-gemini-review.json

# Resume the same reviewer conversation on the next checkpoint:
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation '<conversation_id>' \
  -p "Read this review packet file and return exactly one TRIAD_REVIEW block: <abs-packet-path>" \
  --mode plan --sandbox --output-format json --print-timeout 120s
```

`--mode plan --sandbox` is the read-only reviewer posture. Do **not** add `--dangerously-skip-permissions` to reviewer defaults. Use `--add-dir` to expose packet/state directories outside the workdir; agy has no MCP allowlist, so keep packets self-contained rather than MCP-dependent.

*Historical (dead for this profile): the old Gemini CLI form was `GEMINI_CLI_TRUST_WORKSPACE=true gemini -p '...' --session-id <uuid> --approval-mode plan --skip-trust --allowed-mcp-server-names magi-archive,hyperon-wiki --output-format json`. agy has no `--skip-trust` and no MCP-allowlist equivalent.*

## Checkpoint relay protocol

Claude checkpoint:

```text
TRIAD_CHECKPOINT
status: ready_for_review | needs_user | complete
task: ...
summary: ...
changed_files:
  - ...
commands_run:
  - ...
test_results: ...
known_risks:
  - ...
reviewer_focus:
  - ...
questions_for_reviewers:
  - ...
next_intended_action: ...
END_TRIAD_CHECKPOINT
```

Reviewer response:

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
security_or_safety_risks:
  - ...
recommended_tests:
  - ...
questions_for_claude:
  - ...
permission_requests:
  - ...
END_TRIAD_REVIEW
```

Hermes should relay both reviewer responses back to the persistent Claude session and let Claude resolve disagreements or ask the user when needed.

## Safety policy

- Hermes should avoid direct repo writes in triad mode unless explicitly asked.
- Claude Code may write normal tracked repo files for implementation.
- Gemini and Codex are read-only reviewers by default; they may request temp artifacts, exhaustive scans, or write permission.
- Deployment/admin/high-privilege credentials should be isolated to an admin profile and a fresh session, not silently exposed to everyday triad work.
