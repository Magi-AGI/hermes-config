# Hermes fork and live-ops review

Reviewer challenge checklists and triad review gates for two artifact classes: (1) architecture specs
and implementations that change Hermes itself (relay pipe / `hermes handoff`, cross-profile
coordinators, Desktop session-backend isolation, fork-to-upstream reconciliation), and (2) live or
production operations changes (deploy/restart runbooks, MCP reconnect hardening, destructive worktree
resets, pinned wrappers, env-file grants, hardware RCs, transport and multi-repo audits). Read it when
building a packet or judging a verdict for one of these.

Owner skills for the generic mechanics: Hermes usage/config/invariants -> `hermes-agent`; conflict
resolution -> `merge-reconciler`; Desktop backend/IPC/pop-out debugging and packed-repro isolation ->
`electron-desktop-backend-debugging`; who-may-approve-what -> `operational-approval-boundaries`;
exact remote/DB command packets -> `live-command-packet-safety`; source-landing/deploy/postverify/
rollback packets -> `code-only-production-deploy-handoffs`.

Approval shape for everything below: read-only prechecks, static audits, local tests and post-deploy
verification need no approval. Ask the user once, as one plain yes/no with a recommendation, at the real
production/destructive/exposure boundary, describing the whole step (e.g. fetch + deploy + restart +
acceptance restart + rollback-on-failure). Ask again only if the step turns out wider than described.

## Relay-pipe defects D1-D4 (Hermes thin-relay specs)

Naming: these "relay-pipe defects D1-D4" are unrelated to the doctrine D-numbers used elsewhere.

- **D1 - lossy relay.** The user's decisions and Claude/reviewer text get reduced to summaries, causing
  regressions later. The user wants a **convenience pipe**, not a forensics system: capture a full
  response/artifact once, relay a stable path/handle. Hermes should not read and re-emit the body
  unless the downstream lane truly cannot access the file.
- **D2 - wrong author.** Hermes/GPT must not author substantive user-facing prose when Claude leads.
  The posture fix (prompt/profile) is small; runtime enforcement is a whole-product egress-control
  refactor and must not be smuggled into a relay-pipe spec.
- **D3 - context budget.** Even with lossless relay, bloated docs/checkpoints/reviews trigger
  compaction and drift. Lean artifacts are a correctness feature. Call D3 a high-probability working
  diagnosis, not a proven root cause, unless evidence shows it.
- **D4 - premature lock.** Only the user's explicit full-artifact manual review/test event can make a
  decision `locked`; agent recommendation = `proposed`, the user agreeing to a description =
  `acknowledged`. This governs locking, not proceeding: a plain "continue"/"approved" still
  authorizes the next step.

**Split rule.** If one half of a spec goes blocker-free while reviewers keep finding new surfaces for
the other half, stop looping and put a split/continue scope decision to the user. Ask the drafter early to
name distinct defects and map them to code surfaces; ask reviewers to classify blockers by defect, not
document section; if the drafter returns `needs_user_decision`, relay the request verbatim instead of
forcing another round; preserve the deferred half's full surface inventory for the next workstream.
(In practice D1-pipe + D3 + D4 shipped as one small slice; D2 enforcement was deferred.)

### D1-pipe design points reviewers should force
- Source text is file-backed, hashed and recoverable without chat context; summaries are labelled
  `NON-AUTHORITATIVE INDEX` and are never the only copy.
- Provenance doesn't overclaim: a SessionDB row proves bytes existed in a role/channel at capture
  time, not that the user typed them. `repo_tracked` sources come from committed blobs
  (`git show HEAD:<path>`), not working-tree text.
- Local tampering is explicitly out of scope unless the user raised malicious local-agent forgery; don't
  let adversarial review inflate the pipe into a tamper-resistant provenance system.
- Atomic publish, traversal/symlink rejection, size checks, post-copy hashing and secret screening
  are specified; pointer recovery survives compression (`LATEST.json`, a `packet list` needing no slug).
- "Full fidelity" = lossless source *access*, not inlined bundles. Handle relay isn't zero-token for
  the receiver; what goes near-zero is Hermes' own pass-through.
- Location is deliberate: gitignored workspace `.triad/` is usually more reviewer-readable than
  `<HERMES_HOME>/handoff/`, which needs per-lane grants and a path-open smoke.
- Lean defaults: one living doc (~250 lines, warn near 400) with a one-line changelog; delta-only
  resolution packets; a `decisions.jsonl` whose `locked` entries carry a `review_event`.

