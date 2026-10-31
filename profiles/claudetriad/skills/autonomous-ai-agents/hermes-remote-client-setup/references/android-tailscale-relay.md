# Android/Tailscale relay setup — concrete probes and interpretations

This reference captures a reusable pattern from a Windows PC + Android Hermes-Relay setup over Tailscale. Keep secrets out of this file.

## Topology example

- PC hostname: `desktop-s47ine6`
- PC Tailscale IP: `100.117.160.5`
- Android phone: `<phone-hostname>`
- Phone Tailscale IP: `100.110.117.124`
- Hermes profile: `claudetriad`
- API server URL: `http://100.117.160.5:8642`
- OpenAI-compatible base URL: `http://100.117.160.5:8642/v1`
- Secret: `API_SERVER_KEY` in the profile `.env` only; never paste into chat.

## Minimal profile `.env` shape

```env
API_SERVER_ENABLED=true
API_SERVER_HOST=100.117.160.5
API_SERVER_PORT=8642
API_SERVER_KEY=<strong secret>
```

Binding to the Tailscale IP keeps the API server off loopback and off general LAN interfaces. If `127.0.0.1:8642` fails while `100.117.160.5:8642` works, that is expected for Tailscale-only binding.

## Verification commands

```bash
# Is gateway running?
hermes gateway status

# Basic liveness, no auth required
curl -sS --connect-timeout 3 --max-time 5 http://100.117.160.5:8642/health

# Negative auth probe — should return 401 and may log an invalid-key warning
curl -sS -o /dev/null -w 'HTTP %{http_code}\n' http://100.117.160.5:8642/v1/models

# Positive auth probe — should return 200 and list profile/model names
curl -sS -H "Authorization: Bearer $API_SERVER_KEY" http://100.117.160.5:8642/v1/models

# Capabilities tell you why app tabs are online/offline
curl -sS -H "Authorization: Bearer $API_SERVER_KEY" http://100.117.160.5:8642/v1/capabilities

# Existing PC sessions
curl -sS -H "Authorization: Bearer $API_SERVER_KEY" http://100.117.160.5:8642/api/sessions
```

## Capability interpretation seen in this setup

`/v1/capabilities` returned chat/session support but no admin/voice support:

```json
{
  "features": {
    "chat_completions": true,
    "responses_api": true,
    "run_submission": true,
    "session_resources": true,
    "session_chat": true,
    "session_chat_streaming": true,
    "admin_config_rw": false,
    "jobs_admin": false,
    "audio_api": false,
    "realtime_voice": false
  }
}
```

Consequences:

- Android app says **Chat online**: expected; `/v1/*` chat endpoints work.
- Android app says **Manage offline**: expected if it wants admin/dashboard APIs; `/api/status` and `/api/platforms` returned 404 in this setup, and the dashboard port was not running.
- Android app says **Voice offline**: expected; `/api/voice` and `/api/voices` returned 404, and capabilities advertised `audio_api: false`, `realtime_voice: false`.
- Existing sessions can still be available via `/api/sessions`; in this setup it returned 23 sessions, including desktop and TUI sessions.

## Existing sessions in client apps

If `/api/sessions` returns sessions but the app does not show them:

1. Ensure the app uses root URL `http://<host>:8642` for Hermes-specific session browsing, not only `/v1`.
2. If the app only supports OpenAI-compatible `/v1`, it may be chat-only and unable to browse Hermes sessions.
3. If the app has a separate “Manage” server URL, it may expect the dashboard/admin surface rather than the API server.
4. Check gateway logs for the exact path the app requests before changing config.

## Warnings and what they mean

### Invalid API key from host curl

A warning like:

```text
API server rejected invalid API key: remote='100.117.160.5' peer_ip='100.117.160.5' method='GET' path='/v1/models' user_agent='curl/...'
```

can be the agent’s unauthenticated negative-control probe. It confirms the API server is alive and enforcing bearer auth; it is not evidence the phone app failed.

### Network-accessible local backend

A warning like:

```text
API server is network-accessible (...) AND the terminal backend is 'local' (unsandboxed)
```

is expected with Tailscale binding plus local terminal backend. Explain clearly: any authenticated remote client can drive host-user terminal/file operations. For longer-term use, prefer Windows Firewall/Tailscale ACL scoping, a dedicated lower-privilege profile, or a sandboxed backend.

### Runtime status write failure

A warning like:

```text
Failed to write runtime status ... gateway_state.json: Access is denied
```

may not stop the API server if `/health` and `/v1/models` still work. Treat it as status-file hygiene to investigate separately, not as proof the API server is down.

## Pairing code distinction

`hermes pairing approve <platform> <code>` is for DM platforms (Telegram, Signal, Discord, etc.). The API server does not use pairing codes for `/v1/models`, `/api/sessions`, or session chat; it uses `Authorization: Bearer <API_SERVER_KEY>`. If an Android app asks for a “pairing code,” determine whether it is an app-specific protocol or a mislabeled API key field.