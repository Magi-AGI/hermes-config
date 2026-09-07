---
name: hermes-subscription-provider-routing
description: Configure Hermes to prefer subscription/OAuth allowances and local CLI workers while avoiding surprise per-token API billing.
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [hermes, providers, oauth, subscription, codex, claude-code, antigravity, agy, gemini, cost-control]
    related_skills: [hermes-agent, claude-code, codex]
---

# Hermes Subscription Provider Routing

Use this skill when a user wants Hermes Agent configured to maximize already-paid subscription/OAuth allowances (ChatGPT Pro/Codex, Claude Max, Google/Gemini OAuth via Antigravity `agy`, Copilot, etc.) and minimize metered API-key billing.

This skill is a cost-control and routing layer on top of provider setup. For authoritative Hermes commands and provider details, still consult the protected `hermes-agent` skill and current Hermes docs first.

## Core Principle

Prefer provider paths that are explicitly subscription/OAuth backed, and isolate any API-key paths so they cannot be used accidentally as silent fallbacks.

Typical safe hierarchy:

1. **Hermes main model:** OpenAI Codex OAuth (`openai-codex`) when available.
2. **Claude Max:** use local Claude Code CLI as an external worker, not `provider: anthropic`, unless the user explicitly wants Anthropic API/extra-usage credits.
3. **Google/Gemini OAuth via agy:** use the local Antigravity CLI (`agy`) OAuth as an external worker when the user wants subscription allowance; do not assume Hermes' native `gemini` provider uses the web/app allowance. (Historically this lane used the `gemini` CLI, which is now dead for this profile.)
4. **API keys:** only configure or retain `OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GOOGLE_API_KEY`, `GEMINI_API_KEY`, `OPENROUTER_API_KEY`, etc. when the user accepts API billing or has quota/budget controls.
5. **Fallbacks/MoA:** disable or audit fallback chains and MoA presets before declaring the setup cost-safe.

## Setup Checklist

1. Load `hermes-agent` for current commands and provider docs.
2. Inspect the current Hermes model/provider config and auth list using safe redaction.
3. Set the default main provider to an OAuth/subscription-backed provider, usually:
   ```bash
   hermes config set model.provider openai-codex
   hermes config set model.default gpt-5.5
   ```
   Adjust the model ID to what the user's Codex account actually supports.
4. Disable cost-amplifying multi-model features unless the user requested them:
   ```bash
   hermes config set moa.enabled false
   ```
5. Keep auxiliary providers on `auto` unless the user explicitly chooses a paid/cheaper auxiliary route.
6. Create local worker scripts for subscription-backed CLIs (Claude Code, Antigravity `agy`) and make them unset API-key env vars before invocation.
7. Verify each worker with a trivial prompt and real output (e.g. `Reply with exactly OK.`).
8. Tell the user whether any API-key credentials still exist and whether they were removed, left in place, or guarded by scripts.

## Claude Max Pattern

Current durable rule: Claude Max base allowance is best used through the local `claude` CLI/Claude Code path. Do **not** assume Hermes `provider: claude-code` is a first-class subprocess provider unless current docs/source confirm it. Historically it has aliased to the Anthropic HTTP path, which may require API billing or Claude Max extra usage credits.

Worker requirements:

- `claude` CLI installed and authenticated.
- Worker script unsets `ANTHROPIC_API_KEY`, `ANTHROPIC_TOKEN`, and `CLAUDE_CODE_OAUTH_TOKEN` so it does not silently switch to metered API auth.
- Use bounded print mode (`-p`, `--max-turns`) and JSON output when Hermes needs to parse results.

See `templates/claude-max-worker.sh` for a starter worker script.

## Google/Gemini OAuth via Antigravity (agy) Pattern

Hermes' native `gemini` provider uses the Google AI Studio/Gemini API key path. That can be fine for free quota or budget-capped projects, but it is not the same thing as a Gemini web/app subscription allowance.

