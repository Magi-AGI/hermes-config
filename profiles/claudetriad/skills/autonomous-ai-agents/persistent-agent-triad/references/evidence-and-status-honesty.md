# Evidence and status honesty

How the control room (Hermes) reports triad status truthfully and verifies evidence before it
counts. Read this before telling the user that something is reviewed, closed, verified, or blocked;
before building a live command packet with a static audit; and when work is paused, long-running,
or crossing a compaction or workdir boundary. Reviewer transport mechanics live in
`references/reviewer-transport.md`; Claude session recovery in `references/claude-print-mode-recovery.md`.

## Approval scope in one place

- A plain go-ahead resumes the stated authorized scope; require no phrase, hash or echo-back.
  It does not expand scope, accept a design or ratify every proposed omission. Perform reversible
  implementation and reads within scope; honor staging/commit restrictions and never infer commit
  permission from edit permission.
- Ask one plain yes/no with a recommendation only at real boundaries (push/merge to shared branches,
  deploy/restart/prod, public wiki writes, destructive steps, credentials, money, genuine tradeoffs)
  and only when the go-ahead already given did not describe that step.
- Reviewer approval is not an owner go-ahead and vice versa; a waived lane is never approval. Runtime
  consent blocks ("user has NOT consented", "Do NOT retry") are authoritative: stop and ask plainly.

## Don't overclaim consensus or review status

- Do not call a draft "through triad review", "reviewed", or "directionally stable" unless the
  required reviewer lanes produced real verdict artifacts, or a lane was waived. A Claude-only draft is
  a Claude checkpoint.
- When asked "did this go through the triad?": stop drafting, inspect state/log/artifact paths for
  the latest Codex and agy/Gemini verdicts, and answer plainly: "Claude-only", "Codex only (Gemini
  no_verdict)", "Codex only (Gemini waived/no_verdict)", or "triad reviewed". If review didn't happen,
  don't defend the draft; route it through the persistent reviewer handles.
- Partial closure is reported as partial: "Claude + Gemini done; Codex and final Claude resolution
  pending" is not triad-closed.
- Lead lane blocked (auth/policy/quota/setup) while reviewers work: preserve the exact blocker (raw
  error, no secrets), label reviewer output **preliminary dual review only**, keep reviewer lanes on
  their existing session IDs, and when Claude returns relay the original packet plus reviewer output
  for synthesis. Substituting a different lead is the user's decision. Avoid "the triad agreed" or
  "Claude approved" unless Claude actually produced the checkpoint/resolution.
- Keep `ready_for_review` distinct from `ready_to_publish/run/deploy`, and "source-approved" distinct
  from "runtime-verified" ("Codex has no source blockers, but Unity has not imported the assets yet").
- Transport failures, quota text, timeouts, empty output, metadata or clarification replies are
  `no_verdict`, never approval. Under the user's standing waiver, proceed on Codex's verdict when the
  Gemini/agy lane is blocked/dead and label that lane `waived/no_verdict`.
- "Misses the forest for the trees" or "sounds AI-voiced" is a workflow correction: reframe at the
  message level, then review the revision; record the correction in draft/state immediately.

## Caveated reviewer results

- agy/Gemini can return wrapper `status: ERROR`/quota while still carrying a complete
  `TRIAD_REVIEW` block. Inspect the extracted block before deciding:
  - complete, source-grounded block against the current packet: advisory until a same-conversation
    confirmation (no tools) restates the same verdict and blocker status; only then count it, with a
    wrapper caveat and the error text preserved (procedure: `reviewer-transport.md`, status/content
    mismatch);
  - no complete block: `no_verdict`. If feasible retry once with a compact self-contained packet in the
    same conversation ID.
- A caveated verdict covers only the diff it read. If code changed afterward, it is not closure
  approval for the new diff: rerun, or if the lane is still quota-dead record it `waived/no_verdict`
  and close on Codex.
- Stale-path or stale-checkpoint reviews (reviewer read an old packet) are `no_verdict` until rerun
  against the correct packet.
- When the caveated verdict is what stands behind a real-boundary action (deploy, prod write), say so
  in the single yes/no to the user rather than presenting it as clean approval.

## Hermes verifies; child reports are context

