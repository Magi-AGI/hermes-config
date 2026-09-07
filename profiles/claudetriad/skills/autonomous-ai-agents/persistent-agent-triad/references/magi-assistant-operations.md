# Magi-Assistant Operations

Scope: operational lessons for running the multi-repo/multi-service "magi-assistant" ecosystem — MCP transport-drift auditing, mobile/hardware RC coordination, post-incident operational cleanup, the prod restart / MCP reconnect-hardening runbook, and multi-repo/multi-layer state-audit methodology.

## MCP transport-drift auditing

Trigger: an audit finds service runbooks or one repo have moved from SSE to StreamableHTTP `/mcp`, while another client repo may still construct `/sse` or mark the wrong transport for a required dependency.

### Method
1. Classify docs, local source, GitHub state, and production state separately — never infer prod health from local green tests.
2. Check BOTH sides of each MCP edge: server path/transport (`/mcp` vs `/sse`, auth headers, session-header behavior) AND client transport selection/URL construction.
3. Verify every dependent client config independently — a required connection with a stale `/sse` client can break startup even when sibling connections are already on StreamableHTTP.
4. Prefer the smallest durable patch: change the default configured transport to `streamable-http`, centralize transport→path mapping in one pure helper, add a smoke test proving configured services resolve to `/mcp`, and keep legacy SSE support only if explicitly inert/tested as non-default.
5. When touching MCP auth plumbing, register any local shared-secret headers (e.g. `X-MCP-Local`) with the same log-redaction path used for bearer/API tokens.
6. Verify in two layers: static/local (build + transport-selection smoke + regressions + `git diff --check`) and a non-prod handshake (start the sibling MCP server with a dummy local token and have the client discover tools over `/mcp`).
7. Reviewer quota failures are no-verdict, not approval — surface an explicit gate to the user: waive, wait/retry, or continue read-only only.

### Example non-prod handshake
Start a target MCP server with a dummy token on localhost; run the consuming service's smoke script with dummy env vars (e.g. `<SERVICE>_MCP_URL=http://127.0.0.1:3001`, `<SERVICE>_MCP_TOKEN=<dummy>`), omitting prod/admin credentials; expect a `Connected: true`-equivalent plus discovery of the expected prefixed tool set over `/mcp`. Sibling services can be allowed to intentionally fail on dummy ports if the test is isolating one edge — label that as expected, not a bug.

## Mobile/hardware RC coordination lessons

When resuming a stale non-orchestrator handoff:
1. Re-ground the handoff against live source before routing any packets: `git status --short --branch` + `git log -1 --oneline` per sibling repo, run cheap build/test gates matching the handoff's claims, and read the relevant wiki/card plan if named.
2. Treat handoff claims like "uncommitted fix" or "repo clean" as stale until verified — they can easily be wrong for one sibling repo while correct for another.
3. When hardware is required, separate code plausibility from empirical sign-off — a passing build does not close a hardware-visible bug (e.g. a blank display) until it's actually observed on device.

### RC/hardware verification loop
- Keep temporary debug logs when the RC plan explicitly needs them as evidence (first full frame, delta frame, resync), then strip them only after hardware evidence is captured, ideally in a separate logging-only commit.
- If a process-management tool doesn't reliably capture child/watch output, start the process under a tracked background shell and redirect explicitly:
  ```bash
  STATE=<workstream-state-dir>
  mkdir -p "$STATE/logs"
  exec npm run dev > "$STATE/logs/coordinator-dev-YYYYMMDD.log" 2>&1
  ```
- Verify readiness three ways before asking the user to touch hardware: process still running, port listening, log shows the expected ready line.
- Do a local protocol smoke test if safe (e.g. connect as a WebSocket client with an existing token, expect a handshake-ok message plus initial state, then disconnect) before asking for hardware time.
- If a stale process already owns the target port, kill it before restarting. On Git Bash/MSYS specifically, use `MSYS_NO_PATHCONV=1 taskkill.exe /PID <pid> /F` so `/PID` isn't mangled by MSYS path conversion.

### Build-vs-dev triage
Don't let a type-check-only failure block hardware RC if the dev runner is transpile-only and the runtime smoke passes — but still route a narrow follow-up fix and require the real build gate before merge/readiness. Concrete example of this class of bug: a CJS library exposing a default runtime shape while its `.d.ts` exposes a named type (e.g. `@xterm/headless` v6 `Terminal`) can fail a `private terminal: Terminal`-style annotation under `tsc` even though the dev runner (`tsx`) is fine with the default import at runtime. Prefer a minimal type-only fix (`InstanceType<typeof Terminal>` or a type-only alias) that preserves the runtime import/destructure shape — don't switch to a runtime named import unless a runtime smoke actually proves the module system accepts it.