### D2 enforcement warning signs
Leaks found: callbacks reassigned after init by gateway/ACP/CLI; direct `return {"final_response":
...}` paths; consumers rendering `result["final_response"]`; plugin hooks/commands/tools/`ctx.llm`;
memory-provider lifecycle hooks; ACP/API/TUI/Desktop/gateway builders and hydration; auto-title;
free-text telemetry fields. If D2 is built, demand a truly structural gate (one installer for every
callback reassignment; an outer field like `user_final_response` rather than filtering the
model-facing `final_response`, which must stay full); plugin/memory egress trust is the user's decision.

## `hermes handoff`: build, operationalization and rebuild verification

The operational pre-dispatch procedure for handoff packets (capture, readability smoke, render
decisions, `lint --strict` last, never paste `handoff show` stdout) lives in
`persistent-agent-triad` SKILL.md. This section is about reviewing the feature's code and rollout.

### Implementation review checklist
- **Verbatim = raw stored column.** `SessionDB.get_messages()` is fine for selecting/validating rows
  and roles, but it decodes structured content. Byte-identity claims need the raw `messages.content`
  column read by `messages.id` after validation. Structured rows may carry Hermes' internal sentinel
  form (e.g. `\x00json:` + `json.dumps(content)`); acceptable if the contract says "fidelity to
  storage" and tests/docs say so. Never capture via `sessions export` (render/redaction paths can
  transform text while reporting success).
- **Test the production CLI path**, not only helpers: unit-test selection, assistant-only
  validation, CRLF/unicode preservation, structured raw capture, lint thresholds, decision-status
  gating, config/default resolution, plus at least one subprocess smoke under a temp `HERMES_HOME`
  running `python -m hermes_cli.main handoff ...` (catches real `SessionDB()` default paths and
  top-level `sys.exit(main())` behaviour).
- **Exit-code propagation has repo-wide blast radius.** If the subcommand returns `1`/`2`, verify
  `hermes_cli.main.main()` propagates integer returns, excluding `bool` explicitly (it subclasses
  `int`), and sweep other integer-returning subcommands (plugin CLI registration, kanban pass-through,
  projects, secrets non-TTY, container-aware CLI). An in-process `main()` may return an int for tests
  while the console-script wrapper must still `sys.exit(main())`.
- **Doc/comment closure after a raw-path fix:** grep docs, docstrings, tests and the plan changelog
  for stale claims (old read path, wrong sentinel names, old test counts). A doc-only closure ping can
  suffice when code is approved; rerun the focused tests after.
- **Repo code existing is not adoption.** Every loaded author surface (primary and sibling skills,
  every packet template incl. workstream-local copies) must use the pipe; one stale snippet overrides
  corrected doctrine. Ask reviewers whether any surface orders lint before decision rendering,
  invites pasting `handoff show` output, or lets an unreadable path fall back to reviewing the index
  (must be `no_verdict`), and whether `.triad/` stays gitignored. Templates should use headings like
  `AUTHORITATIVE SOURCE HANDLES / VERBATIM FALLBACKS` and `NON-AUTHORITATIVE INDEX`, with no default
  "paste full ... here". A lint heuristic comparing packets to linked bodies is new repo-code scope.
- Smoke after a template edit: marker body -> capture -> packet from template -> assert marker absent
  -> strict lint last. On Git Bash write packets with Python/a write tool (backticks in heredocs
  trigger command substitution).

### Commit finalization and rebuild verification
- The writer commits from a narrow packet (branch, staging set, split, no push/rebuild/restart);
  verify from the control room. `error_max_turns` after side effects is partial state to inspect.
- Verify the intended **split**, not two subjects (feature commit = module/tests/docs + registration
  hunks only; unrelated change separately revertible) with `git show --format= <commit> -- <path>`
  (commit before path), plus `git diff --check <base>..HEAD`, `compileall`, `--help`, focused tests.
- Writer produced commits but no closing block: ask it for a no-write report built from control-room
  evidence (local/unpushed, nothing locked, rebuild is a separate session, blocked lanes = no verdict).
- Hermes must not replace its own live install: rebuild/reinstall/restart of the running Desktop is
  done by an outside Claude session/process; closing/restarting the live app is a restart boundary
  (one plain yes/no), and Hermes then does the read-only post-install checks.
- **After a rebuild, verify the installed entrypoint**, not the source checkout: `command -v hermes`
  and `hermes <new-subcommand> --help` from the rebuilt environment. An argparse `invalid choice`
  means check `git branch --show-current`, `git rev-parse --short HEAD`, and whether the commits were
  merged before the rebuild. Distinguish missing-command `rc=2` from real strict-lint results; only
  after `--help` proves registration expect clean file `rc=0`, violating file `rc=1` with an explicit
  violation line. Use `C:/...` paths for native-Python probe fixtures (Git Bash `/tmp` misresolves).
  Check remote hygiene yourself (`git ls-remote --heads origin <branches>`, `git branch -vv`) rather
  than trusting another session's "I pushed".

