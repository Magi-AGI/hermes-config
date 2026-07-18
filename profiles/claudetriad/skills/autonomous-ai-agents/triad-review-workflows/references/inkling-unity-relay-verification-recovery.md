# Inkling Unity relay verification recovery

Use this reference when a Unity simulation checkpoint needs runtime/editor verification but the usual Claude-mediated Unity MCP path is unavailable or ambiguous.

## Durable lessons

- Treat Unity verification states separately:
  - **source/static checks**: `git diff --check`, serialized scene/asset grep, source invariants;
  - **Unity compile/editor checks**: `Unity_RunCommand`, Test Runner, console logs;
  - **playtest/visual checks**: actual scene behavior or screenshots.
  Do not report runtime-green from source/static checks alone.
- If batchmode Unity cannot open the project because it is already open, do not keep retrying batchmode. Use the live editor relay or ask for an editor/relay restart gate.
- If Hermes does not have a native MCP server entry for the target Unity project, the relay can be probed ad hoc over stdio JSON-RPC:
  - executable: `C:/Users/Lake/.unity/relay/relay_win.exe`
  - MCP mode: `--mcp`
  - Inkling project path must be the Unity `Assets` path: `E:/GitHub/Magi-AGI/Inkling/Inkling/Assets`
  - initialize, send `notifications/initialized`, then call `tools/list` and `tools/call` with `Unity_RunCommand` / `Unity_GetConsoleLogs`.
- A successful `initialize` / `tools/list` only proves the MCP wrapper started. It does **not** prove Unity editor command execution is healthy. The live editor side can still have a stale/missing named pipe.
- If `Unity_RunCommand` reports repeated named-pipe `ENOENT` for a `\\.\pipe\unity-mcp-*` path, record runtime verification as blocked and ask for a Unity editor/relay restart before claiming compile/test evidence. Capture the failed probe as evidence, but do not persist a negative claim that Unity MCP is broken in general.
- Keep no-edit verification scripts and raw JSON outputs under the triad checkpoint/scripts directory, not in the repo, so verifier attempts do not dirty Unity assets.
- When Unity runtime verification is blocked, reviewer packets should explicitly label the result as **blocked**, include source/static evidence separately, and ask reviewers whether the missing Unity compile/test is a blocker and what exact batch should run after relay recovery.

## Minimal direct MCP probe shape

```python
import subprocess, json, threading, queue, time

p = subprocess.Popen([
    'C:/Users/Lake/.unity/relay/relay_win.exe',
    '--mcp',
    '--project-path', 'E:/GitHub/Magi-AGI/Inkling/Inkling/Assets',
], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
   text=True, encoding='utf-8', errors='replace', bufsize=1)

# Start stdout/stderr reader threads into queues.
# Send initialize:
# {"jsonrpc":"2.0","id":1,"method":"initialize", ...}
# Send notifications/initialized.
# Call tools/list.
# Call tools/call with name Unity_RunCommand and arguments {"Code": code, "Title": title}.
```

Use this as a recovery pattern, not as a replacement for normal configured MCP tools when they are available.
