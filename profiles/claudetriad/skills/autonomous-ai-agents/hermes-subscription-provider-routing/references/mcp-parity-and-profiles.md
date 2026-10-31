# Local MCP parity and privilege-separated profiles

Read this when local stdio MCP servers lag the hosted tools the user uses, when one client authenticates
to the wiki MCP and another gets `401`, or when setting up reader/editor/admin Hermes profiles.

## Refreshing stale local MCP installs

Hosted MCP sign-in/discovery and local stdio installs are separate lanes; local tool lists lag hosted
schemas after updates.

1. Inspect existing local MCP repos for dirty work. If they have uncommitted changes, leave them alone
   (never reset in place).
2. Clone clean, agent-owned copies under Hermes state and install there:
   ```bash
   base="$HERMES_HOME/mcp-servers"; mkdir -p "$base"
   git clone --branch main https://github.com/Magi-AGI/magi-archive-mcp.git "$base/magi-archive-mcp"
   git clone --branch main https://github.com/Magi-AGI/hyperon-wiki-mcp.git "$base/hyperon-wiki-mcp"
   bundle install --gemfile "$base/magi-archive-mcp/Gemfile"
   bundle install --gemfile "$base/hyperon-wiki-mcp/Gemfile"
   ```
3. Repoint clients at the clean clones: Hermes `config.yaml`
   (`mcp_servers.<name>.command/args/env.BUNDLE_GEMFILE`) and Claude Code `~/.claude.json` (root
   `mcpServers.<name>`). The `agy` lane has no MCP allowlist or `mcp list`; don't build it on MCP. Give
   it self-contained packets and filesystem bundles via `--add-dir`.
4. Keep the required MCP env credentials in each client config. Local stdio servers authenticate
   headlessly, so no browser sign-in popup is expected.
5. Verify discovery (`hermes mcp test <name>`, `claude mcp list`) **and** an authenticated data call.

## Proving authentication

- `health_check` is not proof: some wiki MCP health checks are public by design.
- Use a read that needs credentials, e.g. `get_card(name: "Home", max_content_length: 1000)` or
  `search_cards(query: "Main", search_in: "name", limit: 1)`.
- Local wiki MCP servers expect `MCP_USERNAME` and `MCP_PASSWORD`. An old `MCP_PASS` key connects and
  discovers tools but fails calls with `HTTP 401 Invalid credentials`.
- When one client works and another doesn't, compare env key names and secret fingerprints/lengths
  across configs without printing values.

## Class-of-use profiles

Expose business credentials only when needed, by profile rather than in-chat discipline:

- `wikireader`: read/search/inspect tools only.
- `wikieditor`: read plus create/update/append/find-replace/upload; no delete/restore/admin
  backup/rename.
- `wikiadmin`: full surface and, later, deployment/admin credentials; used in a fresh session for rare
  admin/deploy work.

Setup: `hermes profile create <name> --clone --description ...`, then whitelist per server with
`mcp_servers.<server>.tools.include`; turn off unneeded MCP utility surfaces with
`tools.prompts: false` and `tools.resources: false`. Check filters with
`hermes --profile <name> mcp list` (shows `17 selected`, `all`, ...); `hermes mcp test` probes the raw
server and lists everything.

Profiles load config, env, MCP tools, skills and memories at session start. Don't promise a mid-chat
switch as a safe escalation: start a new chat under `wikiadmin` and switch back afterwards. In the
Desktop UI, set the sticky profile (`hermes profile use <name>`) before opening a new chat unless the
UI has a profile picker.

Hermes profiles don't scope external CLI workers. Claude Code and `agy` read their own configs and
permission gates, so equivalent separation needs separate worker scripts or CLI config variants; for
`agy` the read-only gate is `--mode plan --sandbox` with an explicit workdir and `--add-dir` scope.