## Root-scoped coordinator and cross-profile locking

Applies to any cross-session/cross-profile coordinator: compaction queue, kanban, gateway, Desktop
backend pool, any multi-profile worker herd.

**Core lesson:** a similarly named DB is not a shared coordinator until proven. Profile-local
`state.db` (`get_hermes_home() / "state.db"`) follows the process's `HERMES_HOME`, and Desktop,
gateway and kanban workers legitimately switch it per profile, so a semaphore there silently becomes
"one slot per profile": `max_concurrent=1` looks healthy while bounding nothing. Prefer a root-scoped
path following the kanban-board precedent (`get_default_hermes_root()`), a dedicated coordinator DB
when lifecycle/schema differ, a path override only for tests/unusual deployments, resolved at call
time. Spec reviewers should demand source evidence that every participating surface (SessionDB path
helpers, Desktop pool/remote-profile launches, gateway session/slash-worker overrides, kanban
dispatcher/assignee launches, all `HERMES_HOME`/active-profile/root utilities) resolves the same path.

### Coordinator-scope proof (evidence before any queue behaviour or wiring)
1. Add only root-path helpers first (e.g. `compaction_home()` / `compaction_db_path()`).
2. Real subprocesses (not threads/mocks) under one temp root with divergent homes: `<root>`,
   `<root>/profiles/a`, `<root>/profiles/b`.
3. Assert all coordinator paths are identical and root-scoped while profile `state.db` paths differ;
   that contrast is the regression assertion.
4. Call-time test: import under one home, change `HERMES_HOME`/override, call again; a cached path
   must fail.
5. Path resolution creates no DB/WAL/SHM files.
6. Negative-control by temporarily reverting to the profile-local substrate (must fail); remove and
   grep for residue afterwards.

### Slot primitive
- Typed outcomes `ACQUIRED` / `DENIED` / `COORDINATOR_ERROR`. `DENIED` only when a successful
  transaction saw live count >= max; any `sqlite3.Error`, unexpected exception, malformed config or
  version skew is `COORDINATOR_ERROR` so callers fail open instead of freezing compaction forever.
- Atomic `BEGIN IMMEDIATE` (or equivalent) around reclaim/count/insert.
- Multi-process tests at `max_concurrent=1` assert **non-overlapping hold intervals** (count-only
  assertions pass a profile-scoped bug), plus first-use schema races. Diagnostic reads on a missing DB
  are side-effect free; a malformed DB returns an error, never a false zero.
- Fairness claims need a mechanism (waiter table/scheduler); a leased semaphore with polling gives a
  cap plus liveness via bypasses, not FIFO or interactive priority.

### Wiring, rollout and observability
- Defaults dark (`enabled: false`); real activation is the user's call. Tunables go in `config.yaml`, not
  new `HERMES_*` env vars (a path override is not a tunable). No-wiring guards use AST/import checks.
- Admission after any per-session lock and **before the first external side effect** (compaction:
  before `on_pre_compress`, status emission, summarizer, archive, message mutation). `DENIED` is a
  true silent no-op (move any pre-call "compacting" status inside the helper after admission);
  `COORDINATOR_ERROR`/version-skew `AttributeError` fail open, counted apart.
- Escape hatches: hard-wall bypass keyed to the real context budget; wait-cap bypass on the next
  natural re-check, not a background wakeup. Lease refresh only while working (tolerance <= one TTL);
  release in the same outer `finally` as the per-session lock.
- Metrics via the existing in-process sink, nothing recorded when disabled, gauges from committed
  transactions; `failopen{reason=coordinator_error}` separate from `DENIED` and alertable. Read-only
  diagnostics never create the DB and return `{ok, error, slots_in_use, slots_max, holders}`; only the
  read-only load helper may be imported outside the compaction path.

### Privacy route guard (compaction specs)
- Queue fail-open and route fail-closed are different invariants; the spec must name both.
- Provider-name allowlists are insufficient: one provider can have subscription/OAuth and metered
  key routes. Anchor evidence to the runtime path actually changed (for Anthropic compression:
  `agent/auxiliary_client.py::_try_anthropic` -> `agent/anthropic_adapter.py::resolve_anthropic_token()`,
  not the similarly named `hermes_cli/auth.py::get_anthropic_key()`).