**Current transport (2026-07-12): Antigravity CLI (`agy`).** For this user, the standalone `gemini` CLI path is dead. The Google/Gemini lane is still conceptually "Gemini" — the model is Gemini — but it is invoked through `agy`, which authenticated through consumer OAuth/keyring in observed worker runs rather than a Google API key. The inspected CLI surfaces did **not** expose a positive paid quota-tier/plan line, and no `account`/`status`/`whoami`/`quota`/`subscription` subcommand was found in agy 1.1.1. Do **not** call this lane production-ready or assume AI Pro until the signed-in account and paid tier are positively verified outside the current CLI evidence.

- `agy` installed and OAuth-authenticated (observed paths include `C:/Users/Lake/AppData/Local/agy/bin/agy`; versions observed include 1.1.1 and 1.1.23).
- As of agy 1.1.23, `agy --help` still exposes no `auth status`, `account`, `whoami`, `quota`, or `subscription` subcommand; `agy models` proves an authenticated backend can list models but does not expose the signed-in email or paid tier. Safe account debugging should inspect only agy/Antigravity-owned metadata/logs and Windows Credential Manager target names (for example `gemini:antigravity` may appear with generic user `antigravity`); do not scan broad Chrome/Google trees or read OAuth token secrets without explicit user approval. Antigravity logs may show `Auth succeeded`, subscription callbacks, and blank `SetUserTier`, so absence of an email is not proof of the wrong account.
- Worker script unsets `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` before invocation. Leave `ANTIGRAVITY_TOKEN`/keyring OAuth in place: those are the subscription auth routes, not metered ones. **Production-readiness caveat:** if the ambient shell has Google/Gemini API-key env vars set, do not run direct `agy` commands; use the worker or explicit `env -u ...` only, and record the ambient metered-key risk.
- Read-only default for reviewer use: `--mode plan --sandbox`. Do **not** default to `--dangerously-skip-permissions`.
- Use `--output-format json` (undocumented in `--help`, but verified working) when Hermes needs to parse results.
- Pass long packets **by file path**, not stdin: `agy -p "Read this packet file: <abs-path>"`. Piping a packet into agy's stdin times out.
- Persistent reviewer context: capture `conversation_id` from the JSON output and resume with `--conversation <id>`. This is the reviewer-session mechanism and the practical replacement for old Gemini CLI session recovery. There is no list-sessions equivalent; if the ID is lost, run a fresh fully self-embedded packet and record the continuity loss.
- Status/error hygiene: if agy JSON has `status: ERROR` but `response` contains a complete `TRIAD_REVIEW`, treat it as a transport anomaly, not an automatic blocker or approval. Save the block, reroute a compact no-command/self-contained packet in the same `--conversation`, and count the verdict only if the repeated block is complete and source-grounded; otherwise mark dispatch failure. If that same persistent `--conversation` still returns `status: ERROR` with a quota/limit error even for a tiny diagnostic prompt while a fresh agy conversation succeeds from the same OS user/executable/env, mark the stored conversation id as rejected/poisoned (not as proof of wrong Google account), start a fresh self-contained agy reviewer lane with continuity-loss noted, and update triad state.
- No MCP allowlist equivalent exists. Keep agy packets self-contained rather than MCP-dependent, and use `--add-dir` to expose packet/state directories outside the workdir.

See `templates/antigravity-agy-worker.sh` for the current worker script.

**Historical / deprecated:** `templates/gemini-ultra-worker.sh` preserves the old Gemini CLI wrapper (`gemini --skip-trust --allowed-mcp-server-names ... --output-format ... --prompt ...`). Keep it for rollback and for reading older session lessons that cite those flags; do not use it for new work.

## MCP Parity for CLI Workers

When the user depends on hosted MCP sign-in/discovery (for example Claude.ai hosted MCP) but wants local OAuth CLI workers, do not assume the old local stdio MCP install is current. Local MCP tool lists can lag hosted tools after schema/tool updates.

Cost-safe MCP refresh pattern:

