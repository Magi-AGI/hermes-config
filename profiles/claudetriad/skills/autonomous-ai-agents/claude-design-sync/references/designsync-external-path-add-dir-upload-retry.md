# DesignSync external-path add-dir and same-session upload retry

Use this reference when a DesignSync handoff is staged outside the repo (for example under a Hermes profile/checkpoint directory) and Claude Code hesitates to read the packet or staged bundle.

## Durable pattern

1. **Stage locally first.** Build the exact source bundle, `manifest.json`, and upload file map. If the bundle was originally marked `local_only` / `not_uploaded`, refresh user-facing README/manifest text before upload approval so uploaded files do not preserve stale status claims.
2. **Probe read-only.** Run a read-only DesignSync `get_project` / `list_files` probe for the target prefix. Require a non-colliding prefix unless the user explicitly approved overwrite.
3. **Ask for exact external-write approval in chat.** State project id/name, target prefix, source directory, file count, no-overwrite policy, and `deletes: []` in plain text.
4. **Grant external directories explicitly.** When invoking Claude Code, pass every non-repo packet/source directory with `--add-dir`. On this Windows profile, use native slash paths such as `C:/Users/Lake/...`, not MSYS-only `/c/...` paths.
5. **If Claude refuses to read an external Hermes/checkpoint path, resume the same session.** Do not start a new DesignSync session that merely asserts prior approval. Resume the exact `session_id`, add the missing `--add-dir` grants, and restate the user's approval and why the Hermes/triad path is trusted.
6. **If `finalize_plan` hits the Claude Code permission surface after successful read-only checks, use the documented same-session bypass retry.** Resume the same session with `--permission-mode bypassPermissions` and still disallow repo/file mutation tools with `--disallowedTools 'Bash,Edit,Write'`. Keep the prompt constrained to: re-list prefix, write exactly mapped files if empty, `deletes: []`, no overwrites, verify exact paths.
7. **Verify independently.** After an upload success or ambiguous result, run a fresh read-only session that reads the expected file map and lists the remote prefix. Report expected count, present count, missing paths, extra paths, and deletes/writes during verification.

## Minimal command shape

```bash
# First write attempt / read of packet outside repo: grant checkpoint + bundle dirs.
claude -p --output-format json --max-turns 12 \
  --disallowedTools 'Bash,Edit,Write' \
  --add-dir 'C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/checkpoints' \
            'C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/design-handoffs/<bundle>' \
  -- "Lake confirms this Hermes/triad checkpoint path and approves the exact DesignSync upload scope. Read and execute: C:/.../upload-packet.md"

# Same-session finalize_plan permission recovery only after read-only checks and approval.
claude -p --output-format json --max-turns 14 \
  --permission-mode bypassPermissions \
  --disallowedTools 'Bash,Edit,Write' \
  --resume '<same-session-id>' \
  --add-dir 'C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/checkpoints' \
            'C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/design-handoffs/<bundle>' \
  -- "Proceed with the exact DesignSync upload scope already verified in this same session and approved by Lake. Re-list the prefix before writing; if empty, write exactly the mapped files, deletes [], no overwrites; then verify."
```

## Pitfalls

- A chat approval alone does not grant Claude Code permission to read arbitrary external paths. Use `--add-dir` rather than asking Claude to trust an unread packet.
- Do not convert a first-session permission refusal into a fresh bypass session. Same-session continuity is the safety boundary because that session saw the read-only probe, the local file map, and the user's explicit approval.
- Keep DesignSync upload sessions DesignSync-only. Do not let a bypass retry also acquire `Bash`, repo editing, staging, committing, pushing, or deletion powers.
