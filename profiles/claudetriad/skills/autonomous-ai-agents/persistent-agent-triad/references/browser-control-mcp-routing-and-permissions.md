# Browser Control MCP Routing and Permissions

Scope: which browser/automation lane to use and when (Firefox vs Chrome, Playwright vs live browser-control), the three independent preconditions for the Firefox-extension-based Browser Control MCP path, and generic (non-browser) MCP connector permission handling in headless/triad runs.

## Firefox-over-Chrome routing preference

Stable user preference: Lake uses Firefox and has explicitly corrected the assistant for reaching for Chrome. Do not launch Chrome, attach to Chrome, or trigger Chrome remote-debugging setup merely because a generic browser-automation tool defaults to Chrome — only do so if Chrome is explicitly requested.

### Routing order
1. Simple docs/current-page lookup → prefer direct terminal HTTP fetches or existing local files/logs. Avoid opening any browser at all.
2. A triad task that genuinely needs browser interaction → route it through the lead-model's browser-control lane (e.g. Claude has its own browser-control access).
3. Desktop/browser UI interaction on Lake's machine → target Firefox with desktop control; avoid switching to Chrome unless Lake explicitly okays it.
4. OAuth/admin/security prompts → do not automate hidden browser/security prompts blindly. Tell Lake what prompt to expect, use the browser/app already in their workflow, and wait for explicit approval.

### Known pitfall
A generic `browser_exec`-style tool may try to launch Chrome and ask for remote-debugging permission by default. If that happens, stop using that path for routine docs lookups — use terminal fetches or the Firefox/lead-model routing instead. If a browser path genuinely cannot run without launching Chrome, say so explicitly and offer a Firefox/Claude/manual alternative rather than silently opening Chrome.

## Playwright vs browser-control MCP — pick the right tool

Distinguish two different activities:
1. **CI-style automated verification** — running an existing repo test command that happens to use Playwright is fine when the checked-in test suite is the intended verification target.
2. **Live web-app access / UI dogfooding / browser inspection** — route this through the browser-control MCP lane (e.g. via Claude Code). Do not substitute your own Playwright/browser automation for live web-app access unless explicitly asked.

If corrected for using Playwright, stop and clarify whether it was only meant as a checked-in automated test; don't resume Playwright use after the correction unless explicitly asked for CI-style regression coverage.

Suggested packet wording for future reviewer/writer packets involving a live web app:
```text
If browser/UI access is needed, use Claude's browser-control tools; do not use Playwright as the live dogfood path unless Lake explicitly approves. Existing repo Playwright tests may be run only as CI-style regression tests when they are part of the requested verification set.
```

## MCP connection vs Claude Code tool permission are separate gates

Core mechanism: a browser-control MCP server can be installed and connected while its tools are still blocked by Claude Code's per-run permission layer. `claude mcp list` showing the server "connected" only proves the MCP-server side; it proves nothing about a per-run tool-permission grant, and (for a Firefox-extension-based browser-control server specifically) nothing about whether the browser extension's WebSocket is actually open.

### Full precondition list for a Firefox-extension-based Browser Control MCP path — THREE separate, independently-failing conditions
1. MCP server connected (`claude mcp list`).
2. Claude Code tool permission granted for the specific `mcp__browser-control__*` tools for this run.
3. The browser extension's WebSocket connection is actually open (not just the extension installed).

`--chrome` enables Claude Code's own Chrome integration; it is a *different* lane from a Firefox-based Browser Control MCP server and does **not** grant that MCP server's tools. Do not add `--chrome` unless the Chrome lane specifically is wanted — for a Firefox-based MCP path, omit it entirely.

### Recommended launch pattern
For a scoped headless/print-mode live browser test where packet/report files live outside the target repo's own working directory:
```bash
claude -p \
  --max-turns 40 \
  --output-format json \
  --allowedTools 'Read,Write,Bash(sleep *),mcp__browser-control__*' \
  --add-dir "<triad-checkpoint-dir>" -- \
  "Read <packet.md> and execute the scoped Browser Control MCP test. Wait at least 20 seconds before the first MCP call. Do not use --chrome or launch Chrome."
```
Keep every CLI flag before the `--` separator; everything after it is prompt text. If the wildcard `mcp__browser-control__*` permission is rejected, enumerate only the specific tools needed (e.g. `mcp__browser-control__get-list-of-open-tabs`, `mcp__browser-control__open-browser-tab`). Pass any directory holding prompt/report files via `--add-dir <dir>` or Read/Write may be denied there.