### Android/WebSocket event-stream caveat
For WebSocket message streams, `MutableSharedFlow(extraBufferCapacity=N)` gives better event semantics than `MutableStateFlow` for rapid frames, but `tryEmit` can still silently drop under buffer overflow. Before treating a drop as blocking, check the protocol's recovery path: if deltas carry a base-sequence number, clients can request a resync on mismatch and dropped deltas may self-heal; a dropped *initial full frame* is more serious since there's often no later delta to trigger a mismatch — verify first-frame handling specifically on hardware. Consider temporary drop-logging during RC and defer heavier backpressure/Channel redesign until evidence shows real loss.

### Reviewer CLI/path pitfalls
Use Windows-native path style (`C:/...`, `E:/...`) for Windows-native reviewer CLIs and their `--add-dir`-equivalent flags — an MSYS-style `/c/...` path may resolve relative to the wrong drive under a Windows-native tool. If a wrapper's multi-dir env var takes multiple paths, separate them with semicolons/newlines, not colons (a Windows path already contains a colon). A `codex exec`-style tool may need a `--skip-git-repo-check`-equivalent flag when the chosen working directory is a coordination root rather than a git repo itself, even if subdirectories underneath are repos. Keep reviewer packets self-contained — don't assume a reviewer can read orchestrator-internal state directories unless explicitly included in its workspace.

## Operational cleanup after prod incidents

When a debugging thread moves from the original fix into operational cleanup (doc drift, credential hygiene, branch retirement, prompt-file policy):
1. Classify local repo, GitHub, production checkout, live services, and wiki/doc cards as separate states — don't infer prod state from local/GitHub state.
2. Run live fact checks before any doc update: service status, endpoint probes, file/script existence, card readback. Redact secrets; print only classifications/counts.
3. For wiki/doc writes, keep the write packet narrow: exact card names, exact old/new scope, a uniqueness/idempotence guard, a fresh readback, byte/count evidence, and cleanup of any remote staging artifact. Don't let a factual correction balloon into broad editorial cleanup.

### Doc-drift correction procedure when docs still reference a retired transport/endpoint
- Probe unauthenticated routes rather than trusting prose (e.g. current transport → 401 unauthenticated; retired path → 404).
- In env-template docs, prefer base URLs with no path if the client appends the path itself; add one note explaining the current transport, why the retired path is gone, and when it was last verified.
- If a runbook claims a helper script exists at a path, verify both the named path and other plausible installed locations before citing it; if genuinely absent and no one asked to create it, correct the doc to say it's absent and point to the direct primitives (systemctl/journalctl/route probes) instead.
- When counting verification hits, distinguish legitimate explanatory mentions of a retired concept from actual stale config lines still in effect.

### Credential-template hygiene in doc/wiki cards containing partial credential fragments
1. Never print or dump the template wholesale — use targeted per-key replacement plus counts/booleans only.
2. Replace value sides with a neutral marker (e.g. `[REDACTED] (already set in prod; do not paste)`) while preserving the key names operators need.
3. Leave genuinely empty keys empty unless explicitly authorized to change semantics.
4. Verify each target key appears exactly once, each value is marker-only, and unrelated corrections on the same page remain intact.
5. Always disclose the revision-history caveat: redacting the current page does not scrub prior revisions — rotation is the real remedy for a genuine credential leak; if rotation is explicitly deferred, record that as a deferred decision, not a blocker.

### Prompt-file / sensitive-file local-only policy without content exposure
1. Audit by filename, size, git-tracking status, ignore rules, backup hash, and archive metadata only — do NOT read/grep/print/summarize file contents unless explicitly authorized.
2. Prefer the narrowest ignore rule matching the chosen policy exactly (e.g. only immediate `.txt` files under a specific directory, leaving nested dirs/other formats as a future explicit choice).
3. For already-tracked sensitive files, use `git rm --cached <explicit paths>` so local copies remain on disk — never use a broad `git add -A` in a repo containing such files; stage the ignore-rule change and removals by exact path.
4. Verify: zero tracked count post-change, local files still present by name/size, both restored and newly-created matching files are now ignored, pre-existing unrelated ignore rules still work, lint/compile gates pass, repo is clean and pushed.
5. State plainly that removing files from the tip does not rewrite git history — don't recommend history rewriting unless a real content-exposure risk is established and explicitly requested.
6. No prod deploy is needed for a pure local-file policy change if prod doesn't consume those files — verify separately if it matters.

