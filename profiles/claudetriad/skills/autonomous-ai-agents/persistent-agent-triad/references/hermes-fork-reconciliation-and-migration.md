Scope: reconciling the Magi-AGI Hermes fork against upstream NousResearch — the overlay-branch method, the Bucket B+ verification gate, CI/E2E guard-contract closure, Windows recovery + review-closure discipline, migration-worktree lessons, and the cross-session compaction-queue spec/implementation lessons.

## Overlay-branch reconciliation method (core/umbrella pattern)

Scope and safety boundary: treat the named sync/full-clone workspace as a hard boundary — never run branch/merge/reset/build commands in the live Desktop install checkout. Start with a source gate: repo root, branch, HEAD, `git status --short --branch`, remotes, fetched `upstream/main`, fork tip, merge-base, fork/upstream commit counts. Keep handoff/planning docs and triad artifacts untracked unless the user explicitly asks to commit them. Do not push — deliverable is a local branch plus evidence until explicit approval.

Overlay-branch reconciliation pattern:
1. Fetch both remotes in the sync workspace.
2. Create `magi/reconcile-<date>` from fetched `upstream/main`.
3. Apply the fork delta as an overlay, classifying every hot/conflicting area as `KEEP`, `DROP`, or `RECONCILE` rather than blind-replaying old hunks.
4. For large subsystem rewrites, a squash merge can be a conflict-surface generator, but the final decision table must explain behavior-level reconciliation, not "accepted ours/theirs".
5. Keep branch-local build/install artifacts out of the final commit unless the repo normally tracks them.
6. Run lockfile gates if dependency metadata changed (`uv lock --check`, with a temp `UV_CACHE_DIR` on Windows cache issues).
7. Run the required build gate (`apps/desktop && npm run pack` for Desktop forks) and focused tests for the keeper features.

Baseline-vs-branch failure classification: when current upstream has known/suspected test debt, do not expand the fork task to fix trunk. Run the same failing test scope on a clean upstream baseline checkout/worktree with identical deps/environment; compare failing test names (not aggregate counts); if `ONLY ON BRANCH` is empty and the same failures occur on baseline, report the gate as mechanically red from inherited baseline debt, not a fork regression — but still preserve the full failure count/output, never call the suite "passed". Focus branch fixes only on failures unique to the overlay.

Route/provider guard reconciliation pitfall: for subscription-only compression guards, upstream may have changed the routing/fallback runtime shape. Closure review should check ALL egress and fallback rungs, not only the obvious primary provider path:
- primary resolution
- auto discovery chain
- task fallback chain
- top-level fallback providers
- sync and async `call_llm` paths
- retry-after-auth-refresh paths
- direct egress calls immediately before `.chat.completions.create(...)`

If upstream adds parameters to response-validation helpers, update test stubs/lambdas to accept the new signature instead of weakening the production guard.

Checkpoint extraction and reviewer handoff: when Claude returns a JSON `result` containing a fenced `TRIAD_CHECKPOINT`, extract it into a durable checkpoint file before routing reviewers. The review packet should cite the extracted checkpoint path plus final `git status`, commit log, changed-file list, diff stat, verification evidence. Mark the monitor/verification task complete only after Hermes independently confirms branch/head/status and checkpoint content. Reviewer dispatch is not complete until each lane returns the required review block — if agy/Codex starts but exits nonzero, times out, or produces only transport output, record `no_verdict`/dispatch failure and inspect/retry; do not advance the triad just because a packet was created or a background process launched.

Bucket B+ supersession discipline (see the dedicated section below for full detail): do not mark a first-submit/session-create bugfix `SUPERSEDED` from commit-title evidence alone — trace the exact runtime path (an upstream REST/API TOCTOU fix can be green while Desktop uses gateway RPC `session.create`); commit presence + focused unit tests is `partial/source-backed` evidence, not a live verdict; reproduce both user flows (open new session/window → type immediately → press Enter exactly once; rapid repeated new-session creation under load) in a packed/dev Desktop run with throwaway userData/HERMES_HOME before calling live bugs resolved; if the exact Desktop path isn't covered or the throwaway flow isn't run, keep the handoff `ACTIVE`.

Hermes control-room cap hygiene: a fork reconciliation can outlive one tool-calling budget even when Claude Code is correctly doing the work in the background. If the session must stop before a final checkpoint: report only mechanical, tool-backed state (branch, HEAD, conflict count, staged/unstaged status, commands observed, exact failures); say explicitly that no reviewer verdicts have run yet if no checkpoint exists; do not infer success from a clean conflict count or passing build while focused tests still fail; resume the same Claude session with a narrow continuation packet rather than starting a new writer session unless the stored session is lost/rejected.