- Accepted work is verified by Hermes with real commands. Claude's self-reported tests, especially
  after a partial or nonzero run, are context, not acceptance evidence.
- Distinguish an unavailable child capability from an explicit runtime consent block before retrying
  verification. Run an already-authorized check from the control-room surface only when doing so does
  not evade the child's access boundary. If a tool says consent was denied or timed out, stop and report
  the gated command; after the user requests a fresh attempt, re-present that same command through its
  consent mechanism and proceed only if accepted. Record both the child's limitation and the actual
  control-room result; changing surfaces is not consent.
- Spot-check load-bearing source claims with primary tools (MCP `get_card`/`find_in_card`, file reads,
  `git`/`gh`) before recording durable state or presenting a source-supported conclusion.
- Architecture claims need the actual runtime call path, not a similarly named helper: a setup/status
  helper can have different precedence and produce false claims. For provider routing, privacy guards,
  exception propagation, or fallbacks, ask reviewers whether sentinels can be swallowed by broad
  `except Exception`, fallback chains, or retry-to-main-model paths.
- Reviewer packets must contain valid evidence, not failed command scaffolding. Inspect generated
  packets for quoting/heredoc failures before routing. If reviewers flag malformed verification output,
  rerun with shell-safe commands and route the corrected evidence through Claude resolution; don't
  declare consensus directly.
- **Pre-review smoke probes:** before dispatch, run one or two cheap adversarial probes against the
  new API boundary instead of trusting only the lead's green list (e.g. a probe passing `evidence=None`
  exposed a raw `TypeError` instead of the domain error). Good probes are small, deterministic, and tied
  to the packet's contract: malformed input raises the domain error; one-shot iterators are supported
  or fail closed consistently. A micro-fix before review saves a review round.
- **Verify after workdir/context boundaries:** when packets/logs live under a Hermes profile directory
  and Claude runs from a repo workdir, the child may confuse paths or synthesize from conversation
  context. Confirm the packet/log files exist from Hermes and verify key evidence before treating the
  stage as done.
- Label proof modes honestly: composition-only proofs separately from true end-to-end smokes;
  Editor-simulated separately from device proof; visual/layout evidence separately from rules-path proof.
  For workflow changes, prompt export proves instruction injection and hypothetical answers prove
  scenario reasoning—not operational delivery. Prove delivery with a real bounded artifact and actual
  tool execution; prove steering with genuine owner messages while actionable work remains. Never
  manufacture continue/pause messages, infer a child's injected prompt from dispatch arguments, or
  claim stop behavior from a pause arriving after completion. Report unexercised behavior as partial.
  Never say CI passed, tests passed, or a deploy ran unless the output shows it.
- For validation harnesses, classify each check as real-source execution, source inspection, synthetic-record
  handling, or specification invariant; synthetic inputs prove harness behavior, not the source system.
  Keep expected-current-defect witnesses and blocked checks separate from passes. A blocked check's
  declared evidence tier describes what it would need, not evidence it gathered. Recompute check totals,
  rule rollups and evidence totals from per-check results, separating integrity checks from rule checks;
  a metadata registry validates declarations, not whether test bodies supply the promised evidence.
- Mutation-check critical rejection tests against a scratch copy with the relevant guard removed; a green
  negative test alone can be vacuous. Report mutation evidence at its actual granularity: one failing
  test function does not independently establish every bundled assertion inside it.

## Review bundles and closure after code changes

- Route concrete `changes_required` findings to Claude for an evidence-based disposition even if the
  other reviewer approved; do not turn the verdict label into independent delivery authority. Match
  review depth to the owner's current lifecycle phase and action. For an exploratory prototype, Claude
  may deliver the authorized slice with disclosed disagreement; explicit informed owner acceptance is
  not re-gated absent material new evidence. For a fix Claude accepts, verify the changed behavior,
  refresh the diff and request focused review of the semantic delta rather than another full audit.
  Report unresolved risks honestly and preserve credential, irreversible-action and scope boundaries.
