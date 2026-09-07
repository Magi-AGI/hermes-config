# Hermes relay-pipe, handoff, and compaction-coordinator architecture

Consolidated from the `hermes-full-fidelity-relay-mode` (D1-D4) workstream and the compaction-queue
root-coordinator workstream. Use this when a triad is planning or implementing changes to Hermes
itself: making it a thinner relay/control plane, building the `hermes handoff` pipe, or building a
cross-session/cross-profile coordinator (compaction queue, kanban, gateway, desktop backend-pool).

## D1-D4 defect taxonomy (relay-pipe fidelity)

The original "full-fidelity relay mode" ask bundled two different classes of defect that took nine
Claude↔Codex rounds to actually separate — the durable lesson is the taxonomy itself, and the rule
that follows it:

- **D1 — lossy relay / summarized packets.** Authoritative Lake decisions and Claude/reviewer text
  can be reduced to summaries, causing regressions in later deck/spec work. The user wanted a
  **convenience pipe**, not a provenance/forensics system: capture an agent's full response/
  artifact once and relay a stable path/handle to the next agent. Hermes should not read and
  re-emit the full body unless the downstream lane truly cannot access the file.
- **D2 — wrong author.** Hermes/GPT should not author substantive Lake-facing prose when Claude is
  the lead. The *posture* fix (a small prompt/profile change) is cheap; **runtime enforcement**
  turned out to be a whole-product egress-control refactor and should not be smuggled into a
  relay-pipe spec.
- **D3 — context budget.** Even with a full response relayed intact, reviewers can still drift if
  docs/checkpoints/reviews themselves consume enough context to trigger compaction. Lean-artifact
  policy is a correctness feature here, not mere token thrift.