## Bucket B+ verification gate specifics

Bucket B+ verification is a separate runtime gate from source-presence. In the July 2026 reconciliation, upstream commits were present for: false `runtime-not-ready` under gateway load; gateway connecting overlay/`waitForAppReady` coverage; queued prompt drain for background sessions; a REST `api_server.py` same-ID session-create TOCTOU fix — but that was only enough for source-backed confidence + focused test coverage, not a final B+ verdict. Live flows still required a packed Desktop repro: (1) new session/window, type immediately, single Enter — first submit must land, no "press Enter twice" symptom; (2) rapid repeated new-session creation — no divergence, empty orphan sessions, or abandoned created sessions. Until both flows are exercised, classify as `partial`/`not_verified`, not `fixed`.

TOCTOU path-mismatch decision rule: if Desktop doesn't use the fixed REST path (`gateway/platforms/api_server.py`), an upstream fix there does not prove Desktop's `tui_gateway/server.py` JSON-RPC `session.create` orphan/divergence is fixed. If the packed repro proves both flows fixed → mark the idempotent-create handoff `SUPERSEDED` with evidence. If Flow 2 still diverges → apply the fallback to the Desktop JSON-RPC `session.create` path, not the REST API-server path. If not reproduced → keep the handoff `ACTIVE`.

Safe packed Desktop repro isolation — set ALL of these before launching the packed binary (not just profile dirs):
```powershell
$ud = Join-Path $env:TEMP "hermes-cpNN-userdata-$([guid]::NewGuid().ToString('N'))"
$hh = Join-Path $ud "hermes-home"
New-Item -ItemType Directory -Force $ud,$hh | Out-Null
$env:HERMES_DESKTOP_USER_DATA_DIR = $ud
$env:HERMES_HOME = $hh
$env:HERMES_DESKTOP_IGNORE_EXISTING = '1'
$env:HERMES_DESKTOP_APP_NAME = "Hermes CPNN $([guid]::NewGuid().ToString('N'))"
$env:HERMES_DESKTOP_HERMES_ROOT = 'E:\GitHub\Magi-AGI\hermes-agent-sync'
# Optional but recommended if runtime discovery may choose the wrong Python:
# create a throwaway venv, install the repo into it, then pin the packed app to it.
# $env:HERMES_DESKTOP_PYTHON = 'C:\path\to\throwaway-venv\Scripts\python.exe'
& 'E:\GitHub\Magi-AGI\hermes-agent-sync\apps\desktop\release\win-unpacked\Hermes.exe'
```
`HERMES_DESKTOP_IGNORE_EXISTING=1` is load-bearing: without it the packed build may resolve the user's live Hermes backend from PATH, violating the do-not-touch-live-install boundary even with throwaway `HERMES_HOME`/user-data dirs. A unique `HERMES_DESKTOP_APP_NAME` avoids single-instance collisions with the running app. If the backend selects a Python with missing/broken deps, do not shortcut through the live install's venv — create a throwaway venv (`uv venv --python 3.11 <state-dir>/venvs/<name>` then `uv pip install --python <venv-python> -e .`) and set `HERMES_DESKTOP_PYTHON`.

Successful B+ repro evidence pattern: run against a local mock OpenAI-compatible provider with unique prompt tokens; assert every UI submit reaches the mock and the UI displays the echoed response; then inspect the throwaway `state.db` directly — count sessions/messages, group by `session_id`, require expected roles (`user`, `assistant`) per session, require `sessions.message_count` matches persisted rows, fail on any session with zero messages. If an in-harness state query fails from schema drift (e.g. selecting a removed column), don't discard the repro — rerun a direct SQLite verification against the same throwaway DB with current schema introspection. Only after both live flows pass and the DB check shows no empty/orphan rows should the idempotent-create fallback be marked `SUPERSEDED`.

Reviewer gate handling: if agy/Gemini returns quota exhaustion with an empty response, record `no_verdict`, preserve the `conversation_id`, and do not call it triad consensus. Present explicit user choices: wait for quota reset; waive Gemini for this checkpoint and proceed as Claude+Codex evidence (not triad consensus); substitute another reviewer; run the remaining manual/runtime gate before push. If Codex approves but gives a repro command, inspect it against local safety boundaries before relaying — reviewer commands may omit session-specific isolation flags.

