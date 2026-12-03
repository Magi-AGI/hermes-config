---
name: claude-code-browser-control
description: "Use when Claude Code needs Firefox MCP browser control."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows]
metadata:
  hermes:
    tags: [claude-code, mcp, browser-control, firefox, automation]
    related_skills: [claude-code, hermes-agent]
---

# Claude Code Browser-Control MCP

Use this skill when a task asks whether Claude Code can use browser control, or when launching Claude Code with browser-control MCP tools.

## Verified host setup

- Claude Code CLI: `claude` at `C:/Users/Lake/.local/bin/claude`.
- Browser-control MCP is registered at Claude **user** scope in `C:/Users/Lake/.claude.json`.
- Server command: `node E:/GitHub/browser-control-mcp/mcp-server/dist/server.js`.
- Backing repo: `E:/GitHub/browser-control-mcp`.
- Browser path: Firefox extension over WebSocket; no Chrome needed.
- The MCP drives Lake's real logged-in Firefox profile, not an isolated profile.

## Safe launch pattern

Grant only the browser tools the task needs. Example read-only tab probe:

```bash
claude -p "List open tabs only; do not read page contents." \
  --allowedTools "mcp__browser-control__get-list-of-open-tabs,Bash(sleep:*)"
```

Known tool names include:

- `mcp__browser-control__open-browser-tab`
- `mcp__browser-control__close-browser-tabs`
- `mcp__browser-control__get-list-of-open-tabs`
- `mcp__browser-control__get-recent-browser-history`
- `mcp__browser-control__get-tab-web-content`
- `mcp__browser-control__reorder-browser-tabs`
- `mcp__browser-control__find-highlight-in-browser-tab`
- `mcp__browser-control__group-browser-tabs`
- `mcp__browser-control__download-url-in-browser`
- `mcp__browser-control__execute-script-in-tab`

## Rules

- Treat tab listing, page-content reads, history reads, downloads, and script execution as access to Lake's real browser state.
- Do not read authenticated tabs, browser history, or page contents unless Lake explicitly authorizes that specific scope.
- Do not use browser-control MCP for employer/job application forms unless the user explicitly authorizes it; prefer pasted form questions when that boundary is set.
- Prefer Firefox/browser-control over Chrome for Lake.
- Keep `--allowedTools` as narrow as possible; never use broad MCP/tool grants for convenience.

## Routing priority

- When a task needs a real browser — a logged-in session, a page the user already has open, or live site
  interaction — route it through this lane first. Hermes' own generic browser tool drives a separate
  agent-owned browser that cannot see Lake's logged-in Firefox state, so it returns blank/signed-out
  pages and tempts a redundant login.
- Use the existing user-scoped registration. Check `claude mcp list` for server status; do not print `claude mcp get` output or configuration files into a transcript, because they can include extension secrets. A connected server is not proof of an attached browser. With the user's authorization, call `get-list-of-open-tabs`, report only whether the intended origin was found, then check the requested signed-in control on that tab. Distinguish server startup, extension attachment and authenticated-page verification; do not infer a logout from a transport failure. See `persistent-agent-triad/references/windows-and-mcp-permissions.md` for per-run permissions.
- Use `computer_use` desktop control only when this lane genuinely cannot serve the need (e.g. the MCP
  exposes no screenshot tool, or a verified gate failure can't be cleared), and say which gate failed.
- Never drive a fresh login or re-auth to work around a lane choice; use the session already open, or ask.
- The advantage asserted here is session identity (Lake's real Firefox profile), not a general reliability
  or auth guarantee. Other browser MCPs may have entirely different session and auth behavior.

## Retry behavior

The first call after server start can fail with `WebSocket is not open` while the extension reconnects. Retry a few times with about 20 seconds between attempts before declaring failure. The server defaults to port `8089` and walks upward if occupied.

## Verification record

Verified through both raw MCP handshake and delegated/headless Claude Code print mode: server reported `BrowserControl 1.5.1`, protocol `2024-11-05`, and the Claude Code path successfully round-tripped to live Firefox with `get-list-of-open-tabs`.