- **D4 — premature freeze.** Agent recommendations and the user's tacit agreement to a description
  are not a lock. A lock/freeze requires the user's explicit **full-artifact manual review event**
  (e.g. "I reviewed the full deck; lock the slide order," "I ran the program end to end; freeze this
  interaction model," "I manually tested the whole artifact; this decision can be locked"). It does
  **not** count if it's just "Sounds good," "Approved" after reading only a description, "Claude
  recommends locking this," or tacit agreement before the user personally reviews the complete
  artifact.

**The rule this taxonomy produces:** if one half of a spec becomes blocker-free while reviewers
keep discovering new surfaces for the other half, stop the review loop and present a user scope
decision instead of forcing another round. In this workstream, D1 became small and reviewable (a
profile/config posture, a `hermes triad`-style CLI packet builder, manifest-backed source bundles,
atomic publish, capture classes, hashes, secret/path screening, `LATEST.json`/packet-list recovery,
summaries explicitly labeled `NON-AUTHORITATIVE INDEX`), while D2 enforcement kept expanding into
callback reassignment sites across the whole product, direct terminal returns, result fields,
plugin hooks/middleware/commands/tools/`ctx.llm`, memory-provider lifecycle hooks, ACP/API/TUI/
Desktop/gateway render paths, hydration, auto-title, and telemetry schemas. Splitting D1-pipe+D3+D4
into a shippable Gate 0 while deferring D2 was not evasion — the halves had genuinely different
code surfaces, risk, and readiness. Practical pattern: ask the drafter to name distinct defects and
map them to code surfaces early; ask reviewers to classify blockers by defect/scope, not just by
document section; if reviews keep discovering new surfaces for one defect while another stays
stable, route a resolution packet asking whether to split; if the drafter returns
`needs_user_decision`, stop the loop and relay the decision request verbatim rather than forcing
another round; preserve the deferred half's full surface inventory for the next workstream.

### D1-pipe design checkpoints reviewers should force

- Packet/bundle source text is file-backed, hashed, and recoverable without chat context; summaries
  are explicitly non-authoritative and never the only source copy.
- Capture provenance doesn't overclaim authorship — a local SessionDB row proves bytes existed in a
  role/channel at capture time, not that the user personally typed them.
- Local DB/filesystem tampering is either explicitly out of scope or backed by an out-of-reach trust
  anchor; generated text cannot become authoritative by merely being written to a file;
  `repo_tracked` sources come from committed blobs (`git show HEAD:<path>`), not uncommitted
  working-tree text.
- Atomic publish, path traversal/symlink rejection, pre-copy size checks, post-copy hashing, secret
  screening, and sensitive-override recording are all specified.
- Pointer recovery survives chat compression losing the pointer (e.g. `LATEST.json`, a global index,
  a `packet list` command that doesn't require a remembered workstream slug).

### D2 enforcement warning signs (don't claim this is done without a true boundary)

Reviewers repeatedly found leaks through: callbacks assigned at init and reassigned later by
gateway/ACP/CLI commands; direct `return {"final_response": ...}` paths before finalization;
consumers rendering `result["final_response"]` directly; plugin hooks/middleware/slash-CLI-commands/
model tools and `ctx.llm`; memory-provider lifecycle hooks (pre-compress, session-switch,
session-end) and their tool/schema surfaces; ACP/API/TUI/Desktop/gateway live builders and
hydration; auto-title or other auxiliary-model-derived text; telemetry fields that look structured
but can carry model-authored free text unless typed, length-capped, and provenance-limited. If
implementing D2 anyway, prefer structural gates over discovered deny-lists, but verify the gate is
actually structural: an assignment-time property setter or one enforced installer for all callback
reassignments; an outer user-facing result field (e.g. `lake_final_response`) rather than filtering
the persisted/model-facing `final_response` in place; the model-facing flow must stay full so tool
results and delegate outputs still reach the parent model; plugin and memory egress need explicit
trust/allow-list decisions from the user.

## Lean artifact policy and `hermes handoff` pipe

Recommended Gate 0 shape for D1-pipe + D3 + D4:

1. `hermes handoff capture|list|show` (or equivalent): capture the last/selected assistant response
   as exact UTF-8 bytes from the session DB row, print one path/handle, and **never** render,
   redact, normalize, reflow, or summarize it.
2. Reviewer seeds pass the path/handle and first smoke-test readability before invoking the
   reviewer — a path the child lane cannot read is worse than a summary.
3. One living workstream doc, target ~250 lines, hard warning around 400. Correction notices are
   transient; keep a one-line changelog instead of preserving every scar.
4. Packets carry handles, not embedded bodies, whenever the downstream CLI can read local files.
5. Resolution packets carry decisions/deltas only, not restatements of the whole spec.
6. A `decisions.jsonl`-style log records `proposed`, `acknowledged`, and `locked` states — `locked`
   requires a `review_event` field naming what was manually reviewed/tested (see D4 above).

**Token model:** handle relay is not zero-token magic. The receiving model still pays tokens for
content it actually reads. What becomes near-zero-token is Hermes' own pass-through — Hermes
handles a path instead of reading and re-emitting the body, so Hermes' own context doesn't grow by
artifact size and doesn't become a compaction/drift source.

**Pitfalls:** don't let adversarial review turn a relay-pipe convenience feature into a
tamper-resistant provenance/forensics system unless the user actually raised malicious local-agent
forgery as a threat; don't inline full bundles by default just because "full fidelity" was
requested — full fidelity means lossless source *access*, not necessarily token-heavy prompt
duplication; don't declare D3 a proven root cause without evidence, call it a high-probability
working diagnosis when token bloat/compaction plausibly explains observed drift; choose an
artifact-location default deliberately (workspace-adjacent `.triad/` is often more reviewer-
readable; profile-local `<HERMES_HOME>/handoff/` needs mandatory per-lane grants and a path-open
smoke test).

### Implementation-verification lessons (from the actual `handoff` build)

- **Verbatim capture means the raw stored column, not a rendered/decoded message.**
  `SessionDB.get_messages()` is fine for *selecting/validating* session/message rows and roles, but
  it decodes stored structured content. For byte-identity claims, read the raw `messages.content`
  column by `messages.id` after validation. Structured rows may contain Hermes' internal sentinel
  form (e.g. a literal `\x00json:` prefix plus `json.dumps(content)`), which is acceptable when the
  contract is "fidelity to storage" — but tests and docs must say so explicitly. Avoid `sessions
  export` for capture entirely; export/render/redaction paths can transform text while still
  reporting success.
- **Test the production CLI path, not just helper functions.** Unit-test selection, assistant-only
  row validation, CRLF/unicode preservation, structured raw-column capture, lint thresholds,
  decision-status gating, and config/default resolution — but also add at least one subprocess
  smoke with a temporary `HERMES_HOME` that invokes `python -m hermes_cli.main handoff ...`
  end-to-end. This catches real `SessionDB()` default-path behavior and top-level `sys.exit(main())`
  behavior that function-level tests miss.
- **A new subcommand's return-code propagation has repo-wide blast radius.** If it returns `1`/`2`
  for strict-mode/usage failures, verify `hermes_cli.main.main()` actually propagates integer
  returns to the process exit code, and exclude `bool` explicitly when propagating `int` (`bool` is
  an `int` subclass). Sweep other integer-return subcommands (plugin CLI registration, kanban
  CLI/pass-through, projects CLI, secrets non-TTY, container-aware CLI) as a blast-radius check, not
  just a feature test.
- **Doc/comment closure after a raw-path fix matters** — after moving from decoded/rendered content
  to raw DB reads, search docs, module docstrings, tests, and the plan changelog for stale claims
  ("reads via `get_messages` and writes verbatim," wrong sentinel names, old test counts). A tiny
  doc-only closure ping can be enough when code is already approved, but rerun focused tests after.
- **Repo-code existing is not operational adoption.** A `handoff` command existing isn't enough —
  reviewer/writer seeds must actually use it. Required profile-side follow-up: make
  `handoff lint --strict` mandatory before dispatch, render `proposed`/`acknowledged`/`locked`
  statuses inline, carry the natural-language manual-review-event doctrine, and run a real
  reviewer-lane smoke where the reviewer opens the emitted path and confirms the packet did not
  inline the body.

### Profile operationalization (making the pipe the default path)

A relay pipe is not operational until every loaded author surface actually uses it, not just the
main review skill. A single stale cross-reference elsewhere can override corrected doctrine, because
authors often follow the local template/snippet they're filling in, not a deeper reference file.
Check: the primary skill file, any sibling skill file, and every packet template (especially a
shared `checkpoint_packet_template.md`), including copied or workstream-local template variants.

Correct pre-dispatch order for a source-handle packet: capture/copy each full authoritative body
once → smoke-test readability from the receiving lane's own workdir → render any decision-status
view the packet references → finish all packet content → check the packet doesn't both link a body
and quote large spans of that same body → run `handoff lint --strict --path <packet>` **last**.
Strict lint only proves something about the artifact actually dispatched — rerun it if anything
changes afterward, including adding decision status.

**Never paste `hermes handoff show <path>` stdout into a packet as verification evidence** — that
stdout *is* the protected body, and pasting it re-inlines the exact content the handle exists to
keep out of Hermes context, logs, and downstream prompts. Readability proof should be metadata
only, e.g. `lane=codex workdir=C:/path/to/repo path=C:/path/to/repo/.triad/<workstream>/<artifact>.md
show_rc=0`. If the path is unreadable, the reviewer should return no verdict/blocked, not review the
non-authoritative index instead.

Prefer template section names like `AUTHORITATIVE SOURCE HANDLES / VERBATIM FALLBACKS`,
`NON-AUTHORITATIVE INDEX`, `PRE-DISPATCH CHECKLIST`, `DECISION STATUS` — avoid default template
language that repeatedly says "paste full ... here" unless explicitly inside a labeled fallback
block.

End-to-end smoke after any profile/template edit: create/select a session with a distinctive
marker body → `hermes handoff capture --session <id> --workstream <slug> --label <label>` →
`hermes handoff show <path>` recording only `show_rc=0` (never paste stdout) → render decisions
before final lint → author a packet from the template → assert the marker is absent from the
packet → run `handoff lint --strict --path <packet>` last. On Windows/Git Bash, avoid unquoted
heredocs/backticks when writing smoke packets — Markdown code spans like `` `hermes handoff ...` ``
can trigger shell command substitution; use Python or a file-write helper instead.

Ask reviewers specifically: does any loaded author surface still order lint before decision-status
rendering; does any surface invite pasting `handoff show` stdout; does duplication-checking happen
before final lint; is lint terminal; do unreadable paths produce no-verdict rather than a summary
review; does `.triad/` stay gitignored/local (it may contain sensitive profile/review bodies). A
future `handoff lint` heuristic that compares packet text against linked artifacts for shared spans
would be new repo-code scope, not an incidental profile edit — don't smuggle it in.

### Commit-finalization and rebuild verification for handoff-class changes

- Route commits to the normal writer, but **verify from the control room**: give a narrow packet
  naming the exact branch, staging set, commit split, forbidden actions (no push/rebuild/restart),
  and required evidence. `error_max_turns` after side effects is an inspectable partial state, not
  automatic failure or success — inspect `git status`, `git log`, commit contents, tests, and
  artifacts directly rather than trusting a missing self-report.
- Verify an intended commit **split**, not just two subjects — e.g. a feature commit containing the
  new module/tests/docs/gitignore plus only registration hunks, with a broader unrelated change kept
  in its own revertible commit. Hunk-level verification order matters:
  `git show --format= <commit> -- path/to/file.py` (commit first, then path) — the reverse order can
  display the wrong comparison and make a correct split look wrong.
- Minimum post-commit gate set: clean branch status, last commits, per-commit name-status,
  hunk-level `git show`, `git diff --check <base>..HEAD`, `compileall`, the CLI's own `--help`, and
  focused tests exercising the new subcommand.
- Keep rebuild separate from a live running Desktop instance — don't rebuild/reinstall/restart the
  running app from inside the same live session; hand rebuild/self-packaging to an external session
  after an explicit close/restart gate.
- **After a rebuild, verify the installed entrypoint, not just the source checkout.** Run
  `command -v hermes` and `hermes <new-subcommand> --help` from the rebuilt environment — a source
  checkout containing the code is not enough if the venv/launcher still points at a branch that
  doesn't expose it. If a probe returns an argparse `invalid choice`, check
  `git branch --show-current`, `git rev-parse --short HEAD`, and whether the branch containing the
  new commits was actually merged/cherry-picked before the rebuild ran. Distinguish a missing-command
  `rc=2` from real strict-lint behavior — rerun the probe only after `--help` proves the subcommand
  is registered; expected installed behavior is a clean file `rc=0`, a violating file `rc=1` with an
  explicit violation line. On Windows, prefer `C:/...` paths (or the write-file tool) for native
  Python probe fixtures — Git Bash `/tmp/...` paths can be misinterpreted by native Windows Python.
  Verify remote hygiene independently with `git ls-remote --heads origin <branches>` and
  `git branch -vv` rather than trusting another session's pasted "I pushed" report.
- Final-report recovery if the writer produced commits but no closing block: write a compact
  verified-status packet from control-room evidence only and ask the writer for a no-write
  user-facing report stating explicitly that commits are local/unpushed, nothing is locked until the
  manual review gate, the writer self-report was missing so correctness rests on independent
  verification, rebuild belongs to a separate session, and any quota-blocked reviewer lane produced
  no verdict.

## Root-scoped compaction/coordinator pattern (cross-profile locking)

Use this whenever a Hermes implementation introduces a cross-session or cross-profile coordinator —
a SQLite semaphore/queue for compaction, kanban, gateway, desktop backend-pool, or any other
multi-profile worker herd.

**Core lesson:** do not treat a similarly-named existing database as a shared coordinator until
Gate 0 proves the exact path identity across every participating process. Profile-local `state.db`
is anchored to the active/profile `HERMES_HOME`, and desktop/gateway/worker processes can
legitimately switch `HERMES_HOME` per profile — so a semaphore living in profile-local `state.db`
can silently become "one slot per profile," making `max_concurrent=1` look healthy in isolation
while doing nothing to bound the real cross-profile herd. Prefer a root-scoped coordinator path
following the kanban-board precedent: resolve through `get_default_hermes_root()` (or the project's
equivalent), use a dedicated coordinator DB when lifecycle/schema needs differ from the existing
root DB, allow a path override only for tests/unusual deployments (never for behavior tuning), and
resolve the path at call time, not at import time.

### Gate 0 proof checklist (before any queue behavior or call-site wiring)

1. Add only root-path helpers first (e.g. `compaction_home()` / `compaction_db_path()`).
2. Run **real subprocesses**, not threads or mocks, under one temp root with divergent profile
   homes: `HERMES_HOME=<root>`, `HERMES_HOME=<root>/profiles/a`, `HERMES_HOME=<root>/profiles/b`.
3. Assert all coordinator paths are identical and equal to the root-scoped DB; assert profile-local
   `state.db` paths differ — this contrast *is* the regression assertion.
4. Add call-time resolution tests: import under root/profile A, then change `HERMES_HOME` or the
   override before calling the helper from root B — a cached path must fail this test.
5. Assert helper import/path resolution creates no DB/WAL/SHM files by itself.
6. Negative-control the test by temporarily reverting to the rejected profile-local substrate — it
   must fail. Remove all negative-control residue and grep for it before checkpointing.

### Slot-primitive review checklist

Keep typed outcomes distinct: `ACQUIRED`, `DENIED`, `COORDINATOR_ERROR`. `DENIED` means only that a
successful transaction observed the live slot count at/above max — any `sqlite3.Error`, unexpected
exception, malformed config value, or version skew must become `COORDINATOR_ERROR`, never `DENIED`,
so callers can fail open rather than freeze compaction forever. Use an atomic write transaction
(`BEGIN IMMEDIATE` or equivalent) around reclaim/count/insert so two contenders can't both count
zero and insert. Add real cross-profile multi-process concurrency tests with `max_concurrent=1` that
assert **non-overlapping hold intervals**, not just "each holder saw count 1" (a profile-scoped bug
can pass count-only assertions). Add first-use/schema-contention tests where multiple processes race
an empty coordinator root. Diagnostic reads must be side-effect free on a missing DB (missing DB can
legitimately mean healthy-empty; a malformed existing DB should return an error shape, not a false
healthy zero). If a schema-version constant exists, either stamp/read real metadata or remove the
constant.

### Config, rollout, and runtime-wiring checklist

- Keep feature defaults dark until rollout is explicitly approved (e.g. `enabled: false`); route/
  path-override env vars are distinct from behavior tunables — behavior tunables belong in config,
  not `HERMES_*` env vars, unless the project's conventions say otherwise. Update stale tests/
  comments from "config absent" to "config present but default-dark/no activation." Add no-caller/
  no-wiring guards using AST/import/call checks, not brittle substring searches (prose/docs may
  legitimately mention the symbol).
- Place admission after any narrower per-session lock but **before the first external side effect**
  (for compaction: before `memory_manager.on_pre_compress`, status emission, summarizer calls,
  archive/rotation, or message mutation). Treat `DENIED` as a true no-op — messages unchanged, no
  pre-compress hook, no user-facing "compacting/compressing" status, no rotation/archive, and normal
  turn/tool flow continues; if a caller previously announced compaction before invoking the runtime
  helper, move that status inside the helper after admission. Treat `COORDINATOR_ERROR` and
  version-skew/import `AttributeError` as **fail-open** (compact unbounded rather than freezing
  compaction forever) and keep it distinct from `DENIED` in both behavior and metrics. Add explicit
  escape hatches for fit-failure pressure (hard-wall bypass using the actual context-budget variable,
  not the ordinary compaction threshold) and progress insurance (wait-cap bypass firing only on the
  next natural re-check after the pending duration exceeds the cap, not via a background wakeup).
  Start lease refresh only while work is actually running, bound refresher tolerance to at most one
  TTL, and release slots in the same outer finally/cleanup path as the per-session lock. Add static
  and runtime tests for user-visible status truth: no pre-call "compressing/compacting" status from
  caller branches that can later be `DENIED`; a first denial is silent; delayed queued notices must
  not contain the status marker the gateway maps to "compacting."

### Observability checklist

Use the project's existing lightweight metrics sink before adding an external dependency (e.g. an
in-process counters/gauges module). Disabled/default-off paths should record no queue metrics and
should not import or open the coordinator — metrics should describe a queue that actually ran, not
a feature that's merely configured. Record slot-load gauges from committed transaction results
rather than polling the DB just to fill a gauge. Keep `DENIED` counters separate from fail-open
counters (`DENIED` means the queue successfully observed capacity; `failopen{reason=
coordinator_error}` means the queue is *not* enforcing the bound and should be alertable). Record
wait seconds before clearing pending state on wait-cap bypass, and count reclaimed expired slots by
amount, not just once. Read-only diagnostics may inspect slot load but must not create the
coordinator DB on a cold root and must not report a corrupt/unreadable DB as healthy zero — return a
normalized `{ok, error, slots_in_use, slots_max, holders}` shape instead of raising in UI/CLI paths.
When adding such diagnostics, narrowly update stale "only compaction path may import the
coordinator" tests to allow the diagnostics module to call only the read-only load helper, while
mutating primitives (`try_acquire`, `refresh`, `release`) stay confined to the coordinator and
runtime compaction path.

### Reviewer-packet pitfalls specific to this class

Include untracked files explicitly — plain `git diff` omits new coordinator modules/tests. If a
reviewer reports a packet path outside its sandbox/workspace, inline or bundle the diff and
verification evidence instead. Treat a child agent's self-report as untrusted until independently
rerun — if a child reports tests were gated by permissions, try the same command directly from the
control room before asking the user to decide (the parent session may have permission/environment
access the child lacked). If a writer exits at max turns after edits, inspect partial state and run
tests before deciding whether to continue, checkpoint-only, or roll back.
