# Desktop Session Backend Isolation Triad Notes

Use when planning or reviewing Hermes Desktop backend/session isolation, especially same-profile concurrent sessions.

## User decisions from this workstream

- Target scenario: up to **10** same-profile isolated Desktop sessions, e.g. 10 `claudetriad` sessions.
- Isolated session backends must still have access to Magi MCP tools, at minimum:
  - `magi-archive`
  - `hyperon-wiki`
- The user accepts proxying MCP through the profile backend if needed.
- Additional MCP tools, including browser-control MCPs, should use the same extensible design when possible.
- For non-MCP model/provider OAuth, prefer **cross-process file lock + re-read** rather than making the profile backend the single refresh owner.

## Architecture lesson

Do not duplicate stdio MCP servers into every isolated session backend. For Magi, that would multiply Ruby MCP server processes and credentials across sessions.

Preferred architecture:

```text
Desktop
  ├─ profile backend for claudetriad
  │    ├─ owns actual MCP connections/processes
  │    ├─ spawns magi-archive once
  │    ├─ spawns hyperon-wiki once
  │    └─ exposes internal MCP catalog/call RPC
  ├─ isolated session backend A
  │    └─ registers proxy MCP schemas; forwards calls to profile backend
  └─ isolated session backend B ... up to 10
```

Session backend behavior:

1. Start in MCP proxy-client mode.
2. Do not call normal MCP discovery in a way that spawns stdio servers.
3. Fetch an MCP catalog from the owning profile backend.
4. Register identical tool names/schemas locally, e.g. `mcp_magi_archive_*`, `mcp_hyperon_wiki_*`.
5. Proxy handler forwards `tool_name`, arguments, origin profile/session, timeout, and request id to the profile backend.

Profile backend behavior:

- Owns the real MCP server processes and credentials.
- Exposes internal authenticated loopback RPCs such as `mcp.catalog` and `mcp.call`.
- Enforces profile boundaries: a `claudetriad` session backend must not gain `wikiadmin` MCP credentials unless explicitly configured.

## OAuth decision

Split MCP auth from provider auth:

- MCP server auth/credentials: centralized by the profile-backend MCP broker where practical.
- Model/provider OAuth: use cross-process file lock + re-read.

Rationale: Hermes `auth.json` already has `_auth_store_lock()` / `_file_lock()`, and Codex/xAI runtime resolvers already use the pattern of detecting expiry, acquiring the lock, re-reading state, and refreshing only if still needed. Extend and test this pattern for every OAuth provider used by session backends, especially external token-file paths such as Qwen CLI OAuth.

## Required tests before implementation

- Magi broker smoke: two isolated session backends expose and successfully call representative `mcp_magi_archive_*` and `mcp_hyperon_wiki_*` tools through one profile backend.
- MCP duplication regression: fake stdio MCP binds a fixed port/lockfile; 10 session backends in proxy mode must not spawn 10 copies.
- Broker concurrency: 10 isolated sessions issue safe read-only Magi MCP calls; broker bounds/serializes according to server parallel-safety and stays responsive.
- Profile boundary: `claudetriad` session backend cannot proxy into `wikiadmin` MCP credentials by default.
- Provider refresh race: N concurrent session backends encountering expiring tokens produce at most one network refresh and siblings re-read the fresh token.
- SQLite stress remains a gate for same-profile process isolation, but target cap is 10 rather than 16 unless the user later asks for higher.

## Triad process note

Run this kind of architecture change through Claude → Gemini/Codex → Claude resolution before implementation. In the original workstream, Gemini blocked the MCP-disabled/duplicated-MCP options and Codex required explicit scope descriptors, fail-closed reaping, spawn admission control, and stronger tests before coding.