- Refresh any full diff bundle after a post-review fix before using it as archival or closure context;
  Codex may approve current source while flagging the stale bundle as process debt. Include untracked
  files explicitly:
  ```text
  git status --short --branch
  git diff --name-status -- . ':(exclude)<unrelated-dirt-glob>'
  git diff -- . ':(exclude)<unrelated-dirt-glob>'
  git ls-files --others --exclude-standard -- . ':(exclude)<unrelated-dirt-glob>'
  git diff --no-index -- /dev/null <untracked-file>   # each untracked implementation file
  ```
  Then grep for the exact fix markers the blocker required before claiming the bundle is current.
- A packet change after review needs a narrow delta confirm-review (changed excerpt + new hash), not a
  full re-review; unchanged artifacts are not re-verified.
- For a reviewer-requested comment/doc correction, make the smallest edit and compare the tested
  snapshot with the final diff. Verify that the delta changes no executable behavior; retain the original
  test results with their actual pre-edit scope rather than rerunning passing groups for presentation.
  Run only a relevant documentary/static check when needed. Re-route a changed guarantee or unresolved
  semantic claim narrowly to Claude and the concerned reviewer; a proved wording-only correction does
  not automatically require another review round. When fixing an overbroad invariant, search nearby
  helper docs for the same claim.
- Resolve meaningful `approve_with_notes`: if a note exposes ambiguity a small clarification would
  remove, route a narrow Claude revision plus quick closure review so the file the user receives is the
  file reviewers approved. Claude authors the final status; Hermes relays it.
- Delta claims on dirty WIP: if excluded files were already dirty before the step, "forbidden files
  untouched/clean" is misleading. Capture pre-edit status/snapshots and report the narrower truth:
  "pre-existing WIP in X remains; no delta from this step."

## Packaging vs merge are different decisions

- Packaging (stage exact reviewed paths, exclude unrelated dirt/LFS, commit, push the feature branch,
  open the PR, poll checks) is not merging. Verify the commit's path list with
  `git diff-tree --no-commit-id --name-status -r <commit>`, reconcile with `origin/main`, rerun
  verification, and report merge/deploy/restart/live actions as explicit non-actions unless covered.
- Before a merge, inspect `.github/workflows/*`: if pushing to `main` triggers dev/prod deploy jobs,
  the merge is a deploy boundary. If the go-ahead the user gave did not describe the merge and its deploy
  side effects, ask one plain yes/no naming them (PR order, merge method, branch deletion, deploy jobs
  that will fire, no manual deploy/restart). A plain yes is enough. PR-triggered deploy jobs skipped on
  `pull_request` events are recorded as skipped, not passed.
- Details: `triad-review-workflows/references/git-pr-and-ci-hygiene.md`.

## Claude final prose unavailable, but work is done

- If artifacts are verified and reviewers have no blockers, a Claude quota/session failure on the
  final-prose step is a report-lane issue, not a build failure; record the exact error.
- Hermes may relay a temporary status strictly from verified evidence (paths, verifier output,
  verdicts, caveats, next boundaries), with no new decisions; flag in state that authorship fell back.
- When Claude is back, resume the same session ID and ask for the final report. Audit it against the
  verifier snapshot before relaying (abbreviated/stale hashes, over-broad "privacy-clean" claims,
  dropped caveats). On a factual mismatch send a tiny correction packet to the same session rather
  than editing Claude's words; save the corrected report as the superseding checkpoint artifact.
- Don't use this fallback when a reviewer returned `changes_required`/`blocked`, verification is
  stale after a late change, the report needs a substantive product/editorial decision, the user asked to
  wait for Claude's wording, or Claude failed before implementation/closure (the fallback covers only
  the last prose step).

## Exact-packet audit discipline (live command packets)

Reviewer approval of a plan is not enough for a live/server packet: the packet's own static-audit
section is an artifact, and the audit can be wrong while the script is safe (a correct
`changes_required` can be about audit honesty, not runtime behavior).

Observed audit bugs:
- Comments quoting the literal being counted inflate counts (self-referential counts). Describe "the
  production DB hostname literal" instead of reproducing it, unless the count is meant to include it.
- Broad greps (e.g. `reconcile`) match read-only check names and prose; grepping `*.sh` in a checkpoint
  dir also hits local wrappers; forbidden-symbol greps trip on comments naming the boundary.
