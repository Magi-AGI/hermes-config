# Hyperon Wiki MORK Review — Triad Dispatch Lessons

Source: MORK Deep Dive manual-review follow-up, checkpoints 029–030.

## Persistent-session recovery

If a stored reviewer session ID fails, treat it as dispatch recovery, not as a review verdict.

Observed pattern (historical, Gemini CLI era):

- Gemini CLI `--resume <uuid>` could return “Invalid session identifier” when run from the current repo/workdir even though other sessions existed.
- The recovery move was `gemini --list-sessions` from the repo workdir and from the triad/state workspace.

Current Gemini lane (Antigravity `agy`) — the shape of the lesson holds, the commands do not:

- Resume with `agy --conversation <conversation_id>`, using the `conversation_id` from a prior run's JSON output.
- **There is no list-sessions equivalent in agy.** The "list sessions from both workdirs" recovery step is not available.
- If the conversation ID is lost or rejected, run a fallback review with a fully embedded packet and record the failed ID and that the review is not persistent-conversation continuity.
- Pass packets by **file path**, not stdin: piping a packet into agy's stdin times out.

## Codex stdin packet invocation

When running Codex against a triad packet from a state directory or non-repo path, Codex may reject the working directory as untrusted/not a git repo. Prefer running from the actual repo workdir. If the packet and output live in the triad state directory, use absolute `/c/...` packet/output paths and include `--skip-git-repo-check` when appropriate.

Known-good shape:

```bash
STATE='/c/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>'
PACKET="$STATE/checkpoints/<packet>.md"
OUT="$STATE/logs/<codex-review>.result.md"
THREAD='<codex-thread-id>'
codex exec --skip-git-repo-check --sandbox read-only --json -o "$OUT" resume "$THREAD" - < "$PACKET"
```

## Exact packet review loop

For wiki exact-edit packets:

1. Ask Claude for exact old/new strings against saved live raw card bodies.
2. Parse the packet into machine-checkable JSON when possible.
3. Locally preflight old-string uniqueness before reviewer dispatch.
4. Send reviewers the parsed JSON plus scan evidence, not only Claude prose.
5. Apply only after reviewers approve and the live dry-run still passes.

This avoids reviewer ambiguity and makes post-write scans deterministic.