---
name: hermes-subscription-provider-routing
description: "Route Hermes to subscription/OAuth; avoid per-token bills."
version: 1.2.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [hermes, providers, oauth, subscription, codex, claude-code, antigravity, agy, gemini, cost-control]
    related_skills: [hermes-agent, claude-code, codex]
---

# Hermes Subscription Provider Routing

Use this skill when a user wants Hermes configured to use already-paid subscription/OAuth allowances
(ChatGPT Pro/Codex, Claude Max, Google/Gemini OAuth via Antigravity `agy`, Copilot, etc.) and to
minimize metered API-key billing: main-model choice, local CLI workers, fallbacks, voice, and the MCP
and profile setup those workers depend on.

This is a cost-control and routing layer on top of provider setup. For authoritative Hermes commands
and provider details, consult the `hermes-agent` skill and current Hermes docs first. Provider facts
here are dated; plans, CLIs and auth routes change often, so re-check before relying on one
(`references/provider-billing-facts.md`).

## Core principle

For this user, personal subscription/OAuth routing is a requirement, not merely a preference for
cheaper inference. Preserve the explicitly selected subscription provider during model changes;
never introduce API-key billing or a metered fallback without separate explicit authorization.
When comparing models, discuss included allowance consumption, reasoning effort and latency first.
Never quote API rates or price comparisons at all, even to justify a choice — say "included in the
subscription allowance, variable" and stop. No key purchases, no API-key fallback lane.
When the user wants a consistent baseline and has spare subscription budget, pick the stronger
reasoning effort (`high`) without re-asking a settled effort question.
Do not substitute API price tables or hypothetical API bills for subscription costs: those rates do
not establish subscription-quota multipliers. State unknown allowance multipliers as unknown.

Typical safe hierarchy (as of 2026-07; verify against current docs):

1. **Hermes main model:** OpenAI Codex OAuth (`openai-codex`).
2. **Claude Max:** use a subscription-proven route: either the local Claude Code CLI or Hermes
   `provider: anthropic` after verifying the selected credential is `claude_code`/OAuth and API-key
   env vars are unset. Do not treat `provider: anthropic` as cost-safe merely because it answers;
   provenance decides whether it is Claude Code OAuth or metered API.
3. **Google/Gemini OAuth:** the local Antigravity CLI (`agy`) as an external worker. Hermes' native
   `gemini` provider is the API-key path, not the app allowance. The standalone `gemini` CLI is dead
   for this profile (since 2026-07-12).
4. **API keys** (`OPENAI_API_KEY`, `ANTHROPIC_API_KEY`, `GOOGLE_API_KEY`, `GEMINI_API_KEY`,
   `OPENROUTER_API_KEY`, ...): only when the user accepts API billing or has quota/budget controls.
5. **Fallbacks/MoA:** disable or audit fallback chains and MoA presets before calling the setup
   cost-safe.

## Credential safety

- Never read or print credential stores, OAuth tokens or secret values. Use redacted summaries; compare
  secrets only by key name or fingerprint/length.
- Don't remove existing API keys without the user's explicit approval. Report that they exist and guard
  the workers by unsetting the env vars.
- Don't scan broad browser/Google profile trees or read OAuth token secrets to debug an account without
  explicit approval; inspect only CLI-owned metadata/logs and credential-manager target names.
- Keep secrets out of worker prompts, packets and triad state; write `[REDACTED]`.
- Don't configure API-key fallback chains for a user whose goal is no surprise API billing.

## Setup checklist

1. Load `hermes-agent` for current commands and provider docs.
2. Inspect the current model/provider config and `hermes auth list`, redacted:
   `hermes auth list 2>&1 | sed -E 's/(token|secret|key|refresh)[^[:space:]]*/[REDACTED]/Ig'`.