- Sensitive-echo greps matching `$VAR` miss `${VAR}`; `echo "$(...)"` can leak secrets from a command
  substitution even when visible output looks clean. Compute first, echo only sanitized variables.
- Naive branch parsers treat `if echo "$OUT" | grep ...` as an emitted sentinel; match real
  `echo "GATE..."` emissions only. A caveat printed after the "terminal" sentinel lines means they
  weren't terminal.
- Source==destination hash after copy proves faithful copy, not that the source was the reviewed file.
- Loose boolean risk flags absorb ambiguous input; validate exact `0|1` and fail closed.

Pattern:
1. Run every audit command before reviewer dispatch and before the boundary yes/no; attach outputs.
   Never let anyone rely on an unexecuted "expected 3" table.
2. Split dangerous-action greps (comment-stripped, action-specific: real task names, mutators, token
   generation, service restart/enable/stop) from expected-literal counts (exact count plus reason).
   ```bash
   SCRIPT=the_reviewed_gate_script.sh
   EXEC_ONLY=.audit_exec_only.sh
   grep -vE '^[[:space:]]*#' "$SCRIPT" > "$EXEC_ONLY"
   ```
   Forbidden/mutation/sensitive-output greps run on `$EXEC_ONLY`; required-presence counts run on
   `$SCRIPT` when comments may legitimately name guards. Syntax-check the script and embedded heredoc
   bodies with an extractor that finds the real marker. Remove temp audit files before dispatch.
3. Assert terminality per branch: the exact final sentinel sequence, not string presence.
4. Pin artifacts: assert the reviewed source hash before copying, then the installed destination hash
   against that same pin.
5. Rerun the full audit after any edit to packet text or script.
6. Ask reviewers to confirm counts from the exact commands: audit only the reviewed artifact? comments
   vs executable lines handled per grep? `$VAR`/`${VAR}`/substitutions in `echo` covered? sentinels
   terminal on every branch? risk flags exact-value?
7. Preserve evidence on post-mutation failure: don't auto-cleanup, stop, or "recover" unless recovery
   was part of the described, reviewed scope.
- For env-grant/read-exposure packets: verify env values are shell-safe or correctly quoted before
  sourcing/writing; prefer noninteractive service commands (`sudo -n systemctl ...`).

## Dry-run mismatch and output whitelists

- A dry-run text mismatch is a stop condition even with exit code `0`.
- Idempotent steps can legitimately vanish from a plan (`exists: /var/log/<svc>` instead of
  `[plan] mkdir -p ...`). Verify the source of the mismatch read-only (metadata/counts, not file
  contents near secrets). If what will run now differs from what the user okayed, give one plain yes/no
  with a recommendation (e.g. continue the remaining enumerated commands, treating the exists-line as
  informational). On yes: revalidate target binding and preconditions, run only the remaining
  commands, read back immediately, and report the stop and continuation honestly.
- Revalidate host identity with the same normalization as the trusted preflight; a changed command
  shape creates false mismatches. Use metadata-only, adequately privileged checks for install roots.
- Keep host keys, endpoints, account IDs, ARNs, and secrets out of closure files (hashes/counts instead).
- Honor a packet's declared output list. If `state.json` isn't in it, say the state file remains
  unadvanced by design and advance it as a separate declared bookkeeping step, reported afterward.

## Ledger closure: new findings don't silently reopen a closed slice

- The user accepting a recommended option is a scope decision: restate the interpretation briefly, act.
- Keep a small control-room ledger under the checkpoint directory (not a repo doc unless asked) with
  **Closed** items (hard evidence: artifact path, hash/dimensions, evidence class) and **Active
  nonblocking follow-ups** with stable handles and precise ownership (layout vs renderer internals,
  runtime QA vs device proof).
- A newly found, separately owned issue is logged as a future slice, not a regression that reopens the
  narrow fix. Useful phrasings: "Closed: ... Editor-simulated portrait, not device/WebGL." / "Open
  nonblocking: board-positioning follow-up, not a label-cap regression." / "Not claimed: direct
  injection is layout evidence, not rules-path proof."
