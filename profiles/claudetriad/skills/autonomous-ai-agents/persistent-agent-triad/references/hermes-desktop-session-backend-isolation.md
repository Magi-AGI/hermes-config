Scope: Hermes Desktop multi-session backend isolation feature — architecture, Gate 0 evidence pattern, the triad review process used to gate the design, control-room recovery discipline, and the concrete implementation lessons from M4/Task 9a through Task 14.

## Architecture

Target scenario: up to **10** concurrent isolated Desktop sessions under one profile (e.g. `claudetriad`), while preserving Magi MCP access (`magi-archive`, `hyperon-wiki`).

### Confirmed product decisions

- Hybrid Desktop isolation; pop-outs/secondary windows isolated first, primary window stays on profile backend for MVP.
- Profile-backend MCP broker/proxy, **not** duplicated full MCP stacks per session (duplicating stdio MCP servers multiplies Ruby MCP processes and credentials across sessions — RAM/process overhead, larger secret-exposure surface, more startup latency/noise; it is not necessarily a port/singleton correctness failure, so a direct per-session spawn can remain an interim fallback if the broker slips).
- Non-MCP provider OAuth: **cross-process file lock + re-read**, not single-refresh-owner-via-profile-backend (rationale: `auth.json` already has `_auth_store_lock()`/`_file_lock()`; Codex/xAI resolvers already do detect-expiry → lock → re-read → refresh-if-still-needed; extend/test this per provider).
- Max session backends per profile: 10; guarded spawn concurrency target: 10.
- Browser-control MCP only if per-session contexts are supported; otherwise defer/disable for isolated sessions.
- Gate 0 tests required before implementation (see Gate 0 section below).

### Architecture diagram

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

Session backend behavior: start in MCP proxy-client mode; do not run normal MCP discovery in a way that spawns stdio servers; fetch an MCP catalog from the owning profile backend; register identical tool names/schemas locally (e.g. `mcp_magi_archive_*`, `mcp_hyperon_wiki_*`); proxy handler forwards `tool_name`, arguments, origin profile/session, timeout, and request id to the profile backend.

Profile backend behavior: owns the real MCP server processes/credentials; exposes internal authenticated loopback RPCs `mcp.catalog` / `mcp.call` (and `mcp.status`); enforces profile boundaries — a `claudetriad` session backend must not gain `wikiadmin` MCP credentials unless explicitly configured.

### MCP registry fidelity (hard requirement)

Do not invent catalog fields; direct-export the existing registry representation:
- tool name: `mcp_<sanitized_server>_<sanitized_tool>`
- schema key: `parameters` (not `input_schema`)
- toolset: `mcp-<server>`
- raw server-name aliases map to `mcp-<server>`
- Gate 0 must assert utility-tool gating, include/exclude filters, collision skips, aliases, names, and schemas match native registration exactly. The proxy/broker catalog may wrap transport metadata, but the embedded model-facing tool-definition object must remain the native registry object.

### MCP broker concurrency and IPC reuse

**Per-server serialized today**: current MCP calls serialize per server via a per-server `_rpc_lock`. A slow `magi-archive` call queues sibling `magi-archive` calls; a separate server (`hyperon-wiki`) proceeds independently. Correct Gate 0 expectation: same-server calls may serialize by design; cross-server calls must not starve each other; queue wait must be reported distinctly from transport failure; per-call timeouts must isolate callers; do not assert false same-server parallelism unless the implementation deliberately changes server concurrency semantics.

**Broker IPC should be reusable**: treat `mcp.catalog`/`mcp.call`/`mcp.status` as a forward-compatible substrate for a future worker architecture (which will still need prompt/turn streaming, token deltas, interrupts, lifecycle control, broader state management) — not a throwaway Desktop-only shim.

### Provider OAuth audit

Codex/xAI/Nous paths were consistent with lock/re-read, but Qwen's external token file (`~/.qwen/oauth_creds.json`) was **not** covered by the same contract. For any external-token-file provider enabled in isolated session backends: add a provider-specific cross-process lock; re-read under lock before network refresh; verify with a race test that N processes cause at most one network refresh; scope the provider out of MVP if not enabled/needed.

### Windows reaper / registry ownership

