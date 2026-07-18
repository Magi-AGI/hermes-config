# 2026-06 Subscription/OAuth Routing Notes

Session context: user has Google AI Ultra, ChatGPT Pro 20x, and Claude Max 20x, and wants Hermes configured to maximize prepaid/OAuth/subscription allowances while minimizing per-token API billing.

## Durable findings

- OpenAI Codex in Hermes authenticates via ChatGPT OAuth/device-code and is the best current choice for the main Hermes model when the user wants subscription-backed usage.
- Anthropic OAuth inside Hermes is not the same as base Claude Max allowance. It requires Claude Max plus extra usage credits; Anthropic API keys are metered API billing.
- Claude Max base allowance can be used by invoking the local Claude Code CLI (`claude`) as an external worker. This is not equivalent to a first-class Hermes main provider with Hermes-native tool calls.
- Hermes' native Gemini provider uses Google AI Studio/Gemini API keys. For a Google/Gemini OAuth subscription path, use a local CLI worker — **as of 2026-07-12 that is the Antigravity CLI (`agy`)**, not the `gemini` CLI. See the 2026-07 section below.
- *(Historical, Gemini CLI era.)* If Gemini CLI hung in headless mode, the durable mitigations were `--skip-trust`, `GEMINI_CLI_TRUST_WORKSPACE=true`, unsetting Gemini API-key env vars, and restricting MCP loading with `--allowed-mcp-server-names <approved-subset>` (`__none__` for simple calls, or an explicit allowlist such as `magi-archive,hyperon-wiki`). None of these flags exist in `agy`; do not carry them forward.
- Hosted MCP sign-in/discovery and local stdio MCP installs are separate lanes. If the user has relied on hosted MCP tools for updates, refresh local stdio installs before expecting the same tool schemas locally.
- For dirty local MCP repos, do not reset in place. Create clean clones under Hermes state (for example `$HERMES_HOME/mcp-servers/<repo>`), run dependency install there, and point Hermes/Gemini/Claude configs at the clean clones.
- Local stdio MCP servers with explicit env credentials authenticate headlessly; absence of OAuth popups is expected if health checks and tool discovery succeed.
- Existing API keys should not be removed without explicit approval. Instead, worker scripts should unset API-key environment variables before invoking local OAuth CLIs, and the assistant should report any remaining API-key credentials.

## Commands used in the successful configuration

```bash
hermes config set model.provider openai-codex
hermes config set model.default gpt-5.5
hermes config set moa.enabled false
```

## Local MCP refresh example

When local `magi-archive-mcp` / `hyperon-wiki-mcp` repos were dirty and behind hosted MCP tool schemas, the safe fix was to leave those working copies untouched and create clean clones under Hermes state:

```bash
base="$HERMES_HOME/mcp-servers"
mkdir -p "$base"
git clone --branch main https://github.com/Magi-AGI/magi-archive-mcp.git "$base/magi-archive-mcp"
git clone --branch main https://github.com/Magi-AGI/hyperon-wiki-mcp.git "$base/hyperon-wiki-mcp"
bundle install --gemfile "$base/magi-archive-mcp/Gemfile"
bundle install --gemfile "$base/hyperon-wiki-mcp/Gemfile"
```

Then repoint:

- Hermes `config.yaml` → `mcp_servers.<name>.command/args/env.BUNDLE_GEMFILE`
- Gemini `~/.gemini/settings.json` → `mcpServers.<name>.command/args/env.BUNDLE_GEMFILE`
- Claude Code `~/.claude.json` → root `mcpServers.<name>`

Verify:

```bash
hermes mcp test magi-archive
hermes mcp test hyperon-wiki
claude mcp list
```

