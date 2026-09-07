---
name: hermes-remote-client-setup
description: "Set up and troubleshoot remote clients (Android relay apps, OpenAI-compatible frontends, browser clients) connecting to a PC/host Hermes API server over Tailscale or trusted LAN."
version: 1.0.0
author: Hermes Agent
license: MIT
metadata:
  hermes:
    tags: [hermes, gateway, api-server, android, tailscale, remote-client, troubleshooting]
    related_skills: [hermes-agent]
---

# Hermes Remote Client Setup

Use this when the user wants a phone, tablet, OpenAI-compatible frontend, or another machine to control a Hermes instance running on a PC/server, especially over Tailscale. This is a **setup/troubleshooting umbrella** for remote Hermes clients; for general Hermes CLI/config reference, consult the protected `hermes-agent` skill and official docs first.

## Core distinction

Do not confuse these surfaces:

1. **Hermes API server / gateway API** — typically port `8642`, OpenAI-compatible + Hermes session APIs. Remote apps authenticate with `API_SERVER_KEY` as a bearer token.
2. **Dashboard/admin UI** — separate surface/port (often discussed as `9119` in older guidance). If it is not running, Android app tabs like “Manage” may show offline even while chat works.
3. **Messaging gateway pairing** — `hermes pairing approve <platform> <code>` is for Telegram/Signal/Discord/etc. DMs, not for generic API-server clients.
4. **Voice/realtime audio** — may be absent even when chat works; check `/v1/capabilities` instead of assuming app Voice means Hermes STT/TTS is available.

## Safe setup pattern over Tailscale

1. Load `hermes-agent` first for current commands and config paths.
2. Identify the host’s Tailscale IP and phone/client IP. Prefer binding to the host’s Tailscale IP rather than `0.0.0.0`.
3. Configure the host profile `.env` with secrets redacted in chat/logs:
   ```env
   API_SERVER_ENABLED=true
   API_SERVER_HOST=<host-tailscale-ip>
   API_SERVER_PORT=8642
   API_SERVER_KEY=<strong-random-secret>
   ```
4. Start the gateway:
   ```bash
   hermes gateway run
   ```
   For persistent auto-start, use `hermes gateway install` only after an explicit user gate because it exposes a powerful remote-control endpoint.
5. Verify locally from the host using the Tailscale IP:
   ```bash
   curl http://<host-tailscale-ip>:8642/health
   curl -H "Authorization: Bearer $API_SERVER_KEY" http://<host-tailscale-ip>:8642/v1/models
   curl -H "Authorization: Bearer $API_SERVER_KEY" http://<host-tailscale-ip>:8642/v1/capabilities
   curl -H "Authorization: Bearer $API_SERVER_KEY" http://<host-tailscale-ip>:8642/api/sessions
   ```
6. On the client app, try both forms depending on field label:
   - Hermes/server/root URL: `http://<host-tailscale-ip>:8642`
   - OpenAI-compatible base URL: `http://<host-tailscale-ip>:8642/v1`
   - Model may be the profile name exposed by `/v1/models`.
   - API key/token is `API_SERVER_KEY`; never ask the user to paste it into chat.

## Interpreting common app statuses

- **Chat online, Manage offline**: likely chat/OpenAI endpoints are reachable but dashboard/admin endpoints are not running or not supported by this API server. Probe `/v1/capabilities`; `admin_config_rw: false` or missing `/api/status`/`/api/platforms` explains Manage offline.
- **Chat online, Voice offline**: likely normal unless `/v1/capabilities` advertises `audio_api: true` or `realtime_voice: true`. Hermes desktop STT config does not automatically imply remote voice APIs.
- **Existing PC sessions not visible**: first verify `GET /api/sessions` with bearer auth. If it returns sessions but the app does not show them, the app may be configured as a generic `/v1` OpenAI client or may require the root server URL rather than `/v1`.
- **Invalid API key warning with `user_agent='curl/...'` from the host Tailscale IP**: often caused by the agent’s own unauthenticated negative-control probe; it confirms auth enforcement, not a phone failure.
- **Network-accessible local backend warning**: expected when the API server binds to Tailscale while `terminal.backend: local`. Explain that authenticated clients can drive local terminal/file tools as the host user; recommend firewall scoping, a less-privileged profile, or sandboxed backend before always-on use.

## Security gates

- Keep actual `API_SERVER_KEY` out of chat, summaries, and skill files; use `[REDACTED]` or partial prefix/suffix only.
- Do not install/start persistent services or broaden bind addresses without explicit user approval.
- Prefer Tailscale IP binding plus Tailscale ACL/firewall restrictions over exposing `0.0.0.0`.
- For long-term phone control, recommend a dedicated lower-privilege Hermes profile instead of exposing a high-privilege control-room profile.

## Troubleshooting order

1. Check `hermes gateway status`.
2. Probe `/health` on the Tailscale IP.
3. Probe `/v1/models` without auth (should be `401`) and with bearer auth (should be `200`).
4. Probe `/v1/capabilities` to learn exactly what the app can use.
5. Probe `/api/sessions` to confirm existing sessions are exposed.
6. If host probes work but phone fails, test Tailscale peer ping and then Windows Firewall/ACLs.
7. If app-specific tabs still show offline, identify the exact endpoint the app requests from gateway logs before changing server config.

See `references/android-tailscale-relay.md` for a concrete session pattern and endpoint interpretation.