- Audit every broad `except Exception`/fallback between provider call and abort: the sentinel (e.g.
  `CompressionRoutingRejected`) must not become a generic summary failure, static fallback, dropped
  middle window, main-model retry, or failure cooldown, nor depend on
  `compression.abort_on_summary_failure`. No-provider-configured is also fail-closed unchanged.
- Async guard state is task-local (`contextvars.ContextVar`), not `threading.local()`; regression:
  suspend a guarded call mid-`await`, run a non-guarded would-be-rejected task, assert it passes;
  negative-control with `threading.local`.
- Fixtures model constructed routes, not labels (a `MagicMock` labelled `openai-codex` isn't a
  subscription route); relabel incidental `task="compression"` tests rather than weaken the guard.

### Packet pitfalls for this class
Include untracked files (`git add -N` makes an uncommitted spec reviewer-visible). Before a risky
continuation on a dirty tree save a full bundle (`git diff --binary` + `git diff --no-index --
/dev/null <untracked>`); after an unexpected reset, `git apply --check` then recover with a packet
forbidding reset/checkout/clean/restore. Rerun a child's "permission-gated" tests yourself first.

## Desktop session-backend isolation (architecture review)

Treat the triad as a **design gate, not an implementation launcher**: read-only review until
reviewer blockers and genuine product decisions are resolved. Don't start the evidence phase while
reviewers hold `changes_required`; when Claude returns `needs_user_decision`, present the decisions
to the user as options with a recommendation (MCP strategy, OAuth refresh contract, isolation scope,
concurrency cap). For debugging and implementation patterns, load `electron-desktop-backend-debugging`.

### Decisions reviewers should hold the design to
- Up to 10 isolated sessions per profile; pop-outs isolate first, primary window stays on the profile
  backend for MVP. Backend identity is a descriptor `{scope, profile, sessionId}`; primary isolation
  must not alias `startHermes()`; spawn storms get a bounded queue with explicit
  `queued | starting | ready | unresponsive | failed` states; SQLite/FTS multi-writer behaviour is a
  GO/NO-GO spike (10 and 16 writers, schema-init race, FTS, p95/p99).
- MCP via a profile-backend broker (`mcp.catalog`/`mcp.call`/`mcp.status`, authenticated loopback),
  session backends in proxy mode never spawning stdio servers (duplicating servers costs processes and
  credential surface; acceptable only as interim fallback). Broker IPC should be a reusable substrate,
  not a shim; no cross-profile credentials.
- Registry fidelity: direct-export the native object (`mcp_<server>_<tool>`, `parameters` not
  `input_schema`, toolset `mcp-<server>`, aliases, gating, filters, collision skips).
- Concurrency truth: calls serialize per server (`_rpc_lock`); cross-server calls must not starve;
  queue wait distinct from transport failure; mutating calls never auto-retried.
- OAuth: cross-process lock + re-read (`_auth_store_lock()`), N processes -> at most one refresh per
  provider; external token files (e.g. Qwen) need their own lock or are scoped out (conditional finding).