1. Inspect existing local MCP repos for dirty work before updating. If they have uncommitted changes, do **not** reset them.
2. Create clean, agent-owned MCP clones under Hermes state, e.g. `$HERMES_HOME/mcp-servers/<server-repo>`, and install dependencies there.
3. Point Hermes native MCP and Claude Code `.claude.json` at the clean clones. (Historically this also included Gemini CLI `~/.gemini/settings.json`; that lane is retired for this profile.)
4. Preserve required MCP env credentials in each client config; local stdio MCP servers usually authenticate headlessly and should not show browser sign-in popups.
5. **agy has no MCP allowlist.** No `--allowed-mcp-server-names` equivalent was found in `agy --help`. Do not build the agy reviewer lane on MCP tool access: make packets self-contained and pass source/diff bundles the sandbox can read from the filesystem (`--add-dir`). *(Historical Gemini CLI: hangs from loading all user MCP servers were mitigated with `--allowed-mcp-server-names magi-archive,hyperon-wiki`.)*
6. Verify with tool discovery (`hermes mcp test <name>`, `claude mcp list`) **and an authenticated data call**. Do not rely on `health_check` alone: some MCP servers intentionally allow health checks without auth. Prefer `get_card` on a known harmless card, `search_cards`, or another read call that requires wiki credentials.
7. For local stdio wiki MCPs, normalize credential env names to what the server expects (`MCP_USERNAME` + `MCP_PASSWORD`). If one client still works while another returns `HTTP 401 Invalid credentials`, compare env key names and credential fingerprints across Hermes/Gemini/Claude configs without printing the secret values.

See `references/2026-06-subscription-routing.md` for a worked local-MCP refresh example, and `references/wiki-mcp-profiles-and-auth.md` for profile/tool-filter and authenticated verification notes.

## Persistent Claude Triad Control Room

When the user wants Claude Code to be the **primary orchestrator** while still using Hermes, do not force the topology into Hermes-native delegation. Use Hermes as the UI/control room and keep three persistent external CLI sessions:

- Claude Code: orchestrator and only normal tracked-repo writer.
- Gemini lane via Antigravity `agy`: persistent adversarial reviewer, read-only by default (`--mode plan --sandbox`).
- Codex CLI: persistent adversarial reviewer, read-only by default.

Preserve Gemini/Codex contexts across checkpoints; do **not** spin up fresh reviewer sessions for each task unless explicitly requested. Track durable CLI session/thread IDs plus checkpoint state under the active Hermes profile, e.g. `profiles/claudetriad/triads/<workstream>/state.json`. Use Hermes background PTY handles only as ephemeral live-control handles.

On Windows Git Bash, do not default to installing or bolting in MSYS2 `tmux`; prefer durable CLI session IDs first, and treat WSL+tmux as a deliberate later migration. See `references/claude-triad-control-room.md` for the worked topology, state-file shape, known-good smoke commands, and checkpoint packet formats.

## Voice STT/TTS Cost Control

When the user wants Hermes voice without paid voice API costs, treat STT and TTS as separate routing decisions:

- **STT:** prefer `stt.provider: local` with `faster-whisper`; install the Hermes-venv packages and set an explicit local model (`medium` is a good starting point on strong GPUs, `large-v3` for best quality).
- **TTS:** for the simplest no-paid-API setup, use `tts.provider: edge`. Edge TTS needs no API key and avoids OpenAI/ElevenLabs/Mistral billing, but it is **not local/offline**: response text is sent to Microsoft's Edge neural voice service.
- If the user wants fully local/offline voice output too, use a local TTS provider (`piper`, `kittentts`, or `neutts`) instead of Edge, accepting the extra setup/model-selection work.
- In cost-sensitive audits, check both `stt.provider` and `tts.provider`; changing only STT can still leave OpenAI TTS billing enabled.

See `references/local-voice-cost-control.md` for the Windows/Hermes dependency checklist, verified config commands, and privacy/cost matrix.

## Verification Commands

Use commands like these, with paths adjusted for the machine:

```bash
hermes auth list 2>&1 | sed -E 's/(token|secret|key|refresh)[^[:space:]]*/[REDACTED]/Ig'

C:/Users/Lake/AppData/Local/hermes/scripts/workers/antigravity-agy-worker.sh C:/Users/Lake 'Reply with exactly OK.'

/c/Users/Lake/AppData/Local/hermes/scripts/workers/claude-max-worker.sh /c/Users/Lake 'Reply with exactly OK.' | \
  python -c "import sys,json; print(json.load(sys.stdin).get('result'))"
```

Expected worker verification result: both return `OK` (the agy worker returns JSON with `status: SUCCESS` and the response text).

Direct agy smoke without the worker script:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p 'Reply with exactly OK.' \
  --mode plan --sandbox --output-format json --print-timeout 90s
```

## Hermes Profiles for Privilege Separation

When the user wants business-server or wiki credentials exposed only when needed, create class-of-use Hermes profiles rather than relying on in-chat discipline. Common split:

- `wikireader`: read/search/inspect MCP tools only; hide write/delete/admin tools.
- `wikieditor`: read plus create/update/append/find-replace/upload; still hide delete/restore/admin-backup/rename unless explicitly needed.
- `wikiadmin`: full MCP surface and, later, deployment/admin credentials; use in a fresh session only for rare admin/deploy work.

Use `hermes profile create <name> --clone --description ...` to seed profiles, then add per-server MCP filters under `mcp_servers.<server>.tools.include`. `hermes mcp list` is the better filter check: it shows `17 selected`, `27 selected`, or `all`; `hermes mcp test` probes the raw server and may still print all discoverable tools.

Do **not** promise profile switching as a safe mid-stream escalation. Profiles load config, env, MCP tools, skills, and memories at session startup; for deploy/admin work, start a new chat under `wikiadmin` and switch back afterward. In Desktop/visual UI, use the sticky profile (`hermes profile use wikireader|wikieditor|wikiadmin`) before opening a new chat unless the UI exposes an explicit profile picker.

Hermes profiles do not automatically scope external CLI workers. Claude Code and `agy` read their own configs and have their own permission gates. If the user needs equivalent reader/editor/admin separation for workers, create separate worker scripts or CLI config variants. For `agy`, the read-only gate is `--mode plan --sandbox` plus an explicit workdir and `--add-dir` scope.

## Pitfalls

- Do not read or print credential stores directly. Use redacted summaries whenever possible.
- Do not remove API keys without explicit user approval; report their presence and guard workers by unsetting env vars.
- Do not configure API-key fallback chains for a user whose stated goal is no surprise API billing.
- Do not capture transient install/auth failures as permanent negative rules. Capture the cost-safe routing pattern and verification method instead.
- Treat local CLI workers as external agents with their own tools and permissions; Hermes should verify important file diffs/tests afterward.

## References

- `references/2026-06-subscription-routing.md` — session-derived details for ChatGPT Pro 20x + Claude Max 20x + Google/Gemini OAuth subscription routing; historical context mentions Google AI Ultra, but current agy evidence should be described as consumer OAuth/keyring unless a literal paid tier is separately verified.
- `references/wiki-mcp-profiles-and-auth.md` — profile/tool-filter split, local wiki MCP auth verification, and Hermes-vs-worker scoping notes.
- `references/claude-triad-control-room.md` — persistent Claude orchestrator + Gemini/Codex adversarial reviewer control-room pattern, including state files, Windows runtime choice, smoke commands, and checkpoint packet formats.
- `references/local-voice-cost-control.md` — local faster-whisper STT plus Edge/no-paid-API TTS pattern, dependency checklist, privacy/cost matrix, and fully-local TTS alternatives.
- `templates/claude-max-worker.sh` — worker script template for Claude Code OAuth.
- `templates/antigravity-agy-worker.sh` — **current** worker script template for the Google/Gemini lane via Antigravity `agy` OAuth.
- `templates/gemini-ultra-worker.sh` — **deprecated/historical** Gemini CLI OAuth wrapper, retained for rollback and for reading older lessons that cite its flags.