## CI/E2E guard-contract closure lessons

Use when a reconciliation PR is mechanically close to merge but one Desktop E2E check remains red around automatic compaction, queueing, or provider-route guards.

1. A threshold fix can reveal a deeper route-contract blocker. If an E2E hangs waiting for a held compaction/summarization request, first prove whether compaction triggered at all (footer/token meter below pre-API threshold, normal mock replies, no `Summarizing thread`/`Queue message` → fixture threshold drift). After increasing the payload, re-check the provider-route guard — the request may now trigger compaction and then fail closed before reaching the mock.
2. Estimator math is necessary but not sufficient: verify the trigger payload with the real estimator (e.g. `estimate_tokens_rough`) against `compression.threshold_tokens`, protected head/tail settings, model context length — then also run/probe the constructed compression route under the same guard as CI.
3. Do not widen production privacy semantics just to green an E2E. When a subscription-only compaction guard rejects `custom`/localhost mock routes, treat it as a product/privacy contract question, not merely a test failure. Admitting loopback/local inference may be principled if it matches the threat model (local-only, non-metered, no third-party egress) but requires explicit owner approval and reviewer closure; otherwise prefer a test-only harness or refocus the E2E.
4. Codex/Gemini closure can catch second-order failures before push — route even a small one-file E2E fixture repair to reviewers if it interacts with a security/privacy guard (example: `auxiliary.compression.provider: custom` would be rejected by the new guard once payload crossed threshold).
5. If Claude times out with a security-adjacent partial patch, save the partial diff, classify whether it changes production semantics, and send a continuation that explicitly forbids unreviewed guard widening — ask Claude to revert or return `blocked` rather than committing an escape hatch blind.
6. Administrative PR gates (e.g. missing `ci-reviewed` label) are separate from source blockers — keep source fixes, reviewer closure, label/admin approval, push, merge, live-install update as separate gates.
7. Owner-approved loopback refinement needs proxy-exact proof, not hand-rolled NO_PROXY matching. Make it default-off and explicit (e.g. `auxiliary.compression.allow_local_loopback_route: true`), admit only parsed literal loopback hosts, keep startup validation and runtime guard in agreement. Delegate to the same effective proxy decision the actual auxiliary HTTP client uses (`_get_proxy_for_base_url(base_url) is None`) rather than inferring a generic loopback token covers every loopback address. Add mismatch tests: `127.9.9.9` with `NO_PROXY=127.0.0.1`; `127.0.0.1` with `NO_PROXY=localhost`; `::1` with IPv4-only bypass tokens — all should fail closed when the client would proxy.
8. Use reviewer-blocker closure before push-to-CI: treat a source-grounded `changes_required` as blocking even after local tests pass; route a narrow fix, rerun focused tests, send a closure packet. If Gemini/agy is quota-blocked with an empty response, record `no_verdict` and ask the user whether to waive before pushing on Codex-only approval.

Loopback refinement implementation checklist:
```text
- Config flag default: false.
- Runtime gate: opt-in AND parsed literal loopback host AND actual proxy decision says no proxy.
- Startup validation: resolve the provider's effective base_url (explicit route base_url else providers.<name>.api/base_url/custom provider entry) and apply the same loopback/proxy predicate.
- E2E fixture: opt in explicitly, route through the actually defined loopback provider (e.g. provider: mock, not an undefined custom alias), and set NO_PROXY to cover the exact mock host used by the test.
- Tests: default-off reject; opt-in admit for exact loopback; public/cloud/private-LAN/wildcard/spoofed hosts rejected; provider-name aliasing preserved; proxy mismatch cases fail closed; startup validation and runtime gate agree.
- Local verification: new loopback tests, existing route guard/compaction slices, `uv lock --check`, `git diff --check`, desktop E2E TS typecheck, direct default-off/opt-in probe.
- CI verification: Linux Desktop E2E remains authoritative when Windows/Git Bash cannot launch Electron.
```

