---
name: hermes-remote-client-setup
description: "Connect remote clients (Android, web) to a host Hermes API."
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

1. **Hermes API server / gateway API** — typically port `8642`, OpenAI-compatible + Hermes session APIs. Remote apps authenticate with `API_SERVER_KEY` as a bearer token. Use this for explicit API-only/direct-API fields, not as a blanket replacement for a working Dashboard/Gateway route.
2. **Dashboard/Gateway UI** — often port `9119`; this is the normal Android Dashboard/Gateway connection for chat, sessions, Manage, sign-in, and standard voice. If it is not running, Android app tabs like “Manage” may show offline even while an API-only chat path works.
3. **Hermes-Relay server** — typically port `8767`; a separate optional WSS/HTTP service for Relay features such as terminal, bridge/device control, relay voice, media enhancements, and Relay sessions. Do not diagnose ordinary chat/session failures as “Relay down” until you have proved the Android app is using a Relay feature or a Relay URL field.
4. **Messaging gateway pairing** — `hermes pairing approve <platform> <code>` is for Telegram/Signal/Discord/etc. DMs, not for generic API-server clients or Hermes-Relay pairing.
5. **Desktop Relay pairing** — phone pairing from the Desktop GUI tunnels to the desktop backend and bypasses dashboard auth; it is the path for live desktop-session mirroring. Standalone dashboard/API paths may expose history or session resources, but they do not attach to the desktop UI's live streams.
6. **Voice/realtime audio** — may be absent even when chat works; check `/v1/capabilities` and Relay health before assuming app Voice means Hermes STT/TTS is available.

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
6. On the client app, set the URL by the exact field label and connection mode:
   - Dashboard/Gateway or standard Hermes connection: `http://<host-tailscale-ip>:9119` (or the configured dashboard port/origin).
   - Hermes/server/root URL for explicit Direct API mode: `http://<host-tailscale-ip>:8642`.
   - OpenAI-compatible base URL: `http://<host-tailscale-ip>:8642/v1`.
   - Relay URL / Relay pairing route: `ws://<host-tailscale-ip>:8767` or the dashboard same-origin Relay route advertised by pairing; do not infer it from the API URL.
   - Model may be the profile name exposed by `/v1/models`.
   - API key/token is `API_SERVER_KEY`; never ask the user to paste it into chat.

## Interpreting common app statuses

- **Chat online, Manage offline**: likely chat/OpenAI endpoints are reachable but dashboard/admin endpoints are not running or not supported by this API server. Probe `/v1/capabilities`; `admin_config_rw: false` or missing `/api/status`/`/api/platforms` explains Manage offline.
- **Chat online, Voice offline**: likely normal unless `/v1/capabilities` advertises `audio_api: true` or `realtime_voice: true`. Hermes desktop STT config does not automatically imply remote voice APIs.
- **Existing PC sessions not visible**: first verify `GET /api/sessions` with bearer auth. If it returns sessions but the app does not show them, the app may be configured as a generic `/v1` OpenAI client or may require the root server URL rather than `/v1`.
- **Conversations load but sends fail**: treat list/history access and prompt submission as separate paths. A dashboard/API process can read shared on-disk conversation history while a separate desktop/backend process owns the live session stream, so sends can be refused by active-session exclusivity even when lists render. Do not call the route healthy just because conversations load, and do not infer a root cause from a missing log marker until you have proved the running process writes that log, the installed code emits that marker on every relevant branch, and no earlier return path bypasses it. Ask for the exact toast text and whether it appears immediately on send or only after a delay/socket close.
- **Remote + desktop shared ownership design**: treat “both surfaces own the conversation” as one authoritative runtime with multiple authorized participants, not as independent remote writers. Existing Desktop owner-routing, socket-retention, and replay primitives are reusable hints, not proof a shared-runtime bridge is already built: known owners can be routed, unknown owners may still fall back to ambient paths; a tunnel to the owner process is not the same as attaching to its live runtime. If owner routing is unavailable, use explicit user-initiated takeover/release only after quiescence and fencing are established; passive events such as app launch, list/history refresh, WebSocket auto-reconnect, background polling, ticket renewal, or automatic continuation must not steal ownership. Do not build this bridge by guessing loopback backend ports from process listeners; use an intentional registry/ticket/proxy contract so auth, session ownership, caller identity, replay, idempotency, and event fan-out remain explicit.
- **Invalid API key warning with `user_agent='curl/...'` from the host Tailscale IP**: often caused by the agent’s own unauthenticated negative-control probe; it confirms auth enforcement, not a phone failure.
- **Network-accessible local backend warning**: expected when the API server binds to Tailscale while `terminal.backend: local`. Explain that authenticated clients can drive local terminal/file tools as the host user; recommend firewall scoping, a less-privileged profile, or sandboxed backend before always-on use.

## Security gates

- Keep actual `API_SERVER_KEY` out of chat, summaries, and skill files; use `[REDACTED]` or partial prefix/suffix only.
- Do not install/start persistent services or broaden bind addresses without explicit user approval.
- Prefer Tailscale IP binding plus Tailscale ACL/firewall restrictions over exposing `0.0.0.0`.
- For long-term phone control, recommend a dedicated lower-privilege Hermes profile instead of exposing a high-privilege control-room profile.