Post-restart Windows process inspection can reliably use PID/create-time/cmdline, but not arbitrary child environment variables. Require a non-secret observable marker: an argv marker visible in command line and/or a child-written verifiable sidecar. Keep auth tokens out of argv, registry, and logs. Fail closed when marker/start-time/install-root/profile/session ownership cannot be verified.

Registry ownership path: pin the Desktop backend registry to the Electron-root Hermes runtime directory, not a profile-rehomed child `HERMES_HOME`. Store profile/session scope inside each record.

### Original design-review blockers (converged Codex+Gemini verdict before any implementation started)

- Backend identity must be a first-class descriptor `{scope, profile, sessionId}` — bare profile strings are unsafe once session backends exist.
- Primary-profile session isolation must not alias the primary `startHermes()` backend path.
- Registry/reaper logic must fail closed: process killing requires a Desktop-owned row, verified process start time, install-root match, and Desktop-spawned marker/signature; missing proof means do not kill.
- Spawn storms are an architecture concern: bounded spawn queue with explicit `queued | starting | ready | unresponsive | failed` states.
- SQLite/FTS multi-process writes are a GO/NO-GO spike, not an assumption: stress 10 and 16 same-profile writer processes, simultaneous schema init, FTS correctness, checkpoint contention, p95/p99 write latency.

> Note on the underlying source files: `desktop-session-backend-isolation.md` (base), `-review.md`, and `-v2-review.md` each stated an overlapping "confirmed decisions" list at increasing precision. This section states the v2-review facts as authoritative/current; the diagram above is pulled from the base file only.

## Gate 0 evidence pattern

Use before starting feature work on Desktop/backend isolation, MCP broker/proxy work, OAuth refresh races, or process-reaper safety.

Directory layout:
```text
<profile>/triads/<workstream>/gate0/
  scripts/
  logs/
  work/
  reports/
```

Rules: prefer deterministic harnesses over production edits (Gate 0 may create scripts/spikes/evidence, not the final feature); use live authenticated calls only to validate a required external integration, recording sanitized summaries not secrets; keep a single report file linking every raw JSON log with PASS/FAIL per gate; stop after the evidence report unless the user explicitly approves implementation.

