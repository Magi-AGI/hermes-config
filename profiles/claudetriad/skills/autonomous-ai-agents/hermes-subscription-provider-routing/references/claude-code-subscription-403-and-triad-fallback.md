# Claude Code subscription 403 in persistent triad workstreams

Use when a Claude Code lane is expected to use Claude Max / first-party `claude.ai` auth but non-interactive `claude -p ... --output-format json` calls suddenly stop producing real agent output.

## Reliable signal

A Claude Code JSON result can misleadingly include `subtype: "success"` while the actual run failed before inference. Do not key success only on `subtype`.

Treat the turn as blocked when the parsed JSON has any of:

- `is_error: true`
- `terminal_reason: "api_error"`
- `api_error_status: 403`
- `result` text like: `Your organization has disabled Claude subscription access for Claude Code ...`
- zero input/output token usage with a short policy/auth error result

For triad runners, require both:

- process return code `0`, and
- the expected contract marker in `result` (`TRIAD_CHECKPOINT`, `TRIAD_RESOLUTION`, etc.)

If the marker is absent, inspect stdout/stderr/meta artifacts and do not route the output as a valid Claude checkpoint.

## Post-restart recovery checklist

After a crash/restart, assume live process handles and browser harness state may be stale. Before resuming a preserved todo list:

1. Reload any governing skills that were pruned across compression.
2. Check current todos against persisted artifacts/state; completed gates may already be done.
3. Verify key workstream paths and the repo `git status --short`.
4. Smoke-test worker lanes separately: Claude Code, Codex, and `agy`.
5. Recheck MCP health before relying on wiki/archive reads or writes.
6. If browser automation now asks for remote-debugging approval, avoid treating that as a durable tool failure; use terminal/source fetches where practical or ask the user to approve the browser permission.

## Cost-control response

If Claude Code first-party/subscription access is blocked:

- Do **not** silently switch to `ANTHROPIC_API_KEY` or other metered API billing.
- Do **not** let Hermes replace Claude as the author of record in a Claude-led triad unless the user explicitly authorizes a topology change.
- It is safe to continue only mechanical/local-only work that does not require Claude authorship, such as environment rechecks, source fetches, artifact inventory, and state notes.
- Stop before publication, repository writes, or final synthesis and ask the user whether to pause, restore Claude access, or proceed with a clearly marked fallback lane such as Codex + `agy` only.

## Useful command probes

Redact secrets in all output.

```bash
C:/Users/Lake/.local/bin/claude.exe auth status
C:/Users/Lake/.local/bin/claude.exe -p 'Reply with exactly OK.' --output-format json --max-turns 1
```

For a valid non-interactive Claude runner, parse the JSON and check `is_error`, `api_error_status`, and the expected result marker, not just `subtype`.