- Reaper fails closed: kill only with a Desktop-owned row, verified start time, install-root match and
  a non-secret observable marker (argv marker/child sidecar; env vars aren't observable). Registry in
  the Electron-root runtime dir, not a profile `HERMES_HOME`; tokens never in argv/registry/logs.

### Evidence-phase checks (before feature work)
Deterministic harnesses in the workstream's `gate0/` dir, one report linking raw logs with PASS/FAIL;
stop after it only to surface product decisions. Checks: SQLite stress on a temp `state.db`; registry
fidelity via the real `tools.mcp_tool._register_server_tools` with fake servers; OAuth race with fake
refreshers; fake broker harness plus a live read-only MCP smoke; reaper safety on a fake process table
(corrupt registry, PID reuse, root/nonce mismatch, env-only marker, unreadable cmdline all fail
closed; a manual `hermes dashboard --profile` survives); spawn simulation (`ready_degraded`, cap,
backoff queueing). Label fakes as contract/spike evidence; a harness failure may be a real contract
detail - fix and rerun rather than counting it.

### Implementation review challenges
- **Routing end to end.** Backend identity must reach initial connection, WS URL remint, socket
  reconnect, request-level recovery (e.g. `useGatewayRequest` retries) and keepalive; a bare-profile
  reconnect silently moved a pop-out to the profile backend. Profile equality is not backend identity.
- **Resume invariants:** resume uses the durable stored id (`session.resume({session_id: storedId})`),
  never runtime ids, never `session.create`; stale runtime ids may probe (`session.usage`) but on
  failure are dropped in favour of full resume.
- **Resolved scope, not route intent.** `isolation: 'auto'` becomes a session backend only when the
  main-process policy is `hybrid`/`session`; the renderer must record status against a structured
  descriptor returned by the main process, never invent `session:<profile>:<id>` from URL intent, and
  control flow must not parse key strings. Test both sides of the policy boundary.
- **Lifecycle bypass class.** After a lifecycle blocker, the next packet says "fix this and audit all
  sibling paths that bypass the same invariant". Unconfirmed teardown is failure
  (`ok:false, confirmed:false`) with no respawn; a nulled handle is not confirmed exit (latch that
  child); start gates precede cached-connection reuse; status reads failed/blocked while latched; all
  direct low-level reset callers are enumerated by a regression test.
- Isolation tests assert survivor object identity and respawn-only-the-killed-scope; stress harnesses
  default to simulation (`--mode real` fails closed until built).
- Config: don't regress to a superseded plan value; one canonical path (wins over legacy aliases);
  YAML `null` = unset; invalid enums fail safe; register new root keys in `_KNOWN_ROOT_KEYS`; check the
  Electron-side config reader and whether managed config bypasses normalizers.
- Don't average reviewers: a source-cited `changes_required` blocks; ask both lanes to inspect hidden
  recovery paths (Codex tends to catch these). Keep reviewers' live-vs-simulated coverage wording.
- If Hermes implemented while Claude was meant to drive, pause, get a Claude ownership checkpoint over
  tracked + untracked diff, route it to reviewers, resolve before more writes.

## Fork-to-upstream reconciliation review gates

Conflict-resolution mechanics belong to `merge-reconciler`. Review gates specific to the Hermes fork:

- **Workspace boundary.** All branch/merge/reset/build commands run only in the named sync or
  migration worktree, never the live runtime checkout (sharing `.git` is fine). Every packet restates
  the boundary; start from a read-only source check (toplevel, branch, HEAD, status, remotes,
  merge-base, counts). Handoff/triad docs stay untracked unless the user asks.
- **Decision table, not "ours/theirs".** Every hot area is classified `KEEP`/`DROP`/`RECONCILE` with
  behaviour-level reasoning; old keepers are classified per tip commit (`git show --no-patch`,
  `git diff-tree --name-status -r`) as `ported`, `superseded_by_upstream`, `drop_requested`,
  `unresolved_followup` or `needs_user_decision`. Don't force a residual gap into "drop" to finish.
  Superseded Desktop pop-out keepers are verified by behaviour (secondary URL shape, registry focus vs
  duplicate, lazy watch windows, stored-id resume, boot refresh suppressed in secondaries); unproven
  sub-behaviour = partially reconciled.
- **Baseline-vs-branch failures.** Run the same failing scope on a clean upstream baseline with
  identical deps; compare failing test *names*. Empty `ONLY ON BRANCH` = inherited debt: report
  "mechanically red from baseline debt" with full counts, never "passed", and fix only
  overlay-unique failures.
- **Route/provider guards** must be checked on every egress rung: primary resolution, auto discovery,
  task fallback chain, top-level fallback providers, sync and async `call_llm`, retry-after-auth-
  refresh, direct `.chat.completions.create(...)`. When upstream changes helper signatures, update
  stubs rather than weakening the guard.
- **Source presence is not runtime proof (Desktop B+).** Upstream commits plus focused tests give
  `partial/source-backed`, not `fixed`. A REST `api_server.py` TOCTOU fix doesn't prove Desktop's
  JSON-RPC `session.create` path. Live flows (new window + type immediately + single Enter; rapid
  repeated creates) must run in a packed/dev Desktop with throwaway userData/`HERMES_HOME` against a
  mock provider, then a direct SQLite check (per-session roles, `message_count` matches rows, no
  zero-message sessions; re-introspect schema if the harness query drifted). Only then mark the
  idempotent-create fallback `SUPERSEDED`; if flow 2 diverges, fix the JSON-RPC path; if not run, keep
  the handoff `ACTIVE`. Old repros don't transfer to a new upstream base. Isolation env for packed
  runs: `electron-desktop-backend-debugging`. Check reviewer-supplied repro commands against these
  isolation boundaries before relaying.
- **Separate closures.** "Source-level review gate closed" is not "behaviour resolved"; name the open
  runtime repros. `state.json` records branch/head, commits, packet paths, verification subset and
  per-lane status (`approve_with_notes`, `waived/no_verdict`, `not_dispatched`). Meaningful
  `approve_with_notes` goes back to the same Claude session; Claude authors the final status.
- Local `npm install` can churn `package-lock.json` (discard unintended churn); verify the committed
  range (`git log`/`git diff --check upstream/main..HEAD`), not the transient index.
- **Migration keepers:** fresh commits, one per keeper (narrow packet -> focused gates -> review ->
  commit); include untracked files (`git ls-files --others --exclude-standard`); scan added lines for
  local username/path residue. Dependency keepers: `uv lock --check`, and check
  `_core_constraints_file()` excludes packages under `HERMES_LAZY_INSTALL_TARGET` (else self-pinning).
  Cloud-root search keepers: output filters still traverse placeholders; require `-prune -o` before
  the match branch with an explicit `-print`.
- **Config-key honor audits** are static tables: a key counts only if a runtime reader uses it (not
  merely `DEFAULT_CONFIG`); mark env-only knobs (e.g. `HERMES_DESKTOP_POOL_*`) apart from YAML keys.
- **Windows single-writer recovery:** a killed `claude -p` wrapper can orphan `claude.exe` children;
  kill stale trees (`taskkill.exe /PID <pid> /T /F`); tests/builds from the concurrent period are
  clues, not evidence. If Hermes must stop before a checkpoint, report only mechanical state and say
  no verdicts exist yet.

### CI/E2E guard-contract closure
- A threshold fixture fix can expose a route-contract blocker: prove compaction triggered with the
  real estimator, then probe the constructed compression route under the same guard as CI.
- Don't widen privacy semantics to green an E2E: admitting loopback inference is a privacy tradeoff
  (one plain yes/no from the user with a recommendation); otherwise use a hermetic test harness. A
  timed-out security-adjacent partial patch is saved and continued with "no unreviewed guard widening".
- Approved loopback refinement: default-off flag, parsed literal loopback hosts only, and the real
  client's proxy decision (`_get_proxy_for_base_url(base_url) is None`), startup validation agreeing
  with the runtime gate. Mismatch tests fail closed (`127.9.9.9` with `NO_PROXY=127.0.0.1`,
  `127.0.0.1` with `NO_PROXY=localhost`, `::1` with IPv4-only bypass).
- Route even one-file fixture repairs touching a privacy guard to reviewers; Linux CI Desktop E2E is
  authoritative when Windows can't launch Electron. PR labels, push, merge and live install are
  states to report; the user's one yes covers them when proposed together.

## Deploy/restart runbooks and MCP reconnect hardening

Deploy packet structure and postverify: `code-only-production-deploy-handoffs`. Review points:

- Classify local repo, GitHub, prod checkout, service state and live endpoints separately; a bare
  systemd `active` or local green tests prove nothing about prod. Redact tokens/env/auth headers.
- Restart dependencies before consumers; after a dependency restart, restart the consumer too unless
  verified reconnect hardening is deployed; verify the consumer reconnects to *each* dependency.
- Credential-free route probes catch drift: current transport route -> 401 without auth, retired
  route -> 404. A runbook's cited helper script is a claim to verify on prod.
- **MCP reconnect bug class** (standard SDK StreamableHTTP): the notification-stream retry budget can
  exhaust emitting only `onerror`, never `onclose`; raising the budget doesn't fix a stale session id
  after a server restart (recovery needs a fresh `Client` + transport handshake); "in the servers map"
  is not "healthy".
- **Hardening invariants reviewers check:** handlers installed before `client.connect(transport)`
  (after-connect installation discards SDK protocol cleanup); identity guard
  (`this.servers.get(name)?.transport === transport`) so stale transports can't tear down a newer one;
  per-server reentrancy guard (the liveness probe can re-trigger `onerror`); `onerror` -> probe, tear
  down only on failure; `onclose` -> tear down; order = remove from registry, close protocol (transport
  close fallback), schedule the existing reconnect ladder; shutdown suppression flags respected;
  silent-hang watchdog kept as a separate follow-up.
- **Required tests:** one reconnect per failing probe; passing probe keeps the connection; no
  re-entry; `onerror`+`onclose` = one ladder; shutdown suppresses; stale-session failures covered
  generically; superseded-transport callbacks inert; backoff unchanged; before-connect install keeps
  cleanup (negative control after-connect). Gate: smokes, QA, typecheck, build, `git diff --check`.
- **Prod acceptance is separate from local proof** ("locally verified and reviewed" until observed).
  One proposal covers fast-forward, full prod-side gate, restart, and the acceptance restart of the
  dependency alone. Pass = consumer PID unchanged; log error -> failed probe -> reconnecting ->
  connected; new commit and expected tool counts at startup (read raw unit logs if a time filter
  misses them); 5+ min stabilization with zero "Maximum reconnection"/"Failed to reconnect"/error
  lines ("still responsive ... keeping connection" after a warning is expected).
- **Config/log drift:** raw config logging differs from effective URL construction
  (`new URL('/mcp', baseUrl)` drops a stale path). Print only scheme/netloc/path; check drop-in
  overrides before `.env`; back up, edit one key, verify by counts. A fixed log line doesn't prove
  hardening code is deployed.
- **Live-session freeze:** when a live session is about to start, stop deploy work, leave prod in the
  last verified state, report the one caveat needed during play, park the rest.

## Destructive live-worktree `git reset --hard` review

- `git reset --hard TARGET` overwrites live untracked **and ignored** files wherever `TARGET` tracks
  the path. `git status --porcelain -uall` expands untracked dirs but excludes ignored files, so a plan
  protecting only untracked paths misses `.env.production`, `.bundle/config`, `vendor/bundle`, `log/`,
  `tmp/`, generated assets.
- Model risk as paths newly tracked at `TARGET`:
  ```bash
  NEW_TARGET_TRACKED=$(comm -13 \
    <(git ls-tree -r --name-only "$LIVE"   | sort) \
    <(git ls-tree -r --name-only "$TARGET" | sort))
  under_root() {  # boundary-safe: root "log" must not match "logger/foo.rb"
    printf '%s\n' "$NEW_TARGET_TRACKED" \
      | awk -v r="$1" 'BEGIN{n=length(r)} NF && ($0==r || substr($0,1,n+1)==r"/")'
  }
  ```
  Checking raw `TARGET` paths false-HALTs on files tracked at both commits (e.g. `tmp/.keep`).
- Three exact-match/empty-set layers against a literal allowlist, HALT on any unexpected member (route
  a decision, never relax live): (1) live untracked ∩ `NEW_TARGET_TRACKED` equals the allowlist;
  (2) for each live ignored root, `under_root(root)` minus allowlist is empty; (3) explicit protected
  roots (`.env*`, JWT PEMs, service scripts, `.bundle`, `vendor`, public assets, `log`, `tmp`) same.
- A server-side dry run needs `git fetch` if the target commit is absent, and fetch writes `.git`
  metadata. Do the advisory check off-server (read-only live `git status --porcelain -uall` and
  `--ignored` + a local clean target worktree); name the server fetch in the deploy proposal the user
  okays (not a separate gate, never "read-only"); rerun the authoritative guard on the server after
  the fetch and right before the reset.
- `schema_migrations_count` unchanged proves no migration applied, not zero DB writes (boot/workers
  write job locks, sessions, caches). Say "no intentional DB writes and no migrations".
- A live-only file that becomes tracked at `TARGET` is deleted by a rollback `reset --hard LIVE`;
  restoring it from backup is a mandatory rollback step.
- Go-live plans need readiness review: challenge every read and restart path (stale no-wait/aggregate
  reads, fail-closed restart, socket/user topology, provenance durability); findings go to Claude for
  `TRIAD_RESOLUTION` before the proposal reaches the user.

## Pinned-input / self-attesting wrapper safety

For a reviewed live script embedded in a dispatch/prelude wrapper that supplies identity pins
(generic packet discipline: `live-command-packet-safety`):
1. Never self-attest: a wrapper must not compute `EXPECTED_*` from the same live target it verifies
   (a tautology).
2. Pin first in a separate read-only step, store privately; the live payload observes, compares, and
   halts on mismatch before the embedded body runs.
3. Relay only booleans, counts and labelled hashes (prefix vs `sha256(value)[:8]`); keep pins off
   command lines (`VAR=value ssh ...` shows in process lists); use a validated private stdin header.
4. Under `set -e`, `VAR=$(failing_cmd)` can exit before the blocked sentinel: `set +e`, capture rc,
   restore, call the blocked function on nonzero.
5. A changed wrapper/transport needs its own review; the embedded script's approval doesn't carry.
Static-audit checklist: expected identities not derived from the same run; destructive tiers
disabled when only read-only scope is proposed; no source update/service action/grant/DB mutation
present; no sensitive echo; embedded script hash unchanged unless re-reviewed.

## Env-file grant-exposure review

For gates that expose behaviour by writing an env-file grant/flag and restarting a process:
- Who receives the grant is the user's principal/audience decision: ask once, plainly, with a
  least-privilege recommendation. The report names operator-supplied values, proof mode and reviewed
  script hash for audit, but the user's plain yes is the approval (no echo-back). A materially wider
  exposure than described needs one more yes/no.
- Unquoted lines (`ATOMSPACE_READ_GRANTS=$PRINCIPAL`) need a narrow allowlist (e.g.
  `[A-Za-z0-9:_@.+-]`) checked before any mutation or sourcing, or a quoting-safe revision. Reject
  unquoted revisions for values needing spaces, quotes, `;`, `$`, backticks, globs, etc.
- Never source unchecked grants: do a non-evaluating inspection first; exposure scripts expecting zero
  grants refuse on a nonempty one; postverify inspects exactly one line and compares sha256/length;
  duplicates block; never print the literal.
- After restart the live process env is authoritative: read `/proc/<pid>/environ` with a fail-closed
  helper, re-validate, compare hash/length, and confirm siblings meant to stay ungranted (workers)
  have zero grants.
- Noninteractive service commands (`sudo -n systemctl restart "$UNIT"`); count service mutations
  (exactly the intended restart, zero others, zero in postverify).
- Proof-mode honesty: a `state_only`/composition proof (granted value composes to the scope,
  non-granted to none, unauthenticated HTTP rejected) is not an authorized-200/wrong-scope-403 proof
  with minted tokens; label it in the proposal and report.
- A same-permission backup of a secrets-bearing env file may hold secrets. Rollback/cleanup of it is
  not auto-run inside the exposure script unless reviewed; include it in the proposal or ask once when
  needed.
- Static audit: `bash -n` on the exact files; comment-stripped counts for dangerous tokens (`*_SHA`/
  `*_LEN` echoes aren't literals); run the packet's own counts before dispatch; a Hermes staging
  correction goes back to reviewers as the exact artifact.

## Hardware/mobile RC verification

- Code plausibility, build success and hardware sign-off are separate states; a build/APK never
  closes a device-visible bug. Require device evidence (exact log lines, on-screen observations).
- Re-ground stale handoffs per sibling repo (`git status --short --branch`, `git log -1 --oneline`,
  cheap gates, the governing test-plan card); "uncommitted fix"/"repo clean" claims are stale until
  checked. Note dirty `file:../` sibling dependencies and decide scope.
- Keep plan-required debug logs through the test; strip later in a logging-only commit. Before asking
  the user to touch hardware: process alive, port listening, ready line in a redirected log, local
  protocol smoke if safe (Git Bash kill: `MSYS_NO_PATHCONV=1 taskkill.exe /PID <pid> /F`).
- A type-only `tsc` failure need not block a transpile-only dev-server hardware test if runtime smoke
  passes, but blocks merge (e.g. `@xterm/headless` v6: fix type-only with
  `InstanceType<typeof Terminal>`, keep the runtime import).
- `MutableSharedFlow` beats `StateFlow` for rapid frames but `tryEmit` can drop: check `baseSeq`
  mismatch -> resync first; a dropped initial full frame is the serious case (verify on hardware).

## Transport-drift and multi-repo state audits

- Four separate states: doc cards (intent), local checkouts, `origin/main` (code truth), live
  services (verify explicitly); stale runbooks often explain "basic" failures. Classify each repo
  (branch, tracking, ahead/behind/gone, untracked, merged PRs) before judging behaviour; label local
  gates local-only with exact commands and outcomes.
- **Transport migrations (SSE -> StreamableHTTP `/mcp`):** check both sides of every edge and every
  dependent client (one stale `/sse` client breaks startup). Smallest durable patch: default
  `streamable-http`, one pure transport->path helper, a smoke proving `/mcp`, legacy SSE inert;
  register local shared-secret headers (e.g. `X-MCP-Local`) with log redaction; verify with a non-prod
  handshake (dummy token, expected prefixed tools discovered).
- Read incident cards through to the superseding root cause and confirm the fix landed; treat
  "preflight required" as a policy question (mandatory, soft-fail, advisory?). Start required sidecars
  with test-only tokens before calling an integration broken; retry tools through their owning
  environment before recording "unavailable".
- Redact but keep shape (`hasToken=true`, `mcpUrl path=/mcp`, dev vs prod). Out of budget -> explicit
  interim report; end with next actions grouped by owner.
- Ops cleanup: narrow doc writes with readback; partial credentials in cards get per-key neutral
  markers (page history keeps old values; rotation is the real fix); sensitive local files are
  audited by metadata only and untracked with `git rm --cached <paths>`.
- Reviewer quota failures are `no_verdict`; proceed on Codex under the user's standing waiver for a
  blocked Gemini lane (`waived/no_verdict`); report only if no reviewer produced a verdict.