Suggested CI/E2E triage sequence:
```text
1. Pull current PR checks and identify terminal failures.
2. For Desktop E2E timeout: download logs/artifacts/traces; read error-context snapshots; decide whether the held request never started, the queue assertion failed, or teardown hid the real state.
3. For compaction-trigger tests: compute old/new trigger token estimates with the real estimator; confirm setup messages don't prematurely trigger; confirm trigger clears threshold but stays below context length.
4. Probe the compaction route under the same guard: call/validate the configured route with task="compression"; confirm whether the mock/local endpoint is admitted or CompressionRoutingRejected before any request is issued.
5. If route rejected: do not add broad allowed_routes/custom allowances to production; choose explicitly among owner-approved loopback refinement, hermetic test-only injection, or refocused fail-closed coverage.
6. Run local static gates and focused tests where possible; if Electron cannot launch on Windows, state CI Linux is authoritative rather than inventing E2E success.
7. Reviewer closure before push when privacy-route semantics changed or nearly changed.
```

Wording pattern for status:
```text
CP source status: not ready to push.
- Threshold fixture drift was fixed/proven, but that only exposed the route guard blocker.
- The current guard rejects the localhost mock before any held summary request is sent.
- This is a product/privacy contract decision: loopback/local inference refinement vs test-only harness vs fail-closed coverage.
- No push/merge/live install update until the chosen path is implemented and reviewed.
```

## Windows single-writer recovery + review-closure discipline

Single-writer recovery on Windows: killing a Hermes background wrapper for `claude -p` can leave native `claude.exe` children and `.claude/shell-snapshots` shells alive. Before launching a recovery writer, inspect for old packet/workstream strings and kill stale child trees with `taskkill.exe /PID <pid> /T /F`. Do not accept tests/builds produced during the concurrent/orphan period as final evidence — treat as clues only; rerun after the process table and repo state prove single-writer status. After cleanup, capture stabilized state before resuming: branch, HEAD, unmerged count, conflict-marker scan, `git diff --check`, active process list. If persistent `--resume` lanes stall repeatedly with no JSON/stderr/checkpoint, it's acceptable to start a fresh self-contained writer packet, but record the continuity loss and make the packet explicit about actual repo state.

Verification side-effect / staging hygiene: Desktop verification may require local package sync (e.g. missing `bippy` or esbuild platform binaries). If `npm install` is used only to make local verification runnable, inspect `package-lock.json` afterward and discard accidental lockfile churn unless the dependency change is intentionally part of the overlay. Require Claude to stage/commit thematically after verification, then verify the committed range rather than the transient index: `git log upstream/main..HEAD`, `git diff --check upstream/main..HEAD`, changed-file count, clean worktree except explicit untracked handoff docs. For CLI entrypoint changes, distinguish in-process API behavior from process exit behavior — a `main()` can return an integer for tests while `__main__`/console-script wrappers still call `sys.exit(main())` so shell callers get nonzero status.

Review dispatch gates: build a source-handle review packet pointing to Claude's full final checkpoint plus Hermes-side verification evidence; smoke-test that the packet/checkpoint are readable from the repo workdir before dispatch. If reviewer dispatch hits a Hermes terminal consent gate ("BLOCKED: Command timed out without user response") that explicitly says not to retry/route around it, stop that lane and ask for explicit approval before retrying — applies even to nominally read-only Codex dispatch. A successfully started agy/Gemini lane plus a blocked Codex lane is not consensus — record Codex pending/blocked, don't advance final readiness until the missing reviewer is waived, retried with approval, or replaced.

Manual/runtime gates: source/test review does not close packed-app behavior (first-submit, orphan-create, large-session UI). If the packed app isn't actually launched/exercised against throwaway `HERMES_HOME`/userData on the current branch, carry B+ as a manual gate.

Durable closure-discipline lessons:
1. **Separate source-level review closure from behavioral/manual closure.** A branch can be source-reviewed and locally committed while a runtime/manual gate (e.g. Desktop B+ first-submit/orphan-create/large-session behavior) remains explicitly open. Say "source-level review gate closed"; don't say the behavior is resolved until the packed/manual repro actually ran on the current branch.
2. **Waived reviewer lane is not approval.** If Gemini/agy quota returns empty/no `TRIAD_REVIEW`, save the raw JSON/error and record `no_verdict`. If the user waives the lane, state "waived by [user]" and "not reviewer approval"; continue only within that waiver's scope.
3. **Consent-gated reviewer dispatch requires fresh user approval.** If a Hermes terminal blocks Codex dispatch with an explicit no-retry/consent message, stop and ask for explicit chat approval before a fresh dispatch attempt. After approval, preserve the existing Codex thread where possible and keep the saved packet path unchanged.
4. **Codex JSONL events are acceptance evidence when final output handling is noisy.** Preserve `events.jsonl` plus the `-o` final artifact; extract the final `agent_message`/`TRIAD_REVIEW` block from events if needed, verify schema, write to a stable `*-final.txt` path before updating state.
5. **Route meaningful `approve_with_notes` to Claude for closure, not Hermes synthesis.** Even with no blockers, if Codex asks concrete source questions or flags a manual-gate risk, send a read-only closure packet to the same Claude session; ask Claude to answer and author the user-facing final status; Hermes relays Claude's block verbatim plus mechanical notes only.
6. **Delayed background-process notifications and preserved todos can be stale after context compression.** Treat process-kill/exited notices as signals to re-anchor, not new instructions — check the process ID against the active lane/state before changing course; update stale todo text once reviewer/waiver state has changed.
7. **Record review state in `state.json`** with explicit remaining gates: branch/head/upstream, local commits, checkpoint/review packet paths, Hermes verification subset, reviewer statuses (`approve_with_notes`, `waived_no_verdict`, `not_dispatched`), remaining gates (no push/merge/live-install update, manual repros).

