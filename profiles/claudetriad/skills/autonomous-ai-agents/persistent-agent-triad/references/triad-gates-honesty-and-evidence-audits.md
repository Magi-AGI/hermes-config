# Triad gates, honesty, and evidence audits

Scope: gate/lane/checkpoint sequencing discipline, evidence-audit mechanics (including bash-audit-script bug taxonomy and terminal-sentinel ordering), honesty-in-status-reporting rules, parallel-agent interference attribution, write-scope discipline, and communication patterns for paused/long-running work. (Session-continuity/CLI-resume mechanics live in a separate reference file, not here.)

## 1. Don't overclaim consensus or review status

*(sources: blocked-lead-agent-preliminary-review.md, review-status-honesty-and-message-rethink.md, recovered-session-and-review-output-hygiene.md)*

- If Claude Code is the designated lead/orchestrator and it fails (auth/policy/quota/setup/other external blocker) while reviewer lanes (Codex/Gemini) remain available: preserve the exact blocker, and label any reviewer work as **preliminary review only** until the lead lane is restored or the user explicitly authorizes a substitute lead. Do not represent reviewer-only output as full triad consensus.
  - Good wording: "Claude Code lane is blocked; Codex/Gemini findings are preliminary dual-review only." / "Full triad consensus still requires restoring Claude or explicitly approving an alternate Claude lead."
  - Avoid: "The triad agreed…", "Consensus is complete…", "Claude approved…" unless the lead lane actually ran and produced a checkpoint/resolution.
  - Workflow when lead is blocked: capture the lead failure exactly (raw JSON/log, actionable error, no secrets) → write a dispatch note (session/process IDs, output paths, explicit "consensus not complete") → send read-only packets to reviewers stating Claude is blocked and the review is preliminary → keep reviewer lanes persistent (reuse existing thread/conversation IDs) → summarize completed reviewer work as dual/preliminary only, don't ask the user to act on it as final → when the lead lane returns, relay the original packet plus reviewer outputs to Claude for synthesis/resolution.
