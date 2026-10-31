---
name: local-chat-agent-installs
description: "Use when installing a local chat-first AI agent."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Autonomous Agents, Docker, WebSocket, CLI, Secrets, Local Install]
    related_skills: [agent-cli-process-supervision, hermes-subscription-provider-routing]
---

# Local Chat-Agent Installs

Use this when setting up an Omega/OmegaClaw-style local autonomous agent that primarily talks through chat channels, bots, or a WebSocket adapter, especially when the user wants a supervised CLI-like interface instead of a hosted/bot UI.

## Procedure

1. **Start from the explicit handoff only when one is provided.** If the user says a handoff is the only inheritance, do not use session search or old transcripts; ask for missing context instead.
2. **Resolve the current canonical target before installing.** Re-query the official repo, tags/releases, Docker Hub tags, and deprecation notices; pin a repo commit/tag and Docker digest instead of using `latest`. Inspect downloaded install scripts locally; do not run `curl ... | bash`.
3. **Check local blast radius before creating containers.** Verify Docker daemon/context, disk space, existing same-name containers/volumes, and the selected image architecture. Smoke-test the image with a no-network filesystem probe before using secrets.
4. **Choose the interface before asking for bot tokens.** Do not default to Telegram just because quick-start docs do. For this user, prefer a CLI-like local interface; next best is a local WebSocket bridge; then an existing bot integration such as Discord/Slack/Telegram only if the agent natively supports it or the user approves building a bridge. Verify native Discord support by searching adapter/channel registrations before promising it.
5. **Choose the model provider with subscription preference first.** Prefer subscription/OAuth or an existing local/CLI-backed provider if the agent supports one. If the agent requires API keys, ask once and use a hidden terminal/getpass flow; for this user's fallback, Anthropic is acceptable. Never paste or save tokens in chat, handoffs, logs, or committed files.
6. **Launch with least privilege and a pinned image.** Use explicit env vars, `--security-opt no-new-privileges:true`, minimal tmpfs/volumes, no broad host mounts, and a unique container name. If KB import is requested, warn that first useful response may wait on import; stop the container when not actively testing because it can spend model tokens.
7. **Verify the live artifact, not just setup files.** Read back `docker ps`/`docker inspect`, tail redacted logs, run one real prompt through the selected interface, and stop or detach only according to the user's stated intent.

## Pitfalls

- Re-resolve renamed projects every time — workshop-era names and image repositories can be deprecated while compatibility tags still exist.
- Treat bot-token requests as a decision point — forcing Telegram creates unnecessary friction when a local WebSocket or CLI bridge can satisfy the same channel contract.
- Self-test a custom bridge before launching the agent — otherwise startup failures mix bridge bugs, container bugs, and model-provider errors.
- Keep bridge tokens and model keys in process env/getpass only — command lines, chat, and logs are durable surfaces that can leak secrets.

## References

- `references/websocket-cli-bridge.md` — local WebSocket bridge pattern for chat-first agents.