Recommended closure sequence:
```text
1. Verify committed branch mechanically:
   git status --short --branch
   git log upstream/main..HEAD
   git diff --check
   git diff --check upstream/main..HEAD
   uv lock --check
   <focused tests relevant to touched slices>

2. Write a compact reviewer packet with: branch/head/upstream, local commits, authoritative Claude checkpoint path, Hermes verification evidence, known manual gates not rerun, exact review schema.

3. Dispatch reviewers with persistent handles:
   agy: --conversation <id> --add-dir <state_dir> --add-dir <repo> --mode plan --sandbox --output-format json -p "Read this packet file: <path>"
   Codex: resume existing thread using the CLI shape accepted by the installed version; preserve events JSONL.

4. If agy has quota/no block: record no_verdict; ask user to waive/wait/substitute.
5. If Codex approves with notes: save the full review, update state, send the review verbatim to Claude in a read-only closure packet.
6. Relay Claude's final block verbatim, distinguishing: source-level review gate closed vs full triad consensus; user-waived lanes vs reviewer approvals; focused mechanical gates vs full test matrix; manual/runtime gates still open; no push/merge/live-install update.
```

Wording pattern:
```text
SOURCE-LEVEL REVIEW GATE: CLOSED.
- Codex: approve_with_notes, zero blocking issues.
- Gemini/agy: no verdict due quota; [user] waived for this checkpoint. This is a user waiver, not reviewer approval.
- Manual/runtime gate remains open: <specific repros not run>.
- Nothing pushed, merged, or installed live.
```

Pitfalls: don't convert `approve_with_notes` into final Hermes-authored prose if the triad mode expects Claude-authored final status; don't let an old successful packed repro on a previous upstream base transfer to a new branch after many upstream commits; don't mark stale background-process kill notifications as active failures without checking the current lane; don't leave preserved task text saying a reviewer is pending/blocked after the user approved and the reviewer actually ran.

## Migration worktree + review-lane lessons

Use when migrating a live Hermes checkout to latest upstream while the current backend runs from a different working copy sharing the same `.git` object store.

Live-runtime worktree boundary: when the user names a dedicated migration worktree and says the main checkout is the live runtime, treat that as a hard safety boundary — run all repo commands with `workdir` set to the migration worktree; never run `git checkout/switch/reset` or exploratory commands in the live runtime checkout (sharing the same `.git` is fine; branch/commit ops are safe only from the named worktree). Start with a source-of-truth gate from the named worktree: `git rev-parse --show-toplevel`, `git branch --show-current`, `git rev-parse HEAD`, `git status --short --branch`, `git remote -v`. Record the boundary in every writer/reviewer packet.

Clean migration branch pattern for "latest upstream + keeper features":
1. Verify the branch is exactly on the requested upstream base.
2. Re-apply keepers as fresh commits; do not cherry-pick divergent WIP history unless explicitly authorized.
3. One keeper per commit where practical.
4. For each keeper: narrow Claude writer packet → focused gates → Codex/Gemini review → commit only after review closure or explicit user waiver.
5. Keep superseded/drop decisions in a decision log separate from implementation commits.
6. Before commit, include both tracked and untracked keeper files in the final gate — `git diff --name-only` omits new test files, so pair with `git ls-files --others --exclude-standard`; stage untracked tests explicitly and rerun `git diff --cached --check`.
7. Add a simple added-line secret/public-hygiene scan before committing upstream-facing work — neutralize local username/path residue in comments/docstrings/tests (`TestUser`, `testuser`) before committing.