- For section/manual-lane returns with mixed outcomes, do not hide completed work behind one broad
  `needs_user`/`needs_lake` status. Report **done**, **local-only**, **not recommended**, and
  **optional decision** as separate bullets; explicitly say whether more live writes are recommended.
  If a parent coordinator will reconcile, write a section-local parent-return snippet and leave parent
  dashboards/section-return folders untouched unless the user explicitly asked to edit them.
- Update state and have Claude author the next-slice menu.
- Classify holds before presenting a decision queue: genuine user policy/tradeoff, coordinator scope or test-slot ruling, retrievable evidence, or already-authorized action. Do not promote a worker's pause-lift or test-authoring request into a new user approval gate; authoring and execution are separate scopes. Resolve coordinator bookkeeping locally, retrieve available evidence, and ask only genuine user choices. Accepting named policy recommendations resolves those choices only, not deployment or unrelated holds.
- Preserve acceptance granularity: a verified draft correction closes its documentary finding only; targeted red-to-green tests establish the covered regression slice, not the whole track. Keep draft acceptance, design soundness, reviewer coverage and deployment readiness separate so a green slice cannot erase held acceptance criteria.

## Full-fidelity relay: summaries are indexes, never authority

Failure pattern: a packet keeps the gist but drops exact wording or locked decisions, and an agent
optimizing from the summary reverses an approved change.

- The authority is the complete source bundle: latest user instructions, Claude checkpoints and
  resolutions, both reviews, design paste-backs, decision ledgers, current artifact text, diffs,
  verification output. Accuracy outranks token efficiency.
- Packet shape: `NON-AUTHORITATIVE INDEX` → `AUTHORITATIVE VERBATIM SOURCE BUNDLE` (full text or
  readable paths) → conflict rule (latest user decision and verbatim source beat the index) → reviewer
  instruction to return `blocked`/`changes_required` if the bundle is missing or unreadable.
- Prefer source handles: capture once, pass a stable path, make the reviewer smoke-test readability.
  A path the child can't read (outside `--add-dir`/workspace) is not a relay and is worse than a summary.
- Templates must not default to `<summary>` for git status, changed files, tests, diffs, or decisions;
  use verbatim output, complete file lists, exact paths. Deck/design bundles repeat locked slide order,
  slide jobs, narration source, banned strings, pending confirmations, design-baseline status.
- Compression safety for control-room sessions: `hermes config set compression.abort_on_summary_failure true`
  keeps the session intact if the summarizer fails, instead of silently dropping the middle window.

## Parallel agents: attribution and canonical artifacts

- A concurrent agent is not evidence of interference. Name a suspect only with a direct tie to the
  same mutation surface: unexplained changes in the exact scope of the same worktree; the same card IDs
  or MCP mutation methods in logs; a write-capable process aimed at the same script/endpoint; git or
  card-history changes in the guarded window attributable to that lane.
- Otherwise report visible-but-not-suspected: "A separate Claude process is running in `<workstream>`
  with write tools, but nothing ties it to this repo/card path, so I don't suspect it."
- Before the next mutation, compare a process/git/card-history snapshot (secrets stripped) against the
  task surfaces; if suspected, tell the user which process and why, and pause mutation.
- If parallel attempts produced competing specs/plans for one checkpoint: re-read `state.json` after
  any external-modification warning, pick a canonical base (usually the richer reviewed one), have
  Claude reconcile material deltas, put a `SUPERSEDED` banner on the other, update state, report one path.
- "The background writer is still running; I won't launch a competing writer" is a valid status.

## Draft vs publish write scope

- "Write a draft" or "a card and snippet I can pass to another session" is not approval to publish a
  live wiki/archive card. Default to a copyable draft in chat or a local artifact.
- Show the draft promptly (reuse fresh evidence), then review; don't hold a handoff draft for reviewer
  closure unless it is the final public write packet.
- Publishing is a separate externally visible write: one plain yes/no if not already okayed, then
  backup/readback/history/render verification. Planning-doc writes are not public writes.
- If the write tool is missing, report the reload/next-session path rather than fragile auth routes;
  report the ready draft and the blocker separately and say whether any live write happened.

## Status during long or paused work