3. Establish the requested change scope before choosing the update surface. For an all-active-session
   baseline, include both the default for new chats and existing session overrides; changing a default
   alone does not prove active chats changed. Keep Hermes relay-model selection separate from external
   Claude/Codex/agy worker roles. Inspect the installed version's supported session-update path, preserve
   in-flight work and context, then read back the actual provider/model/effort at the same scope. If live
   migration cannot safely be completed, report it as pending rather than claiming an all-session switch.
   When the user requests cost exploration only, make no settings changes and do not delay unrelated
   implementation; leave migration for the agreed deployment window.

   Set the main provider to a subscription-backed one, usually:
   ```bash
   hermes config set model.provider openai-codex
   hermes config set model.default gpt-5.5   # use a model the account actually supports
   ```
4. Disable cost-amplifying multi-model features unless requested: `hermes config set moa.enabled false`.
5. Keep auxiliary providers on `auto` unless the user chooses a paid or cheaper auxiliary route.
6. Install worker scripts for subscription CLIs (Claude Code, `agy`) that unset API-key env vars first
   (`references/cli-workers.md`, `templates/`).
7. Verify each route with API-key env vars explicitly unset and a trivial real-output marker
   (`Reply with exactly OK.`). For Hermes routes, prefer one-shot plus `--usage-file`; for Anthropic,
   use provenance as the billing proof when the usage file reports `cost_status: unknown`.
8. Audit voice: both `stt.provider` and `tts.provider`.
9. Tell the user which API-key credentials still exist and whether they were removed, left in place,
   or guarded by the workers.

## Claude Max / Anthropic via OAuth

- Base Claude Max allowance is used through Claude Code OAuth: either call the local `claude` CLI or
  use Hermes' Anthropic route after proving it selected a `claude_code`/OAuth credential. Check
  `hermes auth list`/`hermes auth status anthropic` and confirm `ANTHROPIC_API_KEY`, `ANTHROPIC_TOKEN`
  and `CLAUDE_CODE_OAUTH_TOKEN` are not steering the subprocess.
- `claude --bare` disables OAuth/keychain reads and falls back to `ANTHROPIC_API_KEY`/`apiKeyHelper`;
  never use it for a subscription-billing smoke.
- The worker unsets `ANTHROPIC_API_KEY`, `ANTHROPIC_TOKEN`, `CLAUDE_CODE_OAUTH_TOKEN` and runs bounded
  print mode (`-p`, `--max-turns`, `--output-format json`). Template: `templates/claude-max-worker.sh`.
- A Hermes Anthropic `--usage-file` may report `cost_status: unknown`; do not treat that as proof of
  API billing or subscription billing. The billing proof is credential provenance: Claude Code OAuth
  plus account/subscription metadata, inspected only with redaction and user consent.