Claude max-turn partial diff handling: a print-mode `error_max_turns` after file edits is not automatic failure — inspect the JSON log subtype and session ID; inspect `git status`/diff in the target worktree only; run cheap gates against the actual diff; try a same-session checkpoint-only resume, but if Claude asks for tools outside the allowed scope or times out again, proceed from verified diff evidence and record the partial-exit recovery. Do not commit merely because the diff looks plausible — route reviewers the diff and gate evidence.

Review-lane unavailable handling: if Codex + Gemini review is required but the Gemini reviewer lane fails before review due to auth/tier/provider state (historically Gemini CLI, currently the agy-backed Gemini lane), do not silently replace it or count it as approval. Record it as a review-lane blocker and present an explicit choice: (1) waive Gemini for this specific commit and proceed with Codex + Hermes verification; (2) substitute another allowed subscription reviewer (e.g. Claude Max read-only); (3) hold until Gemini/Antigravity/auth is repaired. If the user waives Gemini for the migration, keep saying so in later packets/checkpoints — continue Codex review and Hermes verification without letting the waived lane disappear from the audit trail. Durable lesson: a failed reviewer dispatch is not a review verdict — don't conclude "Gemini doesn't work" from a transient provider failure.

Dependency keeper gate example: run `uv lock --check` after regeneration; run the tests that prove the changed dependency surfaces directly; if a broader gate fails in an unrelated provider/backend test, isolate the failure and record it as baseline evidence instead of expanding the keeper commit; reviewers should check declaration parity, install/refresh semantics, lockfile consistency, and whether comments overclaim runtime behavior beyond verified evidence. When old WIP contains a durable lazy-target constraint fix, do not mark it "dropped" merely because current upstream has a constraints writer — specifically check whether `_core_constraints_file()` excludes distributions located under `HERMES_LAZY_INSTALL_TARGET`; otherwise a stale durable-target package can self-pin and block its own refresh.

Search/filesystem keeper review pitfall: for Windows cloud-root search guards, reviewers should distinguish filtering output from pruning traversal — `find ... -not -path '*/OneDrive*'` (or similar output filters) is not enough for cloud-placeholder safety, because `find` still descends/stats the placeholder tree before discarding matches. The fallback `find` path needs a `-prune -o` expression before the file/content match branch, and the match branch must carry an explicit action (`-printf`/`-print`) so pruned directories aren't emitted by default printing. For broad Windows home-root searches, gate before the existence/traversal probe when the path is explicitly inside a cloud-sync root, and add warnings/excludes only for broad home-root searches. Treat pre-existing Windows `cmd.exe` vs POSIX/GNU `find` test-shell failures as baseline only after proving the failing path uses `exclude_windows_cloud_dirs=False` and the new cloud-prune tests pass.

Old keeper branch reconciliation: identify old keepers by their tip commits and direct parent ranges, not by `git diff base..old-branch` when the old branch was based on a moving upstream or a grafted/shallow history. Use `git show --no-patch --format='parents/subject/body' <commit>` and `git diff-tree --name-status -r <commit>` to classify the old keeper before comparing to current files. For each old keeper write one of: `ported`, `superseded_by_upstream`, `drop_requested`, `unresolved_followup`, `needs_user_decision`. Do not force an old keeper into "drop" just to finish the migration — if static evidence suggests a residual gap, mark it unresolved and stop before push if the user expected a complete reconciliation.

Desktop/session-window keeper reconciliation: old desktop pop-out/session-window fixes are often superseded by larger upstream rewrites — verify by behavior, not file names: secondary-window URL builder has `?win=secondary` before the hash route; compact secondary windows suppress sidebar/overlays/header affordances where appropriate; session window registry focuses an existing chat instead of duplicating it; new-session scratch windows are not registry-keyed; watch windows lazy-resume/live-mirror instead of building an agent just to observe; stored-session resume uses stored IDs/profile-aware paths with fallback/self-heal for stuck loaders; primary boot refresh/config/model refresh paths are suppressed or harmless in secondary windows. If any sub-behavior is not proven, record the keeper as partially reconciled rather than dropped.