## Troubleshooting order

Before requesting handset diagnostics, identify the exact app publisher/package and installed version; similarly named relay products can implement unrelated protocols. Verify navigation labels against that app version's source or screenshots rather than assuming documentation matches the shipped UI. Give the user the shortest concrete tap path and request one persistent, secret-safe screen at a time; do not send them searching for a dismissed setup-wizard summary. If the path remains uncertain, ask for their current screen instead of inventing menu labels. Correct mistaken instructions directly without implying the user opened the wrong app.

1. Determine which surface the phone is actually using before hypothesizing: tail the relevant dashboard/API/auth logs while the user interacts. New dashboard-auth events imply the dashboard path; silence while the phone works implies Desktop Relay pairing or another non-dashboard path.
2. Ask for the exact symptom after the path is known; do not assume “sessions not visible” or “relay down” from listener health alone.
3. For config-sensitive failures such as safe-resume limits, compare the profile that owns the listening process with the profile being opened. A dashboard launched as one profile while opening another can resolve guards from the launcher profile; verify the effective setting under each `HERMES_HOME` before changing ports.
4. Check `hermes gateway status`.
5. Probe `/health` on the Tailscale IP.
6. Probe `/v1/models` without auth (should be `401`) and with bearer auth (should be `200`).
7. Probe `/v1/capabilities` to learn exactly what the app can use.
8. Probe `/api/sessions` to confirm existing sessions are exposed.
9. If host probes work but phone fails, test Tailscale peer ping and then Windows Firewall/ACLs.
10. If app-specific tabs still show offline, identify the exact endpoint the app requests from gateway logs before changing server config.
10. For a send-only failure, run one user-timed reproduction with secret-safe field projection instead of raw log tails: emit only event names, timestamps, status/enumerated reason codes, endpoint/method names, and stable hashed correlation ids; never print frame payload previews, full URLs with queries, bearer tokens, cookies, ticket values/prefixes, password hashes, or free-text exception strings. Validate the projector against synthetic dummy-secret records before live use, and preserve event names such as `ws_ticket_minted`/`ws_ticket_rejected` while dropping only credential-bearing values.
11. If the capture shows an active-session acquisition refusal, project the claimant/incumbent roles explicitly: process ids, surfaces, hashed live-session ids, start times, and the source branch that implies the refusal reason. Then read back process identity and registry liveness before proposing any release action. Do not treat a live PID alone as proof of legitimate ownership, and do not equate a successful history read with live-stream ownership.
12. Correlate refusal events conservatively. A submit-time live-session hash matching a claimant plus tight timestamps is strong evidence, but prove field provenance before building an explanation around a hash mismatch: first check whether the log value is raw or display-formatted/redacted (for example prefix/ellipsis/suffix session tokens), and never hash a shortened display token as though it were the full identifier. Use the installed code path to see which field is passed to the active-session claim, record whether each projected value is raw, abbreviated, or a prefix/suffix match, and use one stable salt within a projection so equalities are mechanically comparable. Only after that check identifier-layer explanations with read-only `SessionDB.resolve_resume_session_id()`/`get_compression_tip()`, DB occurrence counts, and `active_sessions.json` projection to distinguish runtime-vs-stored ids, compression lineage, or a mismatched event. Keep handset/socket attribution provisional unless the capture includes a device/user-agent/session binding.
13. Treat missing markers as inconclusive unless provenance and branch coverage are proven. A correlated refusal response or explicit gate-refusal event can establish a server-side refusal; absence of `prompt.submit`, admission, or rejection markers alone does not prove the send never left the handset.
14. Before implementing remote/desktop shared conversation ownership, produce three read-only artifacts instead of coding against assumptions: (a) the actual Relay/mobile implementation and capability assessment, or an explicit “not located”; (b) an owner-channel contract covering endpoint provenance, canonical runtime attachment, profile authorization, caller identity, and idempotency for ambiguous acknowledgements; and (c) the verified phone protocol/error path plus a replay design covering durable/runtime/lineage identity, per-owner epochs, bounded-ring overflow, and no accidental event re-stamping. Keep this investigation passive: do not treat `session.resume` as a harmless read, because it can rebind transport or schedule automatic continuation.
15. When auditing whether an API-server/chat path can mutate the same conversation as Desktop, compare that path against the **desktop/TUI ownership and persistence path**, not only against messaging-gateway `TurnRunner`. Use an untruncated source search before making absence claims, then statically trace stored `session_id`, resolved profile, session DB path, agent construction, admission/exclusion wrappers, and persistence. Inspect `TurnRunner` separately as an existing exclusion mechanism; a difference from `TurnRunner` alone does not rule out an API-vs-Desktop conflict. Close the hypothesis only for traced paths where either separate persistence/identity or equivalent exclusion is established.
16. Treat deployment notes and historical topology docs as routing clues, not current request attribution or proof of app provenance. Ask for the reproduction’s client, tab/action, and scheme/host/port only; accept “unknown” rather than extracting credentials, full URLs with queries, pairing material, or guessed recollections.

See `references/android-tailscale-relay.md` for a concrete session pattern and endpoint interpretation.