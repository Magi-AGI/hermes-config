# Wiki MCP Profiles and Auth Verification Notes

Session-derived pattern for business wiki MCPs used from Hermes, the current agy-backed Gemini reviewer lane, and Claude Code. Historical notes may mention the retired Gemini CLI, but new claudetriad reviewer dispatch uses Antigravity `agy`.

## Auth verification

- Do not treat `health_check` as proof of authentication; some wiki MCP health checks are public/no-auth by design.
- Verify with a real read call that requires credentials, for example:
  - `get_card(name: "Home", max_content_length: 1000)`
  - `search_cards(query: "Main", search_in: "name", limit: 1)`
- Tool discovery is still useful (`hermes mcp test`, `claude mcp list`), but it proves connection/schema discovery rather than application auth. The current agy-backed Gemini lane has no `gemini mcp list` equivalent; keep agy packets self-contained instead of relying on MCP tools.

## Credential key pitfall

- Local stdio wiki MCP servers expect `MCP_USERNAME` and `MCP_PASSWORD`.
- If an older config uses `MCP_PASS`, the server may connect/discover tools but fail authenticated calls with `HTTP 401 Invalid credentials`.
- When one client works and another fails, compare env key names and secret fingerprints/lengths across configs without printing values.

## Clean local MCP installs

When hosted MCP tools have updated but local stdio repos may be stale:

1. Inspect existing repos for dirty work and do not reset them if they contain uncommitted changes.
2. Clone clean agent-owned copies under Hermes state, e.g. `~/AppData/Local/hermes/mcp-servers/<repo>`.
3. Run dependency install there (`bundle install` for these Ruby MCP servers).
4. Repoint Hermes and Claude configs to the clean clone paths. For the current agy-backed Gemini reviewer lane, do not assume MCP config parity: agy has no MCP allowlist/list command, so pass source/diff bundles by file path and `--add-dir` instead.
5. Verify with both tool discovery and authenticated data calls.

## Profile split

Recommended Hermes profile classes:

- `wikireader`: read/search/inspect only.
- `wikieditor`: content creation/update/upload but no delete/restore/admin backup/rename.
- `wikiadmin`: full surface and, eventually, deployment/admin credentials only.

Use `mcp_servers.<server>.tools.include` to whitelist tools per profile; disable MCP utility surfaces with `tools.prompts: false` and `tools.resources: false` when not needed.

Useful verification: `hermes --profile <profile> mcp list` shows selected tool counts and is better than `hermes mcp test` for confirming filters.

## Desktop/new chat behavior

- Profiles are startup/session-level isolation. Do not assume you can safely change profile mid-chat.
- For the Desktop/visual UI, set the sticky profile before creating a new chat (`hermes profile use <profile>`) unless the UI exposes an explicit profile chooser.
- Claude Code and the agy-backed Gemini reviewer lane have their own CLI settings and permissions; they are not automatically inherited from Hermes profiles. Build separate worker/config variants if worker privilege separation is required.