Config-key honor notes during migration: when asked for "live config key read/honor notes," do a static source-backed table and avoid editing `config.yaml`. Examples of the audit granularity expected: `agent.max_turns` is honored when CLI/gateway bridge config into `HERMES_MAX_ITERATIONS` and CLI init prefers `agent.max_turns` over the env fallback. `auxiliary.compression.*` is honored through runtime readers, not only `DEFAULT_CONFIG` (`agent.auxiliary_client._resolve_task_provider_model('compression')`, `_get_task_timeout('compression')`, `ContextCompressor` passing `task='compression'` into `call_llm()`) — don't mark a key unhonored merely because it isn't seeded in the default schema; note timeout floors separately (a very low configured compression timeout may be raised by the compression-specific minimum). `kanban.dispatch_in_gateway` is honored only if both notifier and dispatcher check it before opening boards/spawning work. New STT local config is honored only if the transcribe path reads `stt.local.initial_prompt`/`hotwords`/`cuda_dll_dirs` from config and tests prove the values reach faster-whisper/CUDA preload helpers. Desktop backend-pool YAML keys are not honored just because a pool exists — check whether Electron reads config or only environment variables (`HERMES_DESKTOP_POOL_IDLE_MS`/`HERMES_DESKTOP_POOL_MAX`); mark env-only knobs separately from YAML keys.

## Compaction-queue spec + implementation review lessons

Session pattern: Claude-led architecture spec + Codex adversarial review for a cross-session compaction queue (spec/plan only — no implementation/commit/merge/build/push at the spec stage).

Durable triad lessons:
- Spec-only branches still need tracked visibility for reviewers: use `git add -N <path>` before reviewer packets so `git diff`/review tooling see the full untracked doc while keeping it uncommitted.
- Do not stop at `approve_with_notes` when the note affects ambiguity in the final artifact — if cheap to clarify, route a narrow revision and a quick closure/sanity review so the final file exactly matches the reviewed state.
- Repeated reviewer blockers can be valuable, not churn — treat concrete source-cited `changes_required` as controlling until resolved.
- Final reports in Claude-led mode should be authored by Claude from verified facts; Hermes provides branch/doc path, diff status, review verdicts, exact verification outputs, then relays Claude's user-facing report.

### Architecture-spec pitfalls surfaced

**Provider-name allowlists are often insufficient.** When privacy constraints say "subscription-only," do not equate provider name with route safety — a provider can have both subscription/OAuth and metered API-key routes. The spec must identify the actual runtime call path and the credential mode actually resolved. For Hermes Anthropic compression, the relevant path was:
```text
agent/auxiliary_client.py::_try_anthropic
  -> agent/anthropic_adapter.py::resolve_anthropic_token()
```
`hermes_cli/auth.py::get_anthropic_key()` looked relevant but was not on the compaction path. Reviewer packets should ask explicitly whether source evidence is anchored to the runtime path being changed, not a similarly named setup/status helper.

**Broad exception handlers can defeat privacy aborts.** If a spec introduces a privacy/security sentinel (e.g. `CompressionRoutingRejected`), audit every broad `except Exception` and fallback path between the provider call and the top-level abort decision. Required beyond "abort unchanged": re-raise/bypass the broad summary-failure handler; do not convert the sentinel into a generic summary failure; do not trigger static fallback summaries; do not drop the middle context window; do not retry on the main model or another route; keep behavior independent of user-facing summary-quality flags such as `compression.abort_on_summary_failure`.

**Queue fail-open and route fail-closed are different invariants.** A cross-session coordinator failure should fail open to today's per-session behavior to avoid deadlock. A privacy/subscription route failure should fail closed with messages unchanged to avoid egress or context loss. Specs should name both explicitly and prevent one "fail-open" rule from bleeding into the other.

**Gate 0 must prove the coordinator scope, not just the API shape.** For a cross-profile compaction queue, profile-local `state.db` is not a safe coordination substrate by default: `hermes_state.DEFAULT_DB_PATH = get_hermes_home() / "state.db"` binds to the process/profile home, while desktop/gateway and kanban worker paths can intentionally switch `HERMES_HOME` per profile. Failure mode is silent: `max_concurrent=1` can become "one slot per profile" and every process logs a clean local acquire. Before implementing queue/semaphore code, require source evidence that every participating surface resolves the **same coordinator path**: core `SessionDB`/state path helpers; desktop backend-pool or remote-profile worker launches; gateway session/slash-worker profile overrides; kanban dispatcher/worker assignee-profile launches; any `HERMES_HOME`, active-profile, `get_hermes_home`, and `get_default_hermes_root` path utilities. If cross-profile coordination is required, prefer a root-anchored coordinator path following the kanban board precedent (`get_default_hermes_root()`/root-scoped DB or equivalent) unless a stable, local, non-secret, no-egress provider-account-scoped key exists. Add real multi-process tests with two profile homes under one temp root and assert resolved coordinator paths are equal before asserting contention — mock-only tests miss this class of bug.