### Reviewer closure for this class of commit
Run a small read-only reviewer pass giving reviewers only metadata/diffstat/verification output, never the sensitive content itself. Expected nonblocking caveats (e.g. "the ignore rule only covers direct files and can be bypassed with `git add -f`") are limitations to report, not blockers, when they match the selected policy.

## GM/service prod restart, MCP reconnect hardening, and deploy runbook

Trigger signals: MCP aggregator errors, "Failed to reconnect SSE stream", "Maximum reconnection attempts (...) exceeded", stale `/sse` vs current StreamableHTTP `/mcp` guidance, or any prod deploy/restart touching a multi-service assistant ecosystem (consumer service + dependency services like a bridge/foundry service, a chat-platform service, a wiki service).

### Deploy/restart ordering
1. Discover prod access/runbook from admin docs first, then verify live state over SSH; redact tokens/env/auth headers/credentials.
2. Classify state separately: local repo, GitHub branch, prod repo checkout, systemd service state, live endpoint behavior. Don't infer prod health from local tests or a bare "active" status.
3. Restart dependencies before consumers (e.g. restart the bridge/dependency service before the consumer service); after any dependency restart, restart the consumer too unless it has a verified reconnect-hardening patch already deployed; verify the consumer actually reconnects to *each* dependency, not just that its own process is active.
4. Use credential-free endpoint probes to catch route drift: current transport route should return 401 Unauthorized without auth; a stale/retired route should return 404.
5. Treat any cited runbook helper script as a claim to verify — if missing on prod, either restore it or correct the doc; don't keep citing a nonexistent health-check script.

### MCP reconnect bug class
(Durable, applies to any MCP client built on the standard SDK's StreamableHTTP transport.)
- The transport's internal GET/SSE notification-stream retry budget can exhaust and emit only `onerror` — it does NOT necessarily emit `onclose` afterward.
- Raising the retry-budget number alone is not a real fix: a restarted server can leave the transport holding a stale session id, so recovery actually requires a fresh `Client` + transport handshake, not just more retries of the old one.
- If an `onerror` handler only logs and assumes `onclose` will follow, a "servers" registry can keep showing a server as connected (map membership) while the real connection is degraded — `isConnected()` meaning "still in the map" is not the same as "actually healthy."
- Tool/resource calls after a dependency restart can throw while the consuming service itself remains systemd-active; without an outer reconnect ladder, the service stays degraded until manually restarted.

### Safe reconnect-hardening implementation invariants
1. Install `transport.onclose`/`transport.onerror` handlers BEFORE calling `client.connect(transport)` — the SDK's own Protocol wrapper chains onto handlers installed before connect; installing them after `connect()` silently discards the SDK's own protocol cleanup (pending response handlers, progress handlers, pending notifications, etc.).
2. Use an identity/arming guard in the failure handler: only tear down if `this.servers.get(name)?.transport === transport`. This prevents a failed initial handshake or a stale, already-superseded transport from tearing down a newer, healthy connection.
3. Use a per-server reentrancy guard around the entire failure handler — a liveness probe run from inside the handler can itself call through the same (broken) transport and re-trigger `onerror`, which without a guard can recurse or schedule duplicate reconnect ladders.
4. On `onerror`: run a liveness probe first, and tear down only if the probe actually fails. On `onclose`: tear down definitively (no probe needed).
5. Teardown order matters: remove from the servers registry FIRST → then close at the client/protocol level (with a defensive transport-close fallback) → then schedule the existing outer reconnect ladder. Removing first makes any close-triggered callback inert via the identity guard, while protocol cleanup still runs correctly.
6. Preserve shutdown/cleanup suppression flags — don't schedule a reconnect while a deliberate teardown is already in progress.
7. Keep periodic health-supervision/watchdog work (for catching a silent hang that never even emits a transport error) as a separate follow-up unless the task explicitly includes silent-hang coverage — mixing watchdog work into the event-driven reconnect fix makes the change harder to review/attribute.

### Required regression tests for this class of fix
- terminal SDK `onerror` + failing probe removes the server and schedules exactly one reconnect
- transient `onerror` + passing probe keeps the connection alive
- a failed probe cannot recursively re-enter the failure handler
- `onerror` followed by `onclose` produces exactly one reconnect ladder, not two
- shutdown/cleanup-in-progress flags suppress reconnect
- a stale-session POST failure is covered generically, not just matched against one specific max-retries error string
- late callbacks from an already-superseded/stale transport do not tear down the current healthy connection
- reconnect backoff timing is unchanged by the fix
- installing handlers before `connect()` preserves SDK protocol cleanup — ideally paired with a negative-control test proving that installing them *after* connect loses that cleanup

Regression gate before commit/deploy: reconnect smoke + transport smoke + QA tests + typecheck + build + `git diff --check`.

Prod acceptance is a SEPARATE step from local proof: after explicit user authorization, restart the dependency service alone while the consumer stays live, and confirm the consumer reconnects without a manual restart. Until that's actually observed, report the patch as "locally verified and reviewed," not "prod-proven."

### CP006-style production acceptance runbook (concrete worked example)
1. Preflight before deploy: confirm all services `active/running`, prod tracked tree clean, local branch exactly N commits ahead of the deployed commit (e.g. `HEAD...origin/main` = `0 1`), and route probes still match current transport expectations. Leave pre-existing untracked backup files alone and report them as left alone, not staged.
2. Deploy only the target service: fast-forward the prod checkout to the reviewed commit; run the FULL prod-side gate before restarting (reconnect tests, transport tests, QA tests, typecheck, build, `git diff --check`).
3. Verify the restart: startup log should show the new commit hash, normalized dependency URLs (no stale path), expected tool counts per dependency, total tool count, a version-ready banner, and a successful smoke action. If a tight log-time-window filter misses startup lines, check the raw unit logs before assuming the restart failed.
4. Run the actual acceptance test: restart the dependency service alone while the consumer stays live; capture the consumer's PID before/after and require it to stay unchanged (i.e. it wasn't restarted); expected log sequence is roughly: error on dependency → failed-liveness-probe (scheduling reconnect) → reconnecting-in-Nms → connected → reconnected — all without manually restarting the consumer.
5. Stabilization window: wait longer than the known transient-disconnect cadence (five-plus minutes was useful in this case), then require zero occurrences of "Maximum reconnection", "Failed to reconnect", and error-level log lines. A benign post-fix "stream disconnected" warning immediately followed by "still responsive after transport error — keeping connection" is expected behavior, not a failure; a true silent-hang watchdog remains a separate follow-up item.