Concrete Gate-0 checks used:
- **SQLite same-profile stress**: 10 (optionally 16) worker processes, each own `SessionDB` connection, against a temp `state.db` (never the live profile DB). Verify message counts, FTS/search correctness, WAL mode, worker exit codes, p95/p99 write latencies.
- **MCP registry fidelity**: use fake MCP tool/server objects but exercise the real `tools.mcp_tool._register_server_tools` path (avoid live MCP creds for static schema checks); assert the registry shape above.
- **Provider OAuth refresh race**: temp auth homes + monkeypatched fake refresh functions, never real provider endpoints. For `openai-codex`/`xai-oauth`: 10 processes noticing an expired token should collapse to exactly one refresh call via auth-store lock + re-read. For external-credential-file providers (Qwen): run a negative-control race to check whether they actually lock+re-read; record fan-out/Windows file-replace contention as a *conditional* blocker only if that provider is enabled.
- **MCP broker/concurrency spike** (if broker code doesn't exist yet): split into (1) live substantive MCP smoke with real tools (`magi-archive search_cards`, `hyperon-wiki search_cards`), and (2) a fake broker concurrency harness proving: two clients fetch catalog/call proxied tools without spawning duplicate MCP servers; broker-down returns `broker_unavailable`; queue timeout ≠ transport failure; mutating MCP calls are not auto-retried; cross-server calls don't starve; same-server calls serialize with exposed queue wait; non-MCP work continues while MCP calls queue/run.
- **Backend registry/reaper safety** (fake process table, never kill real processes in Gate 0), required fail-closed cases: registry path is Electron-root runtime path not profile `HERMES_HOME`; corrupt registry ignored safely; dead PID pruned; PID-reuse/start-time mismatch not killed; install-root mismatch not killed; owner-nonce mismatch not killed; env-only owner marker insufficient; missing observable nonce fails closed; unreadable cmdline fails closed; manual `hermes dashboard --profile <profile>` survives; verified Desktop-owned hung backend killed tree-aware; auth tokens rejected from registry records and absent from argv/loggable sidecars.
- **Guarded spawn-concurrency 10** (pure simulation before production code): profile backend/broker starts first; 10 session backends may start concurrently in healthy bulk restore; session backends start in MCP proxy mode without spawning MCP stdio servers; lifecycle explicit `queued -> starting -> ready`; broker-unavailable degrades explicitly (`ready_degraded / mcp_proxy_unavailable`); cap at 10 enforced; host-pressure/backoff path reduces effective starts, leaves remaining sessions queued with a reason.

Pitfalls: don't claim fake broker/reaper/spawn harnesses are production tests — label them contract/spike evidence; keep Qwen/external-token-file findings conditional unless that provider is enabled; a harness failure can reveal a real contract detail — fix the harness and rerun rather than counting the first failure as feature evidence; never store raw tokens/bearer strings/API keys in logs, even fake field names (`brokerToken`) should only appear as negative-control records that must cause fail-closed behavior.

## Triad review process for architecture plans

Use when a Hermes architecture plan affects Desktop/gateway/backend process behavior, concurrency, isolation, credentials, MCP servers, or recovery semantics — treat the triad as a **design gate, not an implementation launcher**.

Operating notes: `tmux` unavailable on Windows Git Bash host — use durable CLI/session IDs and one-shot/headless commands. Workstream state layout:
```text
C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/
  state.json
  README.md
  checkpoints/
  logs/
```
Record actual IDs after each reviewer run: Claude Code → parse `session_id` from JSON output; Gemini lane (Antigravity `agy`) → parse `conversation_id` (historical Gemini CLI parsed `session_id`); Codex CLI → parse `thread_id` from JSONL events. Keep review read-only until triad+user resolve design decisions.

### Packet sequence that worked

1. **Claude checkpoint packet** — include plan, user goal, branch/repo path, explicit `READ-ONLY PLANNING REVIEW` instruction; ask for exactly one `TRIAD_CHECKPOINT` block; e.g. `claude -p --output-format json --max-turns 4 --allowedTools Read ...`.
2. **Reviewer packet** — include Claude's checkpoint + original plan; ask Gemini lane and Codex independently for exactly one `TRIAD_REVIEW` block.
   - Gemini lane (Antigravity `agy`) known-good shape — pass packet by file path since agy stdin times out:
     ```bash
     env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
       agy -p "Read this review packet file and return exactly one TRIAD_REVIEW block: $PWD/packet.md" \
       --mode plan --sandbox --output-format json --print-timeout 120s > logs/gemini.json
     ```
   - Historical (dead) Gemini CLI shape this replaced (do not use): `cat packet.md | GEMINI_CLI_TRUST_WORKSPACE=true gemini -p '<review prompt>' --session-id <uuid> --approval-mode plan --skip-trust --output-format json > logs/gemini.json`. Also historically it required `--resume <session-id>` for an existing session and errored "Session ID already exists" if you reused an ID with `--session-id`.
   - Codex known-good shape: `codex exec --sandbox read-only --json -o checkpoints/codex-review.md - < packet.md > logs/codex.jsonl`.
3. **Claude resolution packet** — include prior checkpoint + both reviewer outputs; resume same session (`claude -p --resume <session_id> ...`); ask for exactly one `TRIAD_RESOLUTION` block with `addressed`/`disagreed`/`needs_user_decision`/`revised_sequence` fields.
4. **State and plan update** — update `state.json` (`current_status`, actual session/thread IDs, `decisions_needed`); append a concise triad addendum to the plan if readiness changed. Do not implement if Gemini/Codex return `blocked`/`changes_required` and Claude returns `needs_user_decision` — surface decisions to the user instead.

### CLI relay pitfalls

- `claude --allowedTools/--allowed-tools` is variadic — if a large prompt follows without `--`, Claude may parse prompt text as tool rules. Use a comma string and terminate options before the prompt: `--allowedTools 'Read,Grep,Glob' -- "$(cat packet.md)"`.
- Large Claude packets can hit shell argument-length limits — prefer stdin: `cat packet.md | claude -p --resume <session> ...`.
- Current claudetriad Gemini-lane transport is Antigravity `agy`: resume with `--conversation <conversation_id>` when known; there is no verified list-sessions equivalent, so a lost/rejected ID requires a fresh, fully self-contained review packet plus an explicit continuity-loss note.

v2 triad result example (do not start Gate 0 when reviewers return `changes_required`; revise the plan first):
```text
Claude checkpoint: ready_for_review
Gemini review:     changes_required
Codex review:      changes_required
Claude resolution: needs_plan_revision
Readiness:         ready_after_plan_revision
```

### User decision gate template

Present before revising/implementing:
1. MCP strategy: (A) disabled/stateless allowlist only [recommended MVP], (B) duplicate all MCP servers per session [not recommended], (C) proxy MCP through profile backend/worker IPC.
2. OAuth refresh contract: (A) single refresh-owner via primary/profile backend [recommended], (B) cross-process file lock + re-read.
3. Isolation scope: (A) pop-outs/secondary windows only for MVP [recommended], (B) primary window can also isolate.
4. Concurrency target: (A) stress to 16, ship conservative default cap 4-6 [recommended], (B) target exactly 10, (C) custom ceiling/cap.

## Control-room implementation-recovery pattern

When Hermes is control room for a Claude/Codex/agy-backed-Gemini triad and code has already changed:

**Control-room mode**: when the user wants Claude driving, Hermes should not patch repo files directly. Hermes may: write triad packet/checkpoint/log files; launch Claude/Codex/agy reviewer runs; extract JSON/text outputs into checkpoint files; run verification commands Claude requests or that are needed to verify a checkpoint; update `state.json`. Hermes should not implement repo changes, advance milestones, or relaunch live Desktop/Hermes processes unless Claude explicitly owns that writer step or the user overrides.

**Recovery when Hermes already implemented** (i.e., a control-room violation happened):
1. Pause implementation; ask Claude for an ownership checkpoint over the current diff.
2. Include both tracked and untracked files — `git diff` alone omits new files; package untracked content with `git diff --no-index -- /dev/null <file>` (or equivalent).
3. Route Claude's checkpoint + full artifact bundle to Codex and Gemini in read-only mode.
4. Relay all reviewer feedback back to Claude for `TRIAD_RESOLUTION` before more repo writes.
5. If any reviewer returns `changes_required`/`blocked`, do not advance milestones; ask Claude to order focused revision passes.

**Focused writer packets** per revision pass: scope to one revision ID (e.g. R8 only); state explicit non-goals and live-process boundaries; allow Claude repo writes only for that packet; require a single `TRIAD_CHECKPOINT` block; have Hermes independently rerun the reported targeted checks; update `state.json` after verification. If Claude exits with `error_max_turns` but has partial edits, send a continuation packet to the same session with only: current situation, unchanged scope, acceptance criteria, required checkpoint schema.

**Reviewer routing pitfalls**:
- Codex read-only resume that worked: `codex exec --sandbox read-only --json -o <result.md> resume <thread-id> - < <packet.md>`.
- agy may refuse to read triad files outside its workspace/sandbox — prefer packets naming Windows-style `C:/...` paths, expose external state/checkpoint dirs with `--add-dir <dir>`, keep packets self-contained (agy has no MCP allowlist).
- If agy model has capacity errors, retry later or use a verified model override (`AGY_MODEL='Gemini 3.5 Flash (High)'` / `--model`) rather than treating the review as impossible.
- Historical Gemini CLI note (do not use as current guidance): old workaround copied bundles into `~/.gemini/tmp/...` and used `--include-directories <bundle-dir>` plus `--approval-mode plan`.

**Decision gate pattern**: when Claude identifies a real user/product decision, pause and ask before implementing (example: assume one Desktop instance per `HERMES_HOME` for MVP, vs. require cross-process registry locking before M4). Low-level implementation fixes can continue only after the assumption is clear.

## M4 / Task 9a implementation lessons

**Session backend routing must be end-to-end.** Thread the same backend identity through *every* connection/recovery surface, not just initial boot: initial `getConnection(profile, opts)`; WS URL mint/remint `getGatewayWsUrl(profile, opts)`/`resolveGatewayWsUrl(..., opts)`; socket reconnect/backoff paths; request-level transport recovery (`not connected`/`connection closed` retry paths); keepalive/touch paths (`touchBackend(profile, opts)`). A reviewer caught a real gap where boot/reconnect/keepalive preserved `{ sessionId, isolation: 'auto' }` but `useGatewayRequest` request-level recovery reconnected with bare `profile` — silently moving a pop-out from its session backend to the profile backend after a transport failure. Ask reviewers to look for *all* reconnect/recovery paths, including helper hooks outside the main boot hook.

**Do not equate profile identity with backend identity.** A profile backend and a session backend can share the same profile string. Matching `profile` is not proof a request targets the right backend — assert profile **plus** session backend options, or a deterministic backend scope key.

**Route resume invariants** for stored-session routes/pop-outs: resume sends the durable stored session id, never active/cached runtime ids; `session.resume` uses `{ session_id: storedId }`; stale runtime ids may be used for probes like `session.usage` but on failure must be deleted and fall through to `session.resume(storedId)`; resume paths must not call `session.create`; if a session pop-out boots its session backend as the window primary gateway, `ensureGatewayProfile(ownerProfile)` can be harmless only if it no-ops because the active gateway is already tagged with that owner profile — reviewers should verify this, not assume it.

Useful hardening tests: active runtime id bogus/stale + route id is stored id → `resumeSession(storedId, true)`; cold pop-out resume with owner profile → `session.resume({ session_id: storedId, profile })`, no `session.create`; stale cached runtime `session.usage(staleRuntime)` 404 → full `session.resume(storedId)`; request-level `connection closed` → reconnect uses same session backend options and retries the original request.

**Reviewer handling lessons**: if Codex and Gemini disagree, don't average verdicts — treat any concrete `changes_required` with source citations as a blocker and route a narrow fix, then request closure review. Gemini may miss narrow reconnect/recovery-path gaps Codex catches — ask both to inspect hidden recovery paths, not just happy-path route/boot code. In read-only Codex mode, Codex may be unable to write the requested checkpoint file — not a review failure; extract the `TRIAD_REVIEW` block from JSONL/final output and materialize it from Hermes. If Gemini needs triad files outside the repo, add the triad directory to its workspace or embed excerpts directly — piping over stdin is not enough for file access.

**Windows/tooling patterns**: Claude/Codex/Gemini edits on Windows can reintroduce CRLF. If tests/typecheck pass and `git diff --check` flags every added TS/JS line, do a mechanical LF normalization of touched text files and rerun `git diff --check` — hygiene, not a semantic fix. Test fixtures that cast partial app-state objects to rich TypeScript interfaces are fragile; prefer local fixture factories populating the full required shape (avoids runtime failures like missing `cwd.trim()` and `TS2352` casts).

**Task 9a model slice pattern**: for a large UI/control task, split the first pass into a pure renderer model + status wiring slice before adding restart/reap IPC/UI controls. Backend status foundation:
```ts
type BackendScope = 'primary' | 'profile' | 'session'
type BackendState = 'ready' | 'starting' | 'unresponsive' | 'failed' | 'restarting'

type BackendStatus = {
  scope: BackendScope
  profile: string | null
  sessionId?: string | null
  state: BackendState
  message?: string
  lastError?: string
  updatedAt: number
}
```
Use deterministic keys matching planned main-process identity: `primary`, `profile:<profile>`, `session:<profile>:<sessionId>`. A session failure should be distinguishable from a primary/global install failure at the model level before UI recovery controls exist. Reviewer prompts should ask: does `primary` vs `profile:<profile>` align with the future IPC scope? should session ids/profile strings be escaped before forming keys? is global boot-failure UI still too broad for session pop-out failures, or acceptable until later tasks?

**Task 9a scope-alignment hard lesson**: do not let the renderer infer backend identity from URL/window intent when the main process owns actual backend-resolution policy. In M4b/Task 9a, existing-session pop-outs pass `{ sessionId, isolation: 'auto' }`, but `auto` only becomes a real session backend when main-process `desktop.backend_pool.backend_isolation` policy is `hybrid` or `session` — the default `profile` policy resolves the same request to the primary/profile backend. A renderer helper that blindly maps "existing-session pop-out" to `session:<profile>:<sessionId>` records status for a backend that doesn't exist, and would make later restart/reap controls target the wrong process. Best practice: make the main process return a structured resolved-scope descriptor with the connection (`{ scope: 'primary' | 'profile' | 'session', profile, sessionId }`); treat `resolveBackendTarget()` (or equivalent) as source of truth; record renderer status against the resolved descriptor, not route intent; before a connection is resolved, either omit status or use a conservative fallback that never invents session scope for `auto`; keep future IPC structured — don't parse raw `session:<profile>:<sessionId>` strings for control flow. Tests should cover both sides of the policy boundary: `auto` + default/profile isolation → primary/profile status not session status; `auto` + hybrid/session isolation + stored session id → session status; explicit `session` isolation without a session id still throws clearly; reconnect-restored `ready`/`failed`/`unresponsive` states use the resolved or last-known scope.

**Claude writer continuation and permission lessons**: Claude print-mode can exit `0` while producing only a design/checkpoint in stdout, especially if file writes/commands were permission-gated. Do not assume exit `0` means requested files changed — always inspect: the JSON result subtype and final text; whether the requested checkpoint file actually exists; targeted `git status --short` and symbol searches for expected implementation names; whether the observed diff is new work or just accumulated branch context. If Claude reports permission-gated writes: preserve the same Claude session id; send a narrow continuation packet titled as an apply/fix pass (not the whole milestone again); include explicit `--permission-mode acceptEdits` and a minimal `--allowedTools` set such as `Read,Edit,Write,Bash` when appropriate; repeat acceptance criteria and exact checkpoint path; after the continuation, inspect the tree before running expensive gates. If a command is interrupted (`exit 130`/`[Command interrupted]`), treat it as unknown partial state — inspect logs/diffs before retrying or summarizing.

**Packet-writing best practices**: put the precise blocker quote in the continuation packet so Claude fixes the source-cited problem rather than re-litigating the milestone. Include non-goals aggressively (no policy/default changes, no broad refactor, no next-task controls during this task). Ask for tests that prove the reviewer's failure mode, not just happy-path regression tests. If a prior packet was too broad, split the next pass by surface (main/preload type plumbing, renderer behavior, tests/checkpoint). Require a checkpoint even when tests aren't run. After any external-agent edit on Windows, run `git diff --check`; if only CRLF/trailing-whitespace changed, normalize mechanically and rerun before reviewer dispatch.

## Task 10 lifecycle lessons

Use when a task hardens backend/process lifecycle APIs, especially Electron main-process restart/stop/recovery code.

**Core lesson**: reviewer closure can expand the real fault surface. Task 10 began as explicit management IPC (`backendStatus`, `restartBackend`, `stopBackend`, `reconcileBackends`); review didn't stop there — Codex found that even after the management path was safe, non-management flows (`bootstrap:repair`, later `bootstrap:reset`) could still call a lower-level reset helper directly and bypass the new safety invariant. When a reviewer finds a lifecycle blocker, route follow-up packets to audit the **class of bypasses**, not only the named function.

Patterns that mattered:
1. **Fail closed on unconfirmed teardown.** A `confirmed: false` process teardown is not success. Restart must not spawn a replacement after an unconfirmed teardown. Stop should return an explicit failed shape, e.g. `ok:false, confirmed:false, error:'teardown-unconfirmed'`.
2. **Do not equate a nulled process handle with confirmed exit.** `resetHermesConnection()` nulled `hermesProcess` before exit confirmation; a later retry saw `hermesProcess === null` and could treat the old process as gone. Durable fix: latch the specific child/process whose exit was unconfirmed and re-check/re-wait that child on later attempts.
3. **Start gates must run before cached-connection reuse or spawn.** If a primary/unconfirmed latch is active, `startHermes()`/primary `getConnection` must refuse before `connectionPromise` reuse or a new spawn.
4. **Status should reflect blocked state.** While an unconfirmed-teardown latch is active, status must not show `missing`; report `failed`/blocked so UI/recovery logic doesn't assume the backend is simply gone.
5. **Audit all direct low-level reset callers.** After fixing `restartBackend`/`stopBackend`, inspect every call to helpers like `resetHermesConnection()`. Allow direct calls only in explicitly safe contexts (e.g. the confirmed-teardown helper itself, or remote-only cache-drop paths with no local child). Add a regression guard that enumerates call sites and fails if a new local-primary rehome path calls the low-level reset helper directly.
6. **Closure review packet focus**: does any non-management path bypass the new invariant? are repeated calls safe after the first failure? does status remain failed/blocked while the old process may still be alive? does the latch/self-healing clear only after confirmed/observed exit? are direct reset/kill helpers confined by tests?

Recommended test shapes: pure unit test for the latch/state machine; static guard for main-process wiring when the Electron file is hard to import; regression guard for direct low-level reset helper call sites; repeated-sequence test (first unconfirmed teardown, second restart/stop/getConnection attempt, then eventual child exit); remote/no-child test proving remote primary paths don't falsely latch.

Packet-writing tip: when a reviewer reports a lifecycle bug, the next packet should explicitly say "fix this blocker and audit all sibling paths that can bypass the same invariant" — prevents a whack-a-mole loop of one-more-direct-path discoveries.

## Tasks 11-14 verification/config lessons

Use when continuing a persistent triad implementation after core backend pool/routing work is done, and the remaining work is tests/manual harnesses/config schema/docs.

Task slicing pattern:
1. **Task 11 real DB/process stress**: Python integration test with real OS subprocesses (not threads) sharing one profile `SessionDB`. Parent captures child stdout/stderr, asserts no `database is locked`, verifies sessions/messages/titles/model metadata, exercises FTS search. Use temp `HERMES_HOME`/DB and bounded timeouts.
2. **Task 12 Electron process-isolation simulation**: focused backend-pool tests proving failure/restart of session A does not mutate sibling session B or the profile backend. Assert strict object identity for survivors and only-killed-scope respawn.
3. **Task 13 manual stress harness**: prefer a safe simulated local script by default if live Desktop/model calls risk paid usage or flaky E2E. Make `--mode real` fail closed until deliberately implemented. Simulate prompts locally; verify killed backend, survivor health, survivor identity, respawn-only-killed invariants.
4. **Task 14 config schema/docs**: reconcile plan drift explicitly — if prior accepted work established a cap/default (e.g. 10 same-profile sessions), do not regress to a stale plan value; preserve legacy aliases while documenting the canonical path.

Config schema reconciliation lessons: keep old nested aliases as input compatibility but choose one canonical output path; top-level/canonical path wins over legacy alias when both present; treat explicit YAML `null` sections as unset/default for config sections that would otherwise wipe nested defaults via deep merge; invalid enum values fail safe to a known default and warn where the config loader owns validation; add the new root section to config structure validators (e.g. `_KNOWN_ROOT_KEYS`) in the same task; update both Python config loading and any direct Electron/Node config parser (Desktop may read `config.yaml` directly rather than consuming Python-normalized config); if managed config is merged after normalizers, call it out in review — canonical managed values may still work, but legacy aliases/null/invalid values can bypass normalization.

Verification pattern to run independently:
```bash
# Python config/integration selectors
uv run pytest <focused test selectors> -q --tb=short

# Electron backend pool tests
cd apps/desktop && node --test electron/backend-pool.test.cjs

# Desktop typecheck when TS/Electron-adjacent code changed
cd apps/desktop && npm run typecheck

# Always after docs/code edits
git diff --check
```
If a broad existing suite has an unrelated environmental failure, document it precisely and rerun a selector that excludes only that known failure — do not claim a full suite is green when it isn't.

Reviewer `approve_with_notes` handling: accept it, but check whether any note is a cheap quality fix first — patch docs immediately and rerun `git diff --check` before acceptance if reviewers flag incomplete docs/mismatched examples; carry forward structural hygiene follow-ups (e.g. managed-config normalization) explicitly in the acceptance checkpoint rather than silently expanding scope; preserve a reviewer's live-vs-simulated coverage distinction wording so future agents don't count the simulated harness as real E2E coverage.

Manual stress harness safety: default to simulation if live mode could launch Desktop, open sockets, or call paid model/provider APIs; make any unsupported real mode fail closed with a clear message; provide `--json` for machine-readable results plus normal human output; validate CLI args with clear nonzero exits; assert no accidental primary/profile backend creation when testing session-scoped behavior.