**Fairness claims need mechanisms.** Do not claim interactive priority or FIFO fairness unless the design includes a waiter table/scheduler or equivalent mechanism. A leased semaphore with opportunistic polling gives a concurrency cap and liveness via wait-cap/hard-wall bypass, not strict ordering.

### Implementation/review lessons from the Phase 0.5 route guard

(Post-spec-approval implementation slice — preserve the same triad loop, treat implementation closure findings as controlling even when the spec was previously approved.)

**Async guard state must be task-local, not thread-local.** If a privacy/security guard is activated around an async call and held across `await`, do not store guard state in `threading.local()` — in asyncio, unrelated coroutines interleave on the same event-loop thread, so a sibling non-guarded coroutine can observe the guard and be falsely screened. Use `contextvars.ContextVar` for task-local state, reset with the token returned by `set()`, and reuse existing state when present for re-entrant sync semantics. Regression test pattern: (1) start an allowlisted guarded async call and suspend inside `await client.chat.completions.create(...)`; (2) while suspended, run a concurrent non-guarded async task on the same event loop using a route that would be rejected under the guard; (3) assert the non-guarded task sees the guard inactive and completes normally; (4) negative-control against `threading.local` — it should fail by observing leaked guard state.

**Fail-closed means unchanged, even with no provider configured.** For compression privacy guards, "no allowed route available" includes both "every candidate was rejected" and "no candidate was configured at all." Do not carve out no-provider as a generic runtime failure if the generic path can insert a static fallback, drop the middle window, rotate/archive, or otherwise mutate context. No-provider compaction should raise the same privacy sentinel and return messages unchanged; preserve legacy no-provider behavior only for non-compression tasks.

**Distinct privacy-abort messages should not arm generic failure cooldowns.** If the route rejection should be surfaced to the user, carry it on a dedicated field/state rather than `_last_summary_error` or another generic failure mechanism if those fields trigger summary-failure cooldowns, static placeholder reason lines, or fallback behavior. The user-facing warning can say "no allowed subscription route; conversation preserved unchanged" while keeping the privacy sentinel out of ordinary summary-failure handling.

**Test fixtures must model constructed routes, not labels.** When enforcement is on the constructed route, tests cannot make a metered `MagicMock` safe by labelling it `provider="openai-codex"`. Build source-faithful fixtures satisfying the same route classifier production uses (e.g. a `CodexAuxiliaryClient` pointed at `chatgpt.com` for the ChatGPT/Codex subscription route, or an Anthropic wrapper on `api.anthropic.com` with OAuth mode). If broad auxiliary tests used `task="compression"` only as an incidental label while asserting task-agnostic retry/fallback machinery, relabel them to a non-compression task instead of weakening the guard.

**Save full patch bundles before risky continuations.** Claude Code continuations can occasionally leave the worktree unexpectedly reset after timeout/partial failure. Before handing a dirty, uncommitted implementation back for continuation/cleanup, save a complete patch bundle including both tracked and untracked files:
```bash
{
  git diff --no-ext-diff --binary -- <tracked-files>
  git diff --no-index -- /dev/null <untracked-file> || true
} > checkpoints/<id>-full-diff-including-untracked.patch
```
If the tree is later reset, run `git apply --check <bundle>` before recovery, then hand a recovery packet that forbids destructive git operations (`reset`, `checkout`, `switch`, `clean`, `restore`) and starts with `git apply <bundle>`. Do not infer a timed-out continuation failed completely — inspect state, saved bundles, logs, and stashes.

Useful final-review checklist for similar specs: Does the coordinator distinguish "cap full" from "coordinator broken" with typed outcomes? Does coordinator failure fail open, while privacy/provider rejection fails closed? Are untracked spec artifacts and untracked tests included in reviewer-visible diff packets? Is the provider/credential evidence anchored to the actual runtime path? Could a broad exception handler, fallback chain, main-model retry, async helper, or retry-same-provider path swallow or bypass the new abort signal? If async calls are guarded, is guard state task-local via `contextvars.ContextVar` rather than thread-local? Are no-provider and all-routes-rejected cases both fail-closed unchanged for privacy-sensitive compression? Are normal agent turns and background dispatch untouched, with only the compaction operation bounded? Does the config surface obey the project rule: behavioral knobs in YAML, no new user-facing `HERMES_*` env vars?