### Live-session freeze gate
If told a live session is about to start, STOP maintenance/deploy work immediately and leave prod in the best already-verified state. Do not squeeze in "one more" deploy, branch cleanup, doc write, or acceptance test. Report only the current safe operating state and the single operational caveat needed during play (e.g. "if reconnect hardening isn't yet deployed/proven, remember: after any dependency restart, manually restart the consumer and verify its connections"; if only logging/config cleanup landed, say explicitly that it fixed diagnostics but not actual reconnect behavior). Preserve remaining tasks in tracked state/todos for after the session rather than continuing opportunistically.

### Config/log drift cleanup procedure
(E.g. a startup log still prints a stale endpoint path while route probes show the current transport is actually in effect.) Distinguish **raw config logging** from **effective client URL construction** before touching code.
1. Inspect source locally first: does the startup log just print raw config (which can be stale even when unused), and does the actual client construct its request URL via absolute path resolution (e.g. `new URL('/mcp', baseUrl)`) that discards a stale configured path segment regardless of what's logged?
2. On prod, classify env URL values without printing secrets — for each relevant service env source, print only scheme/netloc/path for the URL keys in question; also check any tmpfs/drop-in env override files (which take precedence) before editing the persistent `.env`.
3. If the stale path is only in a persistent env file, back it up server-side, edit only the target URL key, restart the affected service, and verify both the corrected startup log and the route probes. Never print tokens, shared secrets, or full env lines.
4. Verify with counts, not eyeballing: stale-startup-line count should drop to 0, the new expected base-URL line should appear exactly once for the new process, connection/tool counts should return to expected values, and a short post-restart error scan should be clean.
5. Record explicitly whether the fix was a config/service-restart-only change or an actual code deployment — a corrected raw URL log does NOT by itself prove reconnect-hardening code is deployed.

### Runbook/doc publication pattern for operational lessons like this
Prefer a narrow single-page runbook note over broad documentation cleanup — publish via the established writer lane; use exact anchors with uniqueness/idempotence checks (a bounded regex anchored on a unique bold lead-in is acceptable when literal byte-exact matching is fragile, e.g. due to HTML-entity encoding); for an incident-acceptance update, REPLACE the old guidance in place rather than appending a second paragraph, and verify old-marker count is 0, new-marker/commit count is 1, and heading/anchor counts stay at 1; embed compact operational evidence only (commit hash, UTC acceptance time, PID-unchanged confirmation, key log lines, zero-count error scan) rather than a full incident narrative; verify the write with a fresh readback after the write, and keep unrelated drift (other stale doc mentions, missing helper scripts, unrelated config cleanup, unrelated policy work) out of the narrow note unless separately authorized.