The Gemini-lane client no longer participates in MCP verification: `agy` exposes no MCP allowlist or `mcp list` equivalent. *(Historical: this block also ran `GEMINI_CLI_TRUST_WORKSPACE=true gemini mcp list`, and the Gemini CLI's `~/.gemini/settings.json` was repointed at the clean clones.)*

Gemini-lane worker verification (current, via agy):

```bash
C:/Users/Lake/AppData/Local/hermes/scripts/workers/antigravity-agy-worker.sh C:/Users/Lake 'Reply with exactly OK.'
# Expected: JSON with status SUCCESS and response OK
```

*(Historical: the retired Gemini CLI worker was `gemini-ultra-worker.sh /c/Users/Lake 'Reply with exactly OK.'`, expecting bare `OK`.)*

Claude worker verification:

```bash
/c/Users/Lake/AppData/Local/hermes/scripts/workers/claude-max-worker.sh /c/Users/Lake 'Reply with exactly OK.' | \
  python -c "import sys,json; print(json.load(sys.stdin).get('result'))"
# Expected: OK
```

## 2026-07 Antigravity (`agy`) migration — observed behavior

The Gemini reviewer lane moved from the `gemini` CLI to the Antigravity CLI (`agy`) on 2026-07-12, because the Gemini CLI path is dead for this profile. The lane is still conceptually "Gemini" (the model is Gemini); only the transport changed.

All probes below were run with `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` explicitly removed from the environment.

**Install:** `C:/Users/Lake/AppData/Local/agy/bin/agy`, version `1.1.1`.

**Auth / quota (state honestly — do not embellish):**

- The Google API-key env vars were absent/unset in the shell probes, so no metered API-key path was in use.
- agy logs show keyring OAuth with `authMethod=consumer` and **no quota project**. Available models included Gemini 3.5 Flash and Gemini 3.1 Pro variants.
- **No `Starter` string and no literal paid quota-tier line appeared** in the inspected CLI logs/cache. Describe this as "consumer OAuth / no Starter observed" — do not claim a confirmed paid quota tier.
- A later addendum found the ambient Hermes/Git-Bash shell still had Google/Gemini API-key env vars set. The worker explicitly unsets them before invoking `agy`, but this means direct `agy` commands from the ambient shell are not production-safe. Use the worker or explicit `env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY ...` only.
- No positive `agy` account/status/tier surface was found in agy 1.1.1 (`account`, `status`, `auth`, `whoami`, `quota`, `subscription`, `plan`, `user`, `profile`, `doctor`, and `info` all returned generic help / no such subcommand). The signed-in account and AI Pro paid tier remain an **open item** until verified through an authoritative account/status UI or CLI surface.
- Leave `ANTIGRAVITY_TOKEN`/keyring/OAuth available; those are the headless/subscription auth routes. Do not add an API-key fallback.

**Verified flags** (`agy --help`): `-p`/`--print`/`--prompt`, `--print-timeout`, `--mode` (incl. `plan`, `accept-edits`), `--sandbox`, `--conversation <id>`, `--continue`, `--model`, `--project`, `--add-dir`, `--log-file`, `--dangerously-skip-permissions`.

**Behavioral findings:**

- **`--output-format json` works but is hidden** — it is not shown in `--help`. Smoke: `agy -p 'Reply with exactly OK.' --mode plan --sandbox --output-format json --print-timeout 90s` returned JSON with `status: SUCCESS` and response `OK`.
- **Persistent conversations work** via `--conversation <conversation_id>`. Verified with nonce `AGY-PERSIST-714`: a second call passing `--conversation` remembered it.
- **Reviewer-session persistence is `--conversation <conversation_id>`.** Capture the JSON `conversation_id` from each valid review and pass it with `--conversation` on the next checkpoint. Treat this as the replacement for the old Gemini CLI reviewer-session mechanism. There is still **no session listing/recovery command**: if a `conversation_id` is lost or rejected, run a fresh agy review with a fully self-embedded packet and record the continuity loss explicitly; do not silently start a new lane and call it continuity.
- **Do not pipe packets to stdin.** `agy -p 'Read stdin packet...' < packet.md` returned `status: ERROR`, `timeout waiting for response`. Passing an explicit packet **file path** in the prompt worked: `agy -p "Read this packet file: <abs-path>" ...` returned the required token, and a real file-path review packet returned a well-formed `TRIAD_REVIEW` block.
- **Status/error hygiene.** agy JSON can contain a complete `TRIAD_REVIEW` in `response` while `status` is `ERROR` because a sandboxed ShellExecute/tool step was canceled after or during review. Do not throw away or blindly accept it: save the block, reroute a compact no-command/self-contained packet in the same `--conversation`, and count it only if the repeated block is complete and source-grounded. If no complete block is present, or it depends on failed tool claims, treat it as a dispatch failure.
- **No MCP allowlist.** No `--allowed-mcp-server-names` equivalent found. Do not make the lane MCP-dependent by default; use self-contained packets and filesystem-readable source/diff bundles, with `--add-dir` for paths outside the workdir.
- **No workspace-trust skip.** No `--skip-trust` equivalent found. Use `--mode plan --sandbox`, an explicit workdir, and a packet file path instead.
- **Read-only posture is `--mode plan --sandbox`.** Do not put `--dangerously-skip-permissions` in reviewer defaults.

**Flag mapping, Gemini CLI → agy:**

| Gemini CLI (dead) | agy (current) |
| --- | --- |
| `--prompt` / `-p` | `-p` / `--print` / `--prompt` |
| `--approval-mode plan` | `--mode plan` (plus `--sandbox`) |
| `--skip-trust`, `GEMINI_CLI_TRUST_WORKSPACE=true` | *(none)* — `--mode plan --sandbox` + explicit workdir |
| `--allowed-mcp-server-names <list>` | *(none)* — self-contained packets, `--add-dir` |
| `--session-id <uuid>` / `--resume <uuid>` | `--conversation <conversation_id>` (or `--continue`) |
| `--list-sessions` | *(none)* — fresh embedded packet + record the loss |
| `--output-format json` | `--output-format json` (works, undocumented) |
| stdin packet (`< packet.md`) | *(fails)* — pass an absolute packet **file path** in the prompt |
| `--include-directories <dir>` | `--add-dir <dir>` |

See `templates/antigravity-agy-worker.sh` for the current worker and `references/claude-triad-control-room.md` for the dispatch/resume commands.

## Cost-control audit points

- Check `hermes auth list` with redaction to see whether API-key providers still exist.
- Inspect `moa` presets and fallback providers because these can silently route to OpenRouter/Anthropic/API providers even when the main provider is OAuth-backed.
- Keep `auxiliary.*.provider: auto` unless the user intentionally chooses a paid/cheap auxiliary provider.