- **Paused at a boundary, not stuck:** say it directly ("Not stuck; paused before push. Recommended:
  push the branch and open the PR, no merge."). Name the completed evidence in one or two bullets, the
  exact boundary (push, deploy, manual evidence only the user can produce such as a Unity TestRunner
  export), and the recommendation plus options in plain chat text, not only in a choice widget. Resume
  immediately with a narrow packet once they answer. Local commits and closure docs are not pause points.
- **Heartbeats during long work:** require delegated executors to return intermediate results at major
  phases, including implementation and deployment, rather than withholding status until final completion.
  Do not leave the user watching an hour of silent execution. Report the latest verified stage, current
  activity, remaining acceptance criteria, and any actual approval gate. A status request is not an
  interruption: obtain a bounded read-only snapshot without launching a competing writer, then resume.
  Prefer completion notifications and bounded checks over fixed multi-minute supervisory sleeps.
  Heartbeats are transport notes, not acceptance; visible progress must not replace safety checks.

## Planning pivot from live/deadline to recorded/async

- When the user says the live slot or deadline is gone but the structure stays, treat it as an
  authoritative checkpoint decision: capture their verbatim text, have Claude author the pivot synthesis
  and list doc/state updates, close the old open question in the ledger.
- If Claude's synthesis is valid but it couldn't write, Hermes persists it and propagates mechanical
  doc/state edits, labelled "Claude-authored synthesis, persisted by the control room".
- Run a categorized stale-phrase sweep: pending-confirmation phrasing, hard-date/event-week framing,
  "critical path" tied to the old event, proxy channels treated as emergencies. Re-run hygiene checks
  on viewer-facing drafts after wording changes.
- Typically the recorded form becomes primary, the companion becomes the public route/handout,
  live-load gates become conditional, and public-route verification stays required. Resolved
  questions become constraints across active docs; historical packets stay intact.

## Ownership/policy blockers vs syntax blockers

- A packet can be mechanically exact and still not ready because the gap is ownership, policy, or
  sequencing: another agent owns that card/file class; a parallel migration could overwrite the edit;
  the edit changes a reader-facing policy outcome (broken link → permission wall); post-write
  verification criteria are missing; causality was inferred from a timestamp/cache artifact.
- `changes_required` on those grounds blocks the write even if reviewers agree the needle is sound.
  Don't ask the user to okay the write; relay the full blocker to Claude to accept/reject each point and
  name the missing evidence or owner decision. The next step may be one owner question, not another
  review. Keep the draft non-executable until ownership, destination, and verification are settled.
- A parallel workflow owning a class of targets presumptively owns current instances unless it
  disclaims them. Prefer handing the owner exact OLD/NEW needles over editing directly when a
  full-replacement migration could drop the edit ("mechanically verified, not approved", plus the
  collision concern and direct questions). Evidence that changes the theory goes back through
  reviewers; an exact-second `updated_at` shared across many records is a recompute, not ownership.

## Post-compaction reviewer-gate recovery

- Reload only skills marked `[SKILL_PRUNED]`; re-check each pending task against current artifacts
  (evidence exists, statuses green, reviewer outputs present/absent, no newer user instruction reversed
  scope), not memory. Parse verdicts for an explicit "no blocking issues".
- Reviewer closure is not the user's go-ahead for an external write; if they haven't okayed it, ask one plain
  yes/no. The report states plainly whether any external write has run.
- A persisted Claude session ID that is rejected: look for newer result artifacts first; otherwise
  start a new run from a self-contained packet and record the replacement ID. Hermes does not become
  the substantive writer.

## Source-of-truth rename / preflight-dependency sweep

- When a new canonical module/file replaces or retires one, launchers can still fail before the new
  path runs because scripts carry static preflight lists (`required_files=(...)`, `REQUIRED_*`,
  health checks, CI/deploy checks).
- Search the exact old and new tokens beyond imports: shell launchers, workflows, docs/checklists,
  fixtures, runtime dependency lists. Separate historical/test mentions (a test asserting the old
  token is absent, a changelog) from actionable dependencies (a preflight still requiring it).
- For side-effecting launchers, verify statically (old quoted token absent from the dependency list,
  new token present) rather than starting training/deploy/network processes. Update package
  include/exclude lists for the fixed script and its check.
- Never claim "no stale references remain" from an import-only search.