## Multi-repo/multi-layer assistant-ecosystem state audit methodology

Applies whenever asked for the state of a multi-service/multi-repo assistant ecosystem spanning docs/admin cards, several sibling repos, GitHub PR history, and live production services.

### Core lessons
1. Triangulate docs, local code, GitHub, and prod as FOUR separate states. Treat admin/doc cards as operational intent, local checkouts as developer state, `origin/main` as source-of-truth code state, and live services as a state that must be verified explicitly — never infer prod health from local green tests.
2. Look for documentation drift as a root cause of "basic" operational failures — stale runbooks/checklists (old endpoint paths, old service names/ports, old preflight policy) often explain failures even when the current code is actually healthy.
3. Classify each sibling repo's state before reading its behavior: branch, tracking branch, ahead/behind/gone status, untracked files, recently merged PRs. A clean typecheck on a stale or orphaned branch is not evidence the deployed/current service is healthy.
4. Separate independent pipelines explicitly (e.g. live capture vs offline recovery vs post-session QA) — each can be healthy or broken independently; verify the specific one the user actually cares about.
5. Run cheap local gates (typechecks, available smoke/integration tests) but explicitly label them as local-verification-only, not production proof.
6. Never expose secrets from admin cards/config while auditing — redact values, report only variable names/endpoint shape/operational effect.
7. If the tool/time budget runs out mid-audit, produce an explicit interim-status report: what was inspected, what was verified, what remains unverified, and which findings are local-vs-doc-vs-prod. Do not imply full completion.
8. Use handoff/incident cards as an issue map, but read enough of the surrounding thread to avoid reporting a stale preliminary root-cause as final — cards often describe a bug in stages (initial theory, residual bug, later superseding root cause). Then confirm the named fix actually landed in source/PR history, don't just trust the card's narrative.
9. Redact config while preserving operational shape when reporting — e.g. `guildId=[REDACTED]`, `hasToken=true/false`, `mcpUrl path=/mcp` — and label whether the inspected config was dev/local vs prod.
10. In an orchestrator/lead-model split, have the lead model author the user-facing report for a read-only audit while running in a no-write/plan/read-only posture; if it emits tool-mode boilerplate or can't call its own file tools, strip that transport noise before relaying and add mechanical notes about what was actually verified.
11. Keep local verification claims exact — list the specific scripts/commands and their exact outcomes. If a wrapper can't launch a build tool on a given OS, retry through the shell/environment that actually owns that tool before recording "tool X is unavailable" as a fact — the durable lesson is "retry through the owning environment," not a false negative capability claim.
12. Audit BOTH sides of a transport/protocol migration (e.g. SSE→StreamableHTTP): check every server AND every dependent client/aggregator — a server can already expose only the new transport while a downstream consumer still constructs the old path. Include a smoke test proving the consumer can actually list/call the expected tool set, not just that each server process starts. (Overlaps with the transport-drift section above; keep both perspectives — this frames it as one audit dimension among many, the transport-drift section gives the full dedicated procedure.)
13. Treat a "preflight required" claim as a product/ops policy question, not just a code-presence question — verify whether a preflight step is mandatory, soft-fail-only, or advisory (e.g. does a start command only block after a *recent failed* preflight, and proceed silently when no preflight was ever run?), and report that precisely before proposing a behavior change.
14. When an integration test requires an externally-started sidecar process, actually start it with test-only tokens/ports, wait for its readiness line, run the test, then kill the temporary process and confirm clean git status afterward. A raw connection-refused error from the test alone only proves the sidecar was absent — it doesn't prove the integration itself is broken.

### Suggested audit table structure

| Layer | Evidence to gather | Typical finding |
|---|---|---|
| Admin/doc cards | outline, updated date, checklists, endpoint paths, open handoffs | stale runbook or unresolved handoff |
| Local repos | branch/status, untracked files, package scripts, typecheck/test results | stale checkout or local WIP |
| GitHub | merged/open PRs and head branches | code fixes landed after docs were written |
| Production | systemd status, deployed SHA, redacted config, service logs | deployment/config drift |

Reporting rule: end with prioritized next actions grouped by ownership (docs/runbook updates, local repo cleanup, production verification, remaining engineering work). Keep unresolved items explicit rather than converting them into a vague "likely fixed" claim.