- **General honesty rule**: do not call a draft "through triad review," "directionally stable," or "reviewed" unless there are actual reviewer artifacts from the required reviewer lanes, or the user explicitly waived a missing lane. A Claude-only draft is a Claude checkpoint, not triad review.
- When asked "did this go through the triad?": stop the substantive drafting loop → inspect workstream state/log/artifact paths for the latest Codex and agy/Gemini verdicts → state the truth plainly ("Claude-only" if no reviewer artifacts; "Codex only" if agy/Gemini has no verdict and it wasn't waived; "triad reviewed" only when both required lanes returned verdict blocks or a lane was explicitly waived) → if review didn't happen, don't defend the draft — route it through the persistent reviewer handles before treating it as stable.
- **Partial closure must be reported explicitly**, not glossed as done: if Claude + one reviewer approve but the second reviewer hasn't run (tool/call/session limits), the checkpoint is **not** triad-closed. Report it plainly, e.g. "Claude + Gemini done; Codex and final Claude resolution pending."
- **Reviewer transport anomaly**: Antigravity/agy may return wrapper `status: ERROR` while still carrying a complete `TRIAD_REVIEW` block. Always inspect the extracted block before deciding status:
  - complete, source-grounded block present → count the verdict, but record it with a wrapper caveat and preserve the error text;
  - no complete block / quota text only / timeout / metadata / clarification → record `no_verdict`, do not count as approval;
  - if feasible, retry once with a compact, self-contained, no-command packet in the same `--conversation`, preserving the existing conversation ID.
- **Message-level pitfall**: if the user says the work is missing the forest for the trees or sounds AI-voiced, treat it as a workflow correction — reframe at the message level first, then send the *revised* artifact to reviewers. Don't keep polishing/reviewing the already-rejected framing.

## 2. Claude final-prose unavailable, but implementation/review is done

*(sources: final-report-lane-retry-and-evidence-audit.md [primary] + verified-closure-claude-final-prose-unavailable.md [merged, then dropped as a separate file for redundancy])*

1. **Separate report authorship from artifact acceptance.** If implementation artifacts are verified and reviewers have no blockers, a Claude final-prose quota/session failure is a *report-lane* issue, not a build/implementation failure — don't treat it as build rejection.
2. **Record the blocked Claude result exactly**: preserve the JSON/error, including whether it's a 429/session-limit/reset message (vs. a modeling/test failure), so later handoffs know why Hermes relayed mechanically.
3. **Use a temporary Hermes relay only when safe** — Hermes may give a control-room summary only if it sticks strictly to already-verified evidence: artifact paths, hashes, verifier outputs, reviewer verdicts, caveats, and next gates. Do not add new substantive decisions, and do not overclaim beyond what tool output/reviewer verdicts already established.
4. **Retry the same Claude session once it's expected back** — don't leave a Hermes-authored fallback as final if the user expects Claude-authored prose and Claude is available again; reuse the persistent session ID rather than starting a fresh Claude lane.
5. **Audit Claude's eventual report against the verifier snapshot before relaying it** — common drift patterns to check for: abbreviated hashes, stale SHA suffixes, over-broad privacy-clean claims, and omission of caveats (e.g. guarded dependent cases, protected-tab residuals).
6. **If Claude's report has a factual mismatch, send a tiny correction packet** to the same session asking for a corrected `TRIAD_FINAL_REPORT`, rather than manually editing Claude's words inline.
7. **Save the corrected report as a checkpoint artifact** — it supersedes the temporary Hermes fallback in future handoffs.
8. **Preserve lane state** in the checkpoint/state file: Claude session ID, reviewer IDs, final evidence file paths, explicit no-commit/no-push status, and a flag noting final report authorship fell back to Hermes due to the blockage.

**Do not use this fallback when:**
- A reviewer returned `changes_required` or `blocked`.
- Verification is incomplete or stale after a late artifact change.
- The final report would require a substantive product/business/source/editorial decision.
- The user explicitly asked to wait for Claude(-authored wording) before any status relay.
- Claude is blocked *before* implementation or before verifier/reviewer closure even starts (this fallback only covers the very last "write the prose" step).

## 3. Exact-packet audit discipline: why to verify, and how the audit script itself can be wrong

*(sources: exact-packet-audit-honesty.md + exact-packet-audit-self-verification.md)*

**Core lesson**: for live/server gates, reviewer approval of the *plan* is not enough — the exact command packet's own static-audit section must be mechanically executable against the exact file that will run. A script can be operationally safe while its audit *prose* is wrong (and a correct `changes_required` verdict can be about audit-honesty, not about the actual runtime behavior).

### Observed failure patterns

- A packet claimed certain grep/count commands would return zero or exact counts; the audit prose was wrong because: comments quoted literals that the audit then counted, inflating counts; a broad grep for a term like `reconcile` matched read-only check names and prose, not just the guarded action; a source-to-destination hash check proved only faithful copy, not that the copied file was actually the *reviewed* artifact.
- A "Gate 8" packet's behavioral-green path printed an evidence-quality caveat *after* its three claimed terminal sentinel lines, so the sentinel block wasn't actually terminal.
- Raw greps over `*.sh` in a checkpoint directory can inspect local dispatch wrappers as well as the reviewed script — false failures, and ambiguity about which artifact is under review.
- Raw forbidden-symbol greps can fail on comments that intentionally *name* forbidden symbols to explain a boundary (self-defeating false positive).
- Sensitive-echo greps that match only `$VAR` miss `${VAR}` — cover both forms.
- `echo "$(...)"` can leak sensitive variables inside command substitutions even when the final emitted output looks sanitized — compute values first, then echo only sanitized variables; add a no-command-substitution-inside-echo audit when stdout privacy matters.
- Naive branch parsers can mistake a conditional like `if echo "$OUT" | grep ...` for an actually-emitted sentinel line — verifier snippets must match emitted `echo "GATE..."` statements specifically, not every line containing the word `echo`.
- Boolean risk-acceptance flags can silently absorb ambiguous operator input — prefer explicit `0|1` validation and fail closed on any other value.

### Recommended pattern

1. **Run the audit commands before reviewer dispatch and before user approval**; store outputs as checkpoint artifacts. If a table says "expected 3," run the exact count and attach the result — never let a reviewer/user rely on an unexecuted table.
2. **Split dangerous-action audits from expected-literal audits.** Dangerous-action greps should be comment-stripped and action-specific (actual rake task names, mutator methods, token generation, service restart/enable/stop). Expected-literal audits should have exact counts plus a stated reason (prod guard literal, dev host literal, reviewed hash pin, temp cleanup, read-only table check).
3. **Avoid self-referential comments**: if a static audit counts `TOKEN_X`, comments in the audited file shouldn't quote `TOKEN_X` unless the expected count is meant to include that comment. Prefer describing "the production DB hostname literal" rather than reproducing the literal.
4. **Pin artifacts before mutation**: for install/copy gates, compute and assert the reviewed *source* hash before copying, then assert the installed *destination* hash matches that same reviewed pin. A plain source==destination equality check after copy is insufficient by itself (it proves faithful copy, not that the source was the reviewed artifact).
5. **Make reviewer focus mechanical**: ask Codex/Gemini to run or reason from the exact audit commands and confirm counts, not merely scan the prose. If a reviewer catches an audit-honesty bug, route a narrow revision back to the writer before asking the user for execution approval.
6. **Preserve evidence on post-mutation failure**: if a script can fail after installing/starting something, the failure state itself is evidence — don't auto-cleanup, stop, remove, or "recover" under the same approval unless that recovery was explicitly included and reviewed.

### Recommended packet-audit shape (concrete)

```bash
SCRIPT=the_reviewed_gate_script.sh
EXEC_ONLY=.audit_exec_only.sh
grep -vE '^[[:space:]]*#' "$SCRIPT" > "$EXEC_ONLY"
```
- Run syntax checks on the reviewed script and any embedded heredoc bodies with a robust extractor that finds the real heredoc marker, not a brittle exact-line match.
- Run forbidden-lifecycle / DB-mutation / write-method / sensitive-output greps against `$EXEC_ONLY`, not `*.sh` broadly.
- Run required-presence counts against `$SCRIPT` (not the comment-stripped version) when comments may legitimately document guard names.
- Add an explicit terminality check for each branch that can emit a green or blocked sentinel — assert the exact final sentinel sequence, not just string presence.
- Remove temporary audit files before dispatch.
- **Rerun the full audit after *any* edit** to packet text or scripts — a strict audit only proves the artifact as it exists at that exact moment.

### Review-prompt checklist to give reviewers explicitly

Does the audit inspect only the reviewed executable artifact, not local wrappers? Are comments vs. executable lines treated correctly per-grep? Do stdout-privacy checks cover `$VAR`, `${VAR}`, and command substitutions inside `echo`? Are terminal sentinels truly terminal on every branch? Are risk acknowledgements exact-value and drift-detecting rather than loose booleans?

**Applicability**: any triad-controlled live gate — deploy scripts, service-unit installs, migration packets, bootstrap/drain/drift activation scripts, cleanup/recovery scripts, and any command packet where the user approves exact side effects.

## 4. Operational gate continuation after a dry-run mismatch, and output whitelists

*(source: exact-operational-gate-continuations-and-output-whitelists.md)*

- **A dry-run text mismatch is a stop condition even when the command exits `0`.** Do not treat exit code alone as sufficient.
- Idempotent commands can legitimately *disappear* from a dry-run plan when the target already exists — e.g. a loop over `mkdir -p` targets may print `exists: /var/log/<service>` instead of `[plan] mkdir -p /var/log/<service>`. Recognize this class of "expected" mismatch, but don't silently reinterpret the original approval scope because of it.
- Good continuation pattern on mismatch: record the original abort/stop reason → verify the mismatch source with read-only evidence (prefer metadata/counts over file contents when secrets could be nearby) → present a clear owner decision (continue narrowly and treat the idempotent exists-line as informational; stop and close partial; rollback authorized staging/materialization; or run reviewer review before deciding) → if continuation is approved, record the approval text/source and scope → revalidate target binding and safety preconditions before the remaining mutation → apply only the remaining enumerated commands (do not re-open broader deployment scope) → run readback/static verification immediately → report the stop and continuation honestly (the gate is complete only after explicit continuation *and* readback pass).
- **Output whitelist rule**: operational packets may whitelist exactly which local files can be created/modified. Respect that whitelist even for apparently-useful state bookkeeping — e.g. if `state.json` is not in the approved output list, do not update it; state in the closure that the state file remains unadvanced by design; require a separate packet/approval if state advancement is actually needed.
- Verification hygiene: revalidate host identity with the *same* normalization method used in the prior trusted preflight (a changed command shape can create false mismatches); for install-root skeleton checks, use metadata-only commands with enough permission to avoid false negatives from unreadable paths, and don't read secret files; keep raw host key material, endpoints, account IDs, ARNs, secret values, DB passwords, and private-key contents out of closure files; when redacting scan output, record hashes/counts and redaction totals, not the sensitive literal values.

## 5. Ledger closure discipline: don't let new findings reopen a closed slice

*(source: followup-ledger-closure-after-verification.md)*

Pattern for closing a checkpoint that also surfaced a separate, nonblocking issue:
1. Treat the user's acceptance of a recommended option as a scope decision — restate the interpretation briefly, then act.
2. If no dedicated ledger file exists yet, create a small control-room ledger artifact under the triad checkpoint directory (not a repo file, unless the user explicitly asks for a repo doc).
3. Separate ledger sections into **Closed/resolved** (evidence gaps actually closed, with artifact paths/hashes/dimensions or other hard evidence) and **Active/nonblocking follow-ups** (new findings or old caveats that remain useful but shouldn't block the closed slice).
4. Give each open item a stable handle (e.g. `<checkpoint>-LEDGER-001`) and classify ownership/source precisely (e.g. layout/anchoring vs. renderer internals; runtime QA vs. device-proof; visual/layout evidence vs. rules-path proof).
5. Update `state.json` with: checkpoint status closed; ledger path; user acceptance text/meaning; closed evidence items; open nonblocking follow-ups; recommended next slice.
6. Ask the lead agent (Claude) for the user-facing next-slice menu from the verified state and relay that — don't author substantive recommendations directly.

Pitfalls: don't let a newly discovered but separately-owned issue reopen a completed narrow fix — log it with evidence and classify it as a future slice; don't bury closed evidence inside a long narrative (put artifact path + hash/dimensions + evidence classification directly in the ledger); don't edit repository docs for process ledgers unless explicitly asked.

Example classification language actually used: "Closed: valid portrait/narrow visitor-pill screenshot evidence exists; Editor-simulated portrait, not device/WebGL." / "Open nonblocking: default two-board portrait clipping is a MultiBoardLayout/board-positioning follow-up, not a label-cap regression." / "Not claimed: direct `SetVisitor` injection is visual/layout evidence, not proof of the rules-gated cross-board trigger path."

## 6. Full-fidelity relay: never let a summary become the authority

*(source: full-fidelity-relay-and-compression-safety.md)*

Failure pattern: a later packet says the right high-level thing but omits exact user wording or locked decisions; an agent optimizes locally from a summary and accidentally reverses a prior user-approved change; the control room starts sounding like the primary author instead of relaying source-authored decisions; context compaction replaces the middle of a long session with a lossy summary, leaving agents with stale/incomplete authority.

**Durable rule**: accuracy/completeness outrank token efficiency for these workflows. A summary is only a navigation index. The authority is the complete raw source bundle — latest user instructions, lead-agent checkpoints/resolutions, reviewer outputs, design paste-backs, locked decision ledgers, current artifact text, diffs, and verification output.

Packet shape for reviewer/continuation packets:
1. `NON-AUTHORITATIVE INDEX` — short navigation only.
2. `AUTHORITATIVE VERBATIM SOURCE BUNDLE` — full text or exact readable file paths in the child agent's allowed workspace.
3. Explicit conflict rule: latest user decision and verbatim source beat the index/summary.
4. Reviewer instruction: if the full source bundle is missing or unreadable, return `blocked`/`changes_required` rather than guessing.

When a packet is too large for inline prompt text, write the complete bundle into checkpoint files and expose those files via the child agent's readable workspace (`--add-dir`, copied worktree packet directory, or equivalent) — **a path the child agent cannot read is not a full relay.**

Compression/config safety: prefer compression behavior that preserves the session unchanged if summary generation fails. A "summary unavailable" fallback that silently drops the middle window is acceptable for ordinary lightweight chat but not for a control-room session where middle turns may carry authoritative decisions. Concrete config:
```bash
hermes config set compression.abort_on_summary_failure true
```
This doesn't eliminate ordinary successful summarization — full relay still requires packet discipline and checkpoint files; it only prevents a *failed* summarizer from silently degrading the session.

Template hygiene: avoid templates that default to `<summary>` for git status, changed files, tests, diffs, or governing decisions — use `verbatim output`, `complete file list`, `complete diff excerpt`, or `exact readable paths` instead. For deck/design lanes specifically, the authoritative bundle should repeat locked slide order, slide jobs, exact narration source, banned/stale strings, pending confirmations, and design-baseline status.

## 7. Parallel-agent interference attribution

*(source: parallel-agent-interference-attribution.md)*

Principle: a concurrent agent process is not evidence of interference by itself — name a suspected interfering agent only when there's a direct tie to the same mutation surface.

Require at least one of: same repository/worktree with unexplained file changes in the exact task scope; same wiki/card IDs or MCP mutation methods in logs/artifacts; overlapping write-capable command/process pointed at the same checkpoint/apply script or same local/prod endpoint; git status/diff/history showing changes during the guarded window matching the other agent's process lane; card-history acts/timestamps attributable to an agent identity that overlap the task's expected writes.

If only an unrelated workstream is visible, report it as visible-but-not-suspected, e.g.: *"I see a separate Claude process in `<workstream>` with write-capable tools, but no evidence it is touching this repo/checkpoint/wiki/card path, so I do not currently suspect it."*

Workflow: snapshot process list, git status, and relevant card/history state before the next gated action → sanitize secrets/tokens from process/env output → compare observed processes against the exact task surfaces (repo path, checkpoint path, MCP route, card IDs, script names, approval variables) → if interference is suspected, tell the user which agent/process/workstream plus the evidence, then pause before further mutation → if not suspected, keep the signal narrow and don't ask the user to relay to another agent unnecessarily.

## 8. Draft vs. publish: write-scope discipline

*(source: triad-draft-before-review-and-write-scope.md)*

Core lesson: a request to **write a draft** is not the same as approval to **publish a live wiki/archive card**. When asked for a handoff card/snippet to pass to another session, default to a copyable draft in chat and/or a local artifact — don't escalate into a live wiki/archive write unless explicitly told to publish/create/write it into the wiki/archive.

Fast path: reuse already-collected source evidence if fresh enough; re-read only the minimum live source needed to avoid stale claims → produce the copyable draft promptly → run review after the draft is visible unless a final reviewed artifact was requested before seeing text → if live publication is explicitly approved, treat it as a *separate* gated write with normal backup/readback/history/render verification.

Pitfalls: don't make the user wait for reviewer closure before seeing a simple handoff draft unless the text is about to be used as the final public write packet; don't infer write authorization from phrases like "write that draft" when the actual ask was for "a card and snippet I can pass to another session"; if the tool surface lacks a needed write-capable MCP tool, report the clean next-session/tool-reload path rather than trying fragile alternate auth/browser routes; don't produce status prose that sounds like forward progress while debugging tooling — surface the ready draft and the blocker as two separate things.

Completion criterion: the user has a copyable draft/starter prompt in hand, plus a concise note on whether any live wiki/archive write happened; if no live write was approved/possible, say so directly and stop.

## 9. Communicating status during long or paused work

*(sources: triad-gate-visibility-and-apparent-stall.md + triad-readonly-progress-heartbeats.md — two related but distinct sub-patterns)*

### 9a. Paused-at-a-gate, not stuck

Trigger: work has reached a point requiring a side-effecting next step (commit/push choice, manual evidence gate, deploy approval, reviewer-blocker closure).

1. Say directly whether the workflow is actually blocked, e.g. "Not stuck — paused at the finalization gate" or "Blocked on manual Unity XML evidence."
2. Name the completed evidence in one or two bullets, not a full recap.
3. Name the gate explicitly: the exact next side effect or external action needing approval/evidence (commit, document-only, push, Unity import/TestRunner export, transient mode toggle, etc.).
4. Give visible text options — don't rely only on a choice widget; state the recommended option first and restate all options in normal chat text.
5. Resume immediately after the user picks; send the narrow packet to the lead/reviewers rather than re-planning from scratch.

Example phrasings actually used: "Not stuck — CP9f Slice A is source-reviewed and XML green; I'm paused at the finalization gate. Recommended: commit locally + document closure; no push." / "Source-approved, runtime-unverified: [reviewer] has no source blockers, but Unity has not imported the new assets yet. Next gate is Editor TestRunner XML." / "The background writer is still running; I will not launch a competing writer. I'll verify its checkpoint when it exits."

Pitfall: silence after a successful evidence gate can look like a stalled agent even when pausing is *correct* (next action is a genuine side effect) — it still needs an explicit visible gate statement.

### 9b. Heartbeats during long read-only setup

Trigger: several up-front read-only batches (skill loads, source-of-truth reads, live MCP card reads, coverage searches, reviewer setup) before the lead agent can produce a visible checkpoint.

1. Don't treat a user status-check as an interruption that invalidates the task — answer directly that the session is active and state the current phase.
2. Keep the message mechanical and short: what's completed, what's currently running, the next concrete tool step.
3. Resume tool work immediately after the status message.
4. For source-heavy passes, proactively send a heartbeat after each major phase if the user hasn't seen a visible artifact yet: required skills loaded → source-of-truth handoff read → required live cards read → coverage searches complete → lead-agent checkpoint returned → reviewer commands dispatched/returned.
5. Don't let the heartbeat itself become a substantive conclusion authored by the control room — the lead agent still authors decisions, edit packets, and final recommendations.

Example phrasings: "Active — not stuck. I've completed the source-of-truth read and am now doing the required live [wiki] card reads. No writes have happened." / "Both reviewer commands returned. [Reviewer] was not quota-blocked; I'm extracting verdict blocks now." / "[Lead agent] returned successfully; I'm reading the checkpoint output next."

Pitfall (shared with 9a): a long silent sequence of legitimate read-only tool calls can look indistinguishable from a stalled session — the fix is not to skip the safety reads, it's to make progress visible with concise transport notes.

## 10. Planning pivot from live/deadline-driven work to a recorded/async artifact

*(source: planning-pivot-recorded-artifact-workflow.md — generalized; literal single-incident phrase examples deliberately omitted, see note below)*

Trigger pattern: the user says the original live slot/deadline is gone, politically blocked, postponed, or no longer worth arguing; they want to keep the same basic structure but drop the hard date or live-room pressure; existing artifacts still frame the work in the old live/deadline terms.

Control-room response:
1. Treat the user's message as an authoritative checkpoint decision, not merely another open question.
2. Capture it as a source packet with the verbatim user text and its explicit implications.
3. Ask the lead agent to author the pivot synthesis and identify doc/state updates — don't assume the lead agent can write every local artifact from its own lane.
4. If the lead agent reports a write-permission failure but provides a valid synthesis, the control room may persist the synthesis and perform mechanical planning-doc/state propagation itself — mark it explicitly as "lead-agent-authored synthesis, persisted by the control room."
5. Update the decision ledger/state so the old open question is closed, not left pending.
6. Do a **categorized stale-phrase sweep** of existing artifacts to find language that could revive the old framing — categories to check: pending-confirmation phrasing, hard-date/event-week framing, "critical path" framing tied to the old live event, and any section treating a proxy channel (e.g. a homepage/sidebar) as event-week-emergency.
7. Re-run hygiene checks over any participant/viewer-facing draft body blocks after wording changes.
8. Ask the lead agent for the final user-facing response from the verified state and relay it.

Typical reclassification pattern: primary artifact becomes the recorded/async form (video, deck, reusable resource); companion artifact becomes the public route/handout/landing page; former live-load-specific gates get downgraded to conditional unless a future live event is actually scheduled; a "setup dry run" step stays useful but loses urgency; public-route verification is still required for anything viewers will click; broad polish work becomes optional/background unless discoverability itself is the deliverable.

Safety wording to keep explicit throughout: no live wiki writes, no card creation/publishing, no admin/deploy, no production load — unless separately authorized. Planning-doc writes are not the same as public/wiki writes; label them clearly as distinct.

(Note: the source file's original stale-phrase sweep listed literal examples from one specific workstream, e.g. a July live-workshop date and a specific ledger label. Those literals were incident-specific debris and are intentionally not reproduced here — only the reusable sweep *categories* in step 6 are kept.)
