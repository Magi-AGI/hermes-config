# Subscription-backed CLI workers

Read this when creating, verifying or debugging the local worker scripts that let Hermes use Claude
Max and the Google/Gemini `agy` OAuth lane without metered API keys, or when a worker suddenly stops
producing real output. Reviewer-lane transport (packet shapes, argv limits, empty or `ERROR`
responses, conversation recovery) belongs to `persistent-agent-triad`.

## Worker rules

- Each worker unsets the metered keys for its provider before invoking the CLI:
  - Claude: `ANTHROPIC_API_KEY`, `ANTHROPIC_TOKEN`, `CLAUDE_CODE_OAUTH_TOKEN`;
  - agy: `GOOGLE_API_KEY`, `GEMINI_API_KEY`, `GOOGLE_GENAI_API_KEY` (keep `ANTIGRAVITY_TOKEN` and keyring
    OAuth).
- Bounded, parseable runs: Claude `-p` with `--max-turns` and `--output-format json`; agy
  `--output-format json` with `--print-timeout`.
- agy's read-only posture is `--mode plan --sandbox`, an explicit workdir, and `--add-dir` for extra
  paths. Never put `--dangerously-skip-permissions` in defaults.
- Pass long agy input as a file path in a short prompt; don't pipe packets to agy's stdin (timed out
  in 2026-07). The agy worker writes stdin to a temp file and passes the path.
- Workers are external agents with their own tools and permissions. Verify important diffs and tests
  yourself afterwards.
- Installed copies live under the profile, e.g.
  `C:/Users/<user>/AppData/Local/hermes/scripts/workers/`. Templates: `templates/claude-max-worker.sh`,
  `templates/antigravity-agy-worker.sh` (current), `templates/gemini-ultra-worker.sh` (retired Gemini
  CLI, kept only for rollback and reading old notes).

## Smoke tests (each must return real `OK`)

```bash
/c/Users/<user>/AppData/Local/hermes/scripts/workers/claude-max-worker.sh /c/Users/<user> 'Reply with exactly OK.' | \
  python -c "import sys,json; print(json.load(sys.stdin).get('result'))"

C:/Users/<user>/AppData/Local/hermes/scripts/workers/antigravity-agy-worker.sh C:/Users/<user> 'Reply with exactly OK.'
# JSON with status SUCCESS and response OK

env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p 'Reply with exactly OK.' --mode plan --sandbox --output-format json --print-timeout 90s

claude -p 'Reply with exactly OK.' --output-format json --max-turns 1 < /dev/null
codex exec --skip-git-repo-check -s read-only --json 'Reply with exactly OK.' < /dev/null
```

Check `codex exec --help` before scripting: in Codex 0.141.x `exec` took `-s read-only`, and
`--ask-for-approval` was not accepted there (observed 2026-06).

## Claude Code subscription blocked (403)

Non-interactive `claude -p ... --output-format json` can report `subtype: "success"` while the run
failed before inference. Treat the turn as blocked when the JSON has `is_error: true`,
`terminal_reason: "api_error"`, `api_error_status: 403`, zero token usage, or `result` text such as
`Your organization has disabled Claude subscription access for Claude Code`. Runners should require
return code 0 **and** the expected contract marker in `result`.

Probe (redact output): `claude auth status`, then the one-turn `OK` smoke above.

When subscription access is blocked:

- Don't switch to `ANTHROPIC_API_KEY` or any other metered path.
- Don't let Hermes take over Claude's role in a Claude-led workstream unless the user chooses that.
- Mechanical local work (environment rechecks, source fetches, inventories, state notes) can continue.
- Before publication, repo writes or final synthesis, ask the user one question: pause, restore Claude
  access, or continue with a clearly marked fallback (e.g. Codex plus agy only).

## After a crash or restart

Live process handles and browser harness state may be stale. Reload any skills pruned by compression,
check todos against persisted artifacts, verify workstream paths and `git status --short`, smoke each
worker separately, and recheck MCP health before relying on wiki reads or writes. A browser asking
for remote-debugging approval is a permission prompt for the user, not a durable tool failure.

## Runtime on Windows

On Git for Windows Bash, don't bolt MSYS2 `tmux` in as a default; mixed MSYS runtimes are brittle.
Durable CLI session/conversation IDs are the identity layer and Hermes background PTY handles are
ephemeral. WSL plus tmux is a deliberate later migration that needs separate Linux installs and
logins for every CLI and MCP.