### Recovery when permission-gated
1. Do not keep retrying the identical command.
2. Confirm which layer actually failed: MCP-connected-but-not-permitted vs extension-WebSocket-not-open vs Claude capacity/quota.
3. If continuing headless, relaunch with a narrow `--allowedTools` list plus the exact `--add-dir` needed.
4. If Lake wants visibility, reveal/focus the terminal and run interactively from the narrow repo/workstream directory, approving only the scoped browser-control tools.
5. Don't use broad bypass permissions just to clear a browser-control prompt unless a separately reviewed gate explicitly authorizes that risk.

### Extension-layer troubleshooting
If tools return `WebSocket is not open`, fix the browser-extension layer, not the MCP layer — open Firefox, enable the Browser Control MCP extension, verify `EXTENSION_SECRET`, make sure the extension's configured Ports field includes the server's port/range (commonly `8089, 8090, ... 8098`), wait at least ~20 seconds, then retry the same packet.

### Capability gap
Browser Control MCP may expose only tab/content/script tools, no screenshot tool. If screenshots are a hard requirement, ask before switching lanes; otherwise collect DOM/text/JSON evidence and state the screenshot gap explicitly rather than silently omitting visual proof.

### Reporting language
Be precise about which layer failed, don't collapse them into a vague "browser unavailable":
- `browser-control MCP connected but tool permission not granted` (Claude Code permission/allowlist problem) — NOT "browser-control unavailable" or "Chrome unavailable".
- `WebSocket is not open` (Firefox extension/secret/port connection problem).
- `session limit` / 429 before any tool call (capacity problem, unrelated to browser-control).
- If a run stops before navigation: state explicitly that no browser tab was opened and no dev/prod/site state was touched.

## Generic (non-browser) MCP connector permission prompts in headless triad runs

Applies to Gmail/Drive/Composio/other MCP-backed source-pull lanes, not just browser control.

Core mechanism: connector OAuth being "connected" is not the same as per-tool permission being granted for a headless agent run. Headless/print modes may fail with messages like `Claude requested permissions ... but you haven't granted it yet`, `a tool required the "mcp" permission that headless mode cannot prompt for`, or a silent consent-gate timeout with no visible prompt. Don't keep retrying the same headless command, and don't switch to broad bypass permissions by default.

### Recommended recovery
1. Stop headless retries if a tool explicitly says not to retry/reroute — wait for a fresh instruction.
2. Reveal the terminal pane before starting the interactive agent so the user can see trust/MCP prompts.
3. Launch from the narrow workstream/target-repo directory, not from a drive root — starting from `/` or `C:\` can cause the agent to ask to trust the entire workspace.
4. Use a file-path packet (name the absolute packet path in the prompt) rather than piping stdin.
5. Approve only read/search tools for read-only source pulls; a one-time approval is safest. If the same read/search tool repeats many times, "always allow in this conversation" is acceptable — do NOT choose a persist-to-settings option unless explicitly authorized.
6. Deny shell/write/side-effecting tools (bash-exec, send, label, share, trash, etc.) in a read-only source pull; tell the agent to produce a partial/no-verdict result from what it already collected instead.
7. Capture the final structured review/checkpoint block and any raw JSON/log path; if the run stops at a TUI prompt, capture the pane/log before summarizing.
8. Treat background-watcher notifications (regex hits on "MCP", "approve", "Do you trust") as hints, not live prompts — poll the actual session/process status before acting; if it's already `exited`/`killed`, tell the user it's stale rather than re-approving a dead lane. Don't mistake a match inside an already-completed review body (e.g. `verdict: approve_with_notes`) for a live permission prompt.

### Approval-policy shape
For an interactive TUI-based agent doing a read-only source pull: approve workspace trust only for the narrow target directory, one-time-yes for search/multi-execute tools (conversation-only-allow if repeated), no for remote-bash/shell tools, no for any persistent-settings write.

### Reporting vocabulary
Keep these distinct and don't blur them into a general workflow claim:
- `connected` = connector appears configured/authenticated.
- `permission-gated` = connector exists but this agent run lacks tool approval.
- `partial` = some metadata/results collected but content/search was blocked or denied.
- `no_verdict` = reviewer lane did not produce a complete result block.
