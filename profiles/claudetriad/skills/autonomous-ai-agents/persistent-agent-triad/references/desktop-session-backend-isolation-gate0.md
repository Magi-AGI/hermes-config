# Desktop Session Backend Isolation — Gate 0 Evidence Pattern

Use this reference when a Hermes architecture plan must pass a pre-implementation spike/test gate before production code changes.

## When to use

Apply this after a triad-reviewed implementation plan is marked ready but before starting feature work, especially for Desktop/backend isolation, MCP broker/proxy work, OAuth refresh races, or process reaper safety.

## Pattern

1. Create a dedicated evidence workspace under the workstream state directory:

```text
<profile>/triads/<workstream>/gate0/
  scripts/
  logs/
  work/
  reports/
```

2. Prefer deterministic harnesses over production edits. Gate 0 may create scripts/spikes/evidence, but should not implement the final feature.
3. Use live authenticated calls only where they validate a required external integration, and record sanitized summaries rather than secrets or raw credentials.
4. Keep a single report file that links every raw JSON log and states PASS/FAIL per gate.
5. Stop after the evidence report unless the user explicitly approves implementation.

## Useful Gate 0 checks from this session

### SQLite same-profile stress

- Run 10 and optionally 16 worker processes against a temp `state.db`.
- Each process opens its own `SessionDB` connection.
- Verify message counts, FTS/search correctness, WAL mode, worker exit codes, and p95/p99 write latencies.
- Do not use the user's live profile DB.

### MCP registry fidelity

- Avoid live MCP credentials for static schema checks.
- Use fake MCP tool/server objects but exercise the real `tools.mcp_tool._register_server_tools` path.
- Assert actual Hermes MCP registry shape:
  - tool name: `mcp_<sanitized_server>_<sanitized_tool>`
  - schema key: `parameters`
  - toolset: `mcp-<server>`
  - raw server-name aliases map to `mcp-<server>`
- Verify include/exclude filters, utility tool gating, collision skips, and exact tool provenance.
- The proxy/broker catalog may wrap transport metadata, but the embedded model-facing tool-definition object must remain the native registry object.

### Provider OAuth refresh race

- Use temp auth homes and monkeypatch fake refresh functions; never hit real provider endpoints.
- For `openai-codex` and `xai-oauth`, 10 processes noticing an expired access token should collapse to exactly one refresh call via auth-store lock + re-read.
- For external credential-file providers such as Qwen, use a negative-control race to verify whether they actually have provider/file-specific lock + re-read.
- If Qwen/external-file refresh fans out or hits Windows file-replace contention, record it as a conditional blocker only when that provider is enabled for session backends.

### MCP broker/concurrency spike

If production broker code does not exist yet, split G0.3b into:

1. Live substantive MCP smoke with real tools, e.g. `magi-archive search_cards` and `hyperon-wiki search_cards`.
2. A fake broker concurrency harness that proves the intended contract:
   - two session clients fetch catalog and call proxied tools;
   - session clients do not spawn duplicate MCP servers;
   - broker down returns `broker_unavailable`;
   - queue timeout is distinct from transport failure;
   - mutating MCP calls are not auto-retried;
   - cross-server calls do not starve;
   - same-server calls serialize and expose queue wait;
   - non-MCP work continues while MCP calls queue/run.

### Backend registry/reaper safety

Use a fake process table; do not kill real processes in Gate 0. Required fail-closed cases:

- registry path is Electron-root runtime path, not profile `HERMES_HOME`;
- corrupt registry is ignored safely;
- dead PID is pruned;
- PID reuse/start-time mismatch is not killed;
- install-root mismatch is not killed;
- owner nonce mismatch is not killed;
- env-only owner marker is insufficient;
- missing observable nonce fails closed;
- unreadable cmdline fails closed;
- manual `hermes dashboard --profile <profile>` survives;
- verified Desktop-owned hung backend is killed tree-aware;
- auth tokens are rejected from registry records and absent from argv/loggable sidecars.

### Guarded spawn-concurrency 10

Use a pure simulation before production code:

- profile backend/broker starts first;
- 10 session backends may start concurrently in healthy bulk restore;
- session backends start in MCP proxy mode and do not spawn MCP stdio servers;
- lifecycle is explicit: `queued -> starting -> ready`;
- broker unavailable degrades explicitly, e.g. `ready_degraded / mcp_proxy_unavailable`;
- cap at 10 is enforced;
- host-pressure/backoff path reduces effective starts and leaves remaining sessions queued with a reason.

## Pitfalls

- Do not claim fake broker/reaper/spawn harnesses are production tests; label them contract/spike evidence.
- Keep Qwen/external-token-file findings conditional unless that provider is in the enabled path.
- Watch harness failures carefully: a bug in the test simulation can reveal an important contract detail, but fix the harness and rerun rather than counting the first failure as feature evidence.
- Avoid storing raw tokens, bearer strings, or API keys in logs. Even fake field names like `brokerToken` should be used only as negative-control records and must cause fail-closed behavior.
