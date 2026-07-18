# Unity MCP control-room pattern (LedgeBoardGame UI session, 2026-07-04)

Use this as a concrete pattern when Hermes is coordinating a persistent coding/design loop for a Unity project and Unity MCP routing is uncertain.

## Durable lessons

1. **Probe the agent-owned MCP route before reinstalling tools.** If Claude Code has a pinned Unity relay MCP server (for example `unity-<project>` using `relay_win.exe --mcp --project-path <Project>/Assets`), run a read-only Claude Code print-mode probe with a narrow allowed-tool list before changing Unity packages or restarting the editor.

   Example shape:

   ```bash
   cat cp001-unity-mcp-probe.md | claude -p \
     --output-format json \
     --max-turns 6 \
     --allowedTools 'mcp__unity-ledgeboardgame__Unity_GetConsoleLogs' \
     > cp001-claude-result.json
   ```

2. **Treat Claude Code as the Unity MCP bridge when Hermes native tools are not yet in the current catalog.** Hermes can add/test a native MCP server during the session, but the newly discovered `mcp_<server>_*` tools usually require a new Hermes session or MCP reload before appearing as first-class tools. Until then, route Unity MCP calls through the already-running Claude Code session.

3. **Use a read-only console-log checkpoint as the first Unity health gate.** Ask Claude to call `Unity_GetConsoleLogs`, summarize `errorCount`, warning count, and exact errors, and end with a `TRIAD_CHECKPOINT`. This verifies MCP routing and Unity compile state without repo writes.

4. **Prefer relay-based project-specific Unity MCP entries when available.** In this session, `unity-ledgeboardgame` via Unity relay was healthy even though a project-scoped `UnityMCP`/`mcp-for-unity` entry failed. Do not immediately generalize the failing server into a tool limitation; use the working route and record the failing route as a local troubleshooting item only.

5. **Persist control-room state outside the repo.** Store session handles, MCP route, console-log evidence, and next questions under the profile triad state directory, e.g. `~/AppData/Local/hermes/profiles/<profile>/triads/<workstream>/state.json`, rather than editing the Unity repo from Hermes.

## Minimal Unity MCP probe packet

```text
You are Claude Code, acting as the implementation agent for the <project> UI workstream. Hermes is the control-room relay. This is a READ-ONLY probe; do not edit repository files or Unity assets.

Project: <absolute project path>
Unity MCP server to use: `<unity-server-name>`

Task:
1. Use Unity MCP tool `Unity_GetConsoleLogs` from `<unity-server-name>`.
2. Determine whether the Unity editor currently appears compile-clean. If logs include errors, list exact error lines.
3. If the MCP call fails, report exact tool/error details and likely next troubleshooting step. Do not fix or reinstall anything in this probe.

End with:
TRIAD_CHECKPOINT
status: ready_for_review | blocked
task: Unity MCP console-log probe
summary: ...
compile_clean: yes | no | unknown
mcp_server: <unity-server-name>
errors:
  - ...
next_intended_action: ...
END_TRIAD_CHECKPOINT
```

## Hermes native MCP add/test shape

When the user wants Hermes itself to connect to Unity, add the working relay server to the active profile and test it:

```bash
printf 'Y\n' | hermes --profile <profile> mcp add <unity-server-name> \
  --command 'C:/Users/<user>/.unity/relay/relay_win.exe' \
  --args --mcp --project-path '<Project>/Assets'

hermes --profile <profile> mcp test <unity-server-name>
```

Then tell the user that a new Hermes session or MCP reload may be needed before the native tools appear in the tool catalog.