- `subtype: "success"` can hide a failed run (e.g. a 403 "organization has disabled Claude subscription
  access"). Check `is_error`, `api_error_status` and the expected result marker. If subscription access
  is blocked, never switch to a metered key; ask the user whether to pause, restore access, or use a
  marked fallback lane (`references/cli-workers.md`).

## Google/Gemini via Antigravity `agy`

- `agy` authenticates through consumer OAuth/keyring, not a Google API key. As of 2026-09 no CLI
  surface shows the signed-in account or paid tier, so don't call the lane production-ready or claim
  AI Pro/Ultra until the account and tier are verified outside the CLI.
- The worker unsets `GOOGLE_API_KEY`, `GEMINI_API_KEY`, `GOOGLE_GENAI_API_KEY` and leaves
  `ANTIGRAVITY_TOKEN`/keyring OAuth alone. If the ambient shell has those keys set, don't run bare
  `agy`; use the worker or `env -u ...`, and note the metered-key risk.
- Read-only default: `--mode plan --sandbox`; `--add-dir` for extra paths; never
  `--dangerously-skip-permissions` in defaults. `--output-format json` works though `--help` hides it.
- Pass long input as a file path, not stdin. There is no MCP allowlist, so keep packets self-contained.
- Template: `templates/antigravity-agy-worker.sh`. `templates/gemini-ultra-worker.sh` is the retired
  Gemini CLI wrapper, kept only for rollback and reading older notes.
- Reviewer-lane mechanics (conversation IDs, empty or `ERROR` responses, argv limits, quota-saturated
  conversations) live in `persistent-agent-triad`.

## Claude-led triad on subscriptions

When the user wants Claude Code as primary orchestrator with Codex and the agy Gemini lane as
persistent reviewers, Hermes is the control room, not the orchestrator. Keep each lane on its
subscription worker; a blocked lane never falls back to a metered key. Topology, state files,
checkpoint formats and relay live in `persistent-agent-triad`.

## External apps and OpenAI-compatible surfaces

- `hermes proxy` is OpenAI-compatible HTTP, but only for the upstreams shown by `hermes proxy providers`.
  Do not assume it exposes Claude Code, Codex/ChatGPT or Antigravity/agy subscription routes; verify the
  adapter list before pointing an external app at it.
- For an Omega-style provider contract (`chat(prompt, max_tokens, reasoning_mode) -> str`), do not
  route untrusted app prompts through bare `hermes -z`: one-shot mode can load profile context,
  fallbacks, tools/hooks, MoA and other customizations before the external app's policy boundary. Build a
  fixed host-local worker instead: prompts travel on stdin or a protected temp file (never argv), the
  child env is allowlisted with API-key vars and `PYTHONPATH` removed, provider/model/runtime/profile are
  pinned, fallbacks/MoA/plugin context engines/compaction are disabled, and a startup `relay-ok` plus
  usage record must fail closed on wrong provider/model, non-included cost status, missing/malformed
  usage, nonzero exit, timeout, empty output or login/auth prompts. If the worker calls Hermes internals,
  pass `moa_config={}` and assert zero tools/fallbacks immediately before inference. Use an
  OpenAI-compatible wrapper only after a real local sidecar exists; Omega/OpenAIAPI alone cannot make a
  CLI subscription route look like `/v1/chat/completions`.
- Give external-app workers a dedicated Hermes relay profile instead of borrowing the operator's triad or
  default profile. Create it without cloning (`hermes profile create <lowercasealnum> --no-alias
  --no-skills`), authenticate the intended OAuth provider in that profile, then verify the exact profile
  sees the provider with `HERMES_HOME=<profile-home> hermes auth status <provider>` and a trivial one-shot
  smoke before trusting a success banner. For single-use OAuth providers such as `openai-codex`, if a
  generic credential-pool add reports success but `auth status`/`auth list` still does not show the
  provider in that profile, stop and use the current provider-specific Hermes login/setup path; do not
  copy `auth.json` or another profile's auth store to seed it. Invoke workers with an explicit
  `HERMES_HOME`. Profile names are lowercase alphanumeric, so use `omegarelay`-style names, not
  hyphenated slugs.
- Containers and remote apps should call a host-local wrapper or sidecar on the already logged-in host;
  never mount `.claude`, `.codex`, Hermes profile auth, Google/Antigravity profiles or OAuth stores into
  images or repositories.

## Voice without paid APIs

Treat STT and TTS separately:

- **STT:** `stt.provider: local` with `faster-whisper` in the Hermes venv and an explicit model
  (`medium` on strong GPUs, `large-v3` for best quality).
- **TTS:** `tts.provider: edge` needs no key and has no voice-API bill, but is **not offline**: response
  text goes to Microsoft's Edge voice service. For fully local output use `piper`, `kittentts` or
  `neutts`.
- Changing only STT can leave OpenAI TTS billing on.

Details: `references/local-voice-cost-control.md`.

## MCP parity and profiles

- Local stdio MCP installs lag hosted MCP tools. Refresh by cloning clean copies under Hermes state
  (never reset a dirty working copy), repoint Hermes and Claude Code configs, and verify with an
  **authenticated data call**, not `health_check`.
- Wiki MCP credential env names are `MCP_USERNAME` and `MCP_PASSWORD`.
- For privilege separation, use class-of-use profiles (`wikireader`, `wikieditor`, `wikiadmin`) with
  per-server `tools.include` filters. Profiles bind at session start, so admin work gets a new chat.
  Hermes profiles don't scope external CLI workers.

Details: `references/mcp-parity-and-profiles.md`.

## Changing the model for EXISTING Hermes sessions

`hermes config set model.default` / `agent.reasoning_effort` moves the **profile default and future
sessions only**. Already-running sessions keep the model they were spawned with, deliberately: a
mid-session swap resets the prompt cache and rewrites the `Model:` line in the system prompt. After a
config set, say "default changed", never "all sessions migrated".

Per-session state is persisted and wins over the global: `sessions.model` plus `sessions.model_config`
JSON (`model`, `provider`, `reasoning_config {enabled, effort}`, `service_tier`). Only sessions with
no stored pin inherit a new global default.

The supported hot route is gateway JSON-RPC `config.set {key:"model"|"reasoning", value, session_id}`
(`_CONFIG_SETTERS`, `tui_gateway/methods_config_set.py`). Two hard limits: `key=model` with no
`session_id` is refused 4001, and it needs a live attached session — on builds with no
`hermes gateway attach` verb and no session advertising `metadata.shared_runtime_url` there is no
external transport to reach it. Then the only supported per-session change is typing
`/model <id> --reasoning <level>` inside each chat. Never substitute a direct `state.db` UPDATE.

A switch never lands mid-turn: a running turn stashes the pick for the next turn start
(`_stash_pending_model_switch`), and an unconfirmed stashed pick is dropped. A mid-session switch on a
large live context also hits a confirmation gate (~100k-token threshold).

## Codex Astra reasoning ladder is gated by an allowlist

`agent/reasoning_effort.py` keys the Astra effort vocabulary off a literal `ASTRA_MODEL_IDS`
frozenset. A newer Astra id outside that set still works — unknown `gpt-*` ids are soft-accepted and
sent verbatim — but falls to `CODEX_LEGACY_EFFORTS` (`none,low,medium,high,xhigh`), so `max`/`ultra`
silently clamp DOWN to `xhigh` even when the Codex catalog advertises them. `high` is unaffected and
is the safe ceiling. Confirm with `clamp_effort` / `effort_display_label` before promising a level;
never edit app source to widen the set.

Codex OAuth context windows come from a live `chatgpt.com/backend-api/codex/models` probe, not from
`~/.codex/models_cache.json` (picker slugs only). If the probe fails, the hardcoded fallback table may
miss the id and models.dev returns a large over-estimate — check the real `context_window` before
assuming a session fits.

## Pitfalls

- `hermes config get agent.reasoning_effort` prints the value then warns "not a recognized config
  key". Cosmetic — the key isn't seeded in `DEFAULT_CONFIG`, but `resolve_reasoning_config` in
  `hermes_constants.py` really reads it. Don't chase it or switch keys. Note its signature is
  `(cfg, model)`, not `(model, cfg)`.
- Don't record transient install or auth failures as permanent negative rules. Record the cost-safe
  routing pattern and how to verify it.
- Treat CLI workers as external agents with their own tools and permissions; verify important diffs and
  tests afterwards.
- A stored reviewer conversation hitting quota while a fresh one works is not proof of the wrong
  account or of metered billing.
- A worker "success" wrapper is not output. Require the real response text or contract marker.

## References

- `references/provider-billing-facts.md` — deciding which path bills how, what the `agy` lane is authenticated as, Gemini CLI to agy flag mapping, cost audit points (all dated).
- `references/cli-workers.md` — writing, smoke-testing or debugging Claude Max / agy / Codex workers, Claude 403 handling, post-restart checks, Windows runtime choice.
- `references/mcp-parity-and-profiles.md` — refreshing stale local MCP servers, proving MCP auth, the `MCP_PASS` 401 trap, reader/editor/admin profiles.
- `references/local-voice-cost-control.md` — configuring local STT and no-paid-API TTS: dependencies, config, smoke tests, privacy/cost matrix.
- `templates/claude-max-worker.sh` — Claude Code OAuth worker.
- `templates/antigravity-agy-worker.sh` — current Google/Gemini worker via `agy`.
- `templates/gemini-ultra-worker.sh` — retired Gemini CLI wrapper, for rollback and history only.
