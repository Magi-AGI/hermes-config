# Provider billing and auth facts (dated)

Read this when deciding which provider path is subscription-backed and which is metered, or when
asked what the Google/Gemini `agy` lane is actually authenticated as. Every fact here carries the date
it was observed; providers change plans, CLIs and auth routes often. Re-check current Hermes docs,
`--help` output, and provider account pages before relying on one.

## The user's subscriptions (as of 2026-06)

ChatGPT Pro 20x, Claude Max 20x, and a Google AI plan (described then as AI Ultra; see the `agy`
caveat below before claiming a tier).

## Which path bills how

| Path | Billing | Observed |
|---|---|---|
| Hermes `openai-codex` (ChatGPT OAuth/device code) | ChatGPT subscription | 2026-06: best main-model choice |
| Local `claude` CLI (Claude Code, `~/.claude` OAuth) | Claude Max base allowance | 2026-06 |
| Hermes Anthropic OAuth provider | Claude Max **plus extra-usage credits** | 2026-06: not the base allowance |
| Hermes `provider: claude-code` | historically aliased to the Anthropic HTTP path | 2026-06: confirm in current source before use |
| `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `OPENROUTER_API_KEY` | metered API | stable |
| Hermes native `gemini` provider | Google AI Studio / Gemini API key | 2026-06: not the Gemini app allowance |
| Local Antigravity CLI `agy` | consumer OAuth/keyring | 2026-07 onward; tier unverified |
| Standalone `gemini` CLI | was OAuth | dead for this profile since 2026-07-12 |

## The `agy` lane: what is and isn't known (2026-07 to 2026-09)

- The Gemini lane is still "Gemini" (the models are Gemini: 3.5 Flash and 3.1 Pro variants were listed
  in 2026-07); only the transport changed to `agy`.
- Install seen at `C:/Users/<user>/AppData/Local/agy/bin/agy`; versions 1.1.1 (2026-07), 1.1.23, 1.1.24
  (2026-09).
- With `GOOGLE_API_KEY`, `GEMINI_API_KEY` and `GOOGLE_GENAI_API_KEY` unset, agy logs showed keyring
  OAuth with `authMethod=consumer` and no quota project. No `Starter` string and no literal paid-tier
  line appeared. Describe it as "consumer OAuth, no paid tier observed", not "AI Pro/Ultra confirmed".
- Through 1.1.23 there is no `auth status`, `account`, `whoami`, `quota`, `subscription`, `plan` or
  `doctor` subcommand. `agy models` proves an authenticated backend lists models; it does not show the
  signed-in email or tier. Treat the signed-in account and paid tier as an open item until the user checks
  an authoritative account page.
- Safe account debugging: agy/Antigravity-owned metadata and logs, and Windows Credential Manager
  **target names** only (e.g. `gemini:antigravity` with generic user `antigravity`). Logs may show
  `Auth succeeded`, subscription callbacks and a blank `SetUserTier`; a missing email is not proof of
  the wrong account. Don't scan broad Chrome/Google profile trees or read OAuth token secrets without
  the user's explicit approval.
- In 2026-07 the ambient Hermes Git Bash shell still had Google/Gemini API-key env vars set. Direct
  `agy` calls from such a shell are not cost-safe; go through the worker or
  `env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY`.
- Leave `ANTIGRAVITY_TOKEN` and the keyring OAuth in place: those are the subscription route.
- A long-lived `--conversation` can hit quota while a fresh conversation works. That is a saturated
  conversation, not a wrong account and not metered billing (diagnosis in `persistent-agent-triad`).

## Gemini CLI to `agy` flag mapping (2026-07-12)

| Gemini CLI (retired) | agy |
|---|---|
| `--prompt` / `-p` | `-p` / `--print` / `--prompt` |
| `--approval-mode plan` | `--mode plan` plus `--sandbox` |
| `--skip-trust`, `GEMINI_CLI_TRUST_WORKSPACE=true` | none: `--mode plan --sandbox`, explicit workdir |
| `--allowed-mcp-server-names <list>` | none: self-contained packets, `--add-dir` |
| `--session-id` / `--resume` | `--conversation <conversation_id>` (or `--continue`) |
| `--list-sessions` | none: fresh self-contained packet, record the continuity loss |
| `--output-format json` | works, but hidden from `--help` |
| `--include-directories <dir>` | `--add-dir <dir>` |

Other verified agy flags: `--print-timeout`, `--model`, `--project`, `--log-file`,
`--disable-slash-commands`, `--dangerously-skip-permissions` (never in defaults). Old Gemini CLI flags
do not exist in agy; don't carry them forward.

## Subscription quota/headroom checks (2026-10)

- Cost-safe routing does not imply available weekly quota. For Codex/ChatGPT OAuth, check the account
  rate-limit surface or `https://chatgpt.com/codex/settings/usage` before assigning a long-running worker;
  `ordinaryUsageAllowed=false` / `primary.usedPercent=100` means the route is authenticated but unusable
  until reset or until the user explicitly spends a full-reset credit.
- If comparing a Codex CLI store and a Hermes relay profile, decode only non-secret identity/account claims
  and confirm they are the same account before assuming separate quota pools. Never print token values.
- To prove a Codex route is not metered OpenAI API billing, combine positive and negative controls:
  profile config/auth show `openai-codex`, `auth_mode=chatgpt`, and a ChatGPT/Codex base URL; the same
  bearer token is rejected by metered `/v1/*` API-key/cost endpoints for missing API scopes or wrong key
  shape; and a trivial Hermes `--usage-file` smoke reports included/no estimated cost. Browser/account-page
  checks are useful confirmation, not the only proof.
- Browser-control MCP is a host-side verification tool. Do not put Firefox profiles, browser-control tokens,
  ChatGPT cookies, or OAuth stores inside app containers; containerized apps should call a narrow host relay
  that already owns the subscription session.

## Cost audit points

- `hermes auth list`, redacted, to see which API-key providers still exist.
- `moa` presets and fallback providers: they can route to OpenRouter/Anthropic/API providers even when
  the main provider is OAuth-backed.
- `auxiliary.*.provider` should stay `auto` unless the user picked a paid or cheaper auxiliary route.
- Voice: both `stt.provider` and `tts.provider` (`local-voice-cost-control.md`).
