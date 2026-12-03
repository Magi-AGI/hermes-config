---
name: triad-review-workflows
description: "Run a Claude-draft, Codex+Gemini-review loop on an artifact."
version: 1.1.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Multi-Agent, Review, Planning, Source-Grounded, Drafting, Claude, Codex, Gemini]
    related_skills: []
---

# Triad Review Workflows

**When to load:** Use when actually running a Claude-drafts / Codex+Gemini-review loop on a specific artifact (wiki cards, decks, contracts, specs, code slices, game design): packet construction, reviewer transport and verdict validation, domain pitfalls. Not for ordinary single-agent work; the words "review", "plan", or "deploy" alone are not a reason to load it.

This skill covers one review loop on one artifact: what goes in the packet, how to treat verdicts, how
to close a round, and the pitfalls specific to reviewing each kind of artifact. The council itself
(launching and resuming the Claude/Codex/agy lanes with reused session IDs, the `hermes handoff`
relay pipe, transport recovery, verdict schemas, model pinning) lives in `persistent-agent-triad`.

Roles in one line each: **Claude** leads, sources, drafts and writes; **Codex** and **Gemini (via
Antigravity `agy`)** review adversarially and read-only; **Claude Design** is a fourth lane for
visible artifacts (UI, decks, screenshots, prototypes); **Hermes** is the control room (relay, state,
independent verification); **The user** owns direction and final outcome. Use Codex especially for precise
wording, source-citation drift, unsupported status/maturity claims and public/private boundaries. In
Claude-led mode Hermes does not write substantive user-facing synthesis; it relays Claude's.

## Activation check

- Don't claim the triad is running because a profile is selected. `claudetriad` being the active
  profile does not mean a Claude lead and reviewer sessions exist or reviewed this artifact. Either
  start/attach the lanes and record their outputs, or say plainly that the answer is single-agent.
- If the user asks whether work is still routed through the triad, answer plainly. A status question is not
  a stop instruction; re-route only if the user wants that or is correcting the routing. When re-routing,
  Hermes relays; it does not implement.

## Lean default

Thin-relay lean mode is the default for every triad workstream, new or resumed, whether or not the user
asks for it:

- Hermes passes the user's message to Claude as-is, adding only transport metadata (workstream slug,
  session/lane IDs, requested response marker). Claude owns source discovery, source bundles, drafting
  and reviewer-prep content. If Hermes must write a transport packet, keep it <= 30 lines and mechanical.
- Capture authoritative bodies once and relay paths/handles; no routine `.result.md` restatements, no
  packet history sent to reviewers unless a live blocker depends on it.
- Reviewers get the product artifact + diff + the focused open blockers, in their persistent threads.
- Batch `approve_with_notes` items into one closure pass; don't open a round per nonblocking note.
- Use one advisory review pass per exploration increment: check owner-goal fit, excess complexity and
  concrete failures; Claude fixes, rebuts or defers. After intended behavior is stable, or on explicit
  request, search exhaustively and rank defects. Don't silently promote lifecycle phases. Repeated blockers
  or no inspectable progress trigger simplification, not more rounds. Ask only for a genuine owner choice.
- Escalate to the detailed-packet ("classic") loop only for production/admin actions, destructive
  writes, live deploys, novel workflow machinery, reviewer complaints about missing context, unreadable
  handles, or when the user asks for a fuller audit trail. Escalation is scoped to the artifact that
  triggered it and ends when that artifact is verified or split off.
- New or resumed workstream state sets `lean_triad_mode` truthy, never `false`.

### Reviewing while a parallel feedback track is active

- Split source verification from substantive review when the user is still giving feedback in another track. Offer a bounded read-only audit of citations, speaker attribution, suggestions versus commitments, and apparent contradictions now; defer strategy or artifact approval until a useful user-feedback checkpoint, not necessarily the end of every discussion.
- Keep the parallel feedback track authoritative for evolving decisions. A provisional audit must not create a competing decision ledger or silently change confirmed figures, scope, or locked choices. Re-review affected conclusions after feedback arrives; do not promise that the audit will remain valid regardless of later changes.
- Preserve the receiving workstream's ownership: when the user describes a deck, report or implementation being produced in a dedicated parallel session, treat that goal as context for a source/advice handoff, not permission to draft a competing artifact. Read its canonical handoff by handle, supply only audited correction deltas and unresolved questions, and leave production to that session unless the user explicitly transfers ownership. Distinguish a prepared handoff from one actually delivered to a verified session handle; do not claim delivery from file creation alone.
- Distinguish compatible claims before labeling advisor disagreement: current-round needs versus a later financing path, and founder/domain credibility versus proof of automated-product demand, can coexist.

### Check-in cadence by artifact type

- **Creative / editorial / wiki / deck / GM / worldbuilding:** surface Claude's first provisional
  direction early (aim ~10-12 minutes when sources are healthy), labelled `provisional - review running`,
  and check in at direction/outline/draft boundaries before a long finalization pass or external write.
  Review still runs before anything is called final (unless the user waives or narrows a lane); it can
  run after the user has seen the draft.
- **One unit at a time, when the user works that way.** If the user asks for (or corrects broad prep
  into) one scene, beat, section or slide at a time, packet Claude for only that unit, relay it, and
  don't draft later units or add reviewers unless asked. For a fast table pass, ask for compact scene
  cards or menus, not a script (`references/deck-creative-and-gm-review.md`, GM session planning).
- **Code:** show a minimal runnable slice early; spikes count for demonstrated behavior. Verify recipient
  usefulness, not just tests. Continue small reversible changes; silence is not acceptance.
- Known-dead lanes: if agy is already blocked (quota, resource guard, repeated transport failure) or
  the user pre-waived it, save the raw error and conversation ID and record `waived/no_verdict`
  immediately under the standing waiver instead of spending a long reviewer attempt. Use the
  known-good Codex invocation rather than probing flags unless it actually fails.

## When the loop stops for the user

Run autonomously within scope. Exploration reviews advise Claude; unanimous clearance is not the exit
condition. Apply audit/delivery closure only to the phase/action requested. Stop only when:

- the action is irreversible or wide-blast-radius (production action, push/merge to a shared branch,
  destructive write) or an external write with real-world visibility (public wiki card, contract sent
  out, social post) that the user hasn't already okayed;
- an editorial/product choice has no defensible default and materially changes the artifact;
- information or credentials only the user has are needed;
- Claude returns `needs_user_decision` (older checkpoints: `needs_<owner>_decision`) (stop dispatching closure reviews; relay Claude's decision
  request with the artifact path and reviewer status).

When stopping, have Claude author a plain-language decision request and relay it unchanged: what
happened, what remains uncertain, the exact proposed action and side effects, and the recommended default
with the cost of deferring. Lead with ordinary words; define acronyms and put gate codes, checkpoint
numbers and paths after the explanation. Name the executor explicitly when execution capability is at
issue; approving a plan does not identify who runs it. Distinguish accepting a completed result from
changing future verification or authorizing a new run, because those decisions have different effects.
Ask only the unresolved decision. A plain "yes", "go", "continue", or picking an offered option
authorizes the described action; never require an exact approval sentence or echo-back.
Local drafts, repo support files and ordinary repo/code writes are not external systems: they proceed
once reviewers clear. Versioned/tracked-file edits and reversible wiki edits with a backup/revision trail
plus exact readback are not exact-phrase authorization gates once the user has said to continue or go ahead;
report the write and verification after doing it. A reviewer's `changes_required` that Claude can address
is never a user stop. Audit docs, ledgers and evidence JSON in a repo are still repo writes: they proceed
once reviewers clear, unless the target is external or the user said to keep the repo untouched (then keep
the draft as a response or Hermes checkpoint file).

**Lock rule.** Agent recommendations are `proposed`; the user agreeing to a description is at most
`acknowledged`; only the user's explicit manual review of the whole artifact (read the whole deck, ran the
program path end to end) makes a decision `locked`. This governs *locking/freezing*, not *proceeding*:
"fluid" means the triad keeps working from its best judgment, not that it asks the user again.
Record the user's accepted choices in state before drafting from them.

## Full sequence (publication/final-freeze mode only)

For public wiki writes, contracts, production deploys and other stop categories, the round usually
covers: inventory/scope proposal -> reviewer challenge -> Claude resolution -> pinned source pass ->
user decision only where it materially changes the artifact -> exact snippets/edits -> focused Codex
review of the exact text -> one plain go-ahead for the external write -> write -> read back the changed
artifact. Collapse steps that carry no real decision; never manufacture numbered checkpoints for them.

## What a packet contains

Every Claude or reviewer packet is self-contained:

- workstream, round/label, mode (`read-only`, `draft-only`, `no wiki writes`, `no repo edits`);
- paths/handles to the source artifacts and prior outputs, and accepted vs unresolved decisions with
  their current status (`proposed` / `acknowledged` / `locked`, rendered from
  `hermes handoff decisions`);
- the required output (exact snippets vs analysis only), prohibited claims, privacy/publication limits;
- for reviewers: the specific adversarial focus (overclaim, missing evidence, source drift, scope
  violation, public/private boundary) and a reminder to review Claude's proposal, not redo the task.

**Full fidelity, handle-first.** Complete means the reader can reach the whole source losslessly, not
that the packet carries the bytes. Relay the user's authoritative message, Claude's checkpoint, both
reviews, Design paste-backs, decision ledgers and current artifact text by readable path when the
receiving lane can open it; inline verbatim only when it can't. Never let a "suggested handoff" or
summary stand in as the authority: label summaries `NON-AUTHORITATIVE INDEX` and complete sections
`AUTHORITATIVE VERBATIM SOURCE`. A path the lane cannot read is worse than a summary: smoke-test it
from that lane's workdir, or `--add-dir`/copy the bundle into an allowed workspace, or inline. A packet
must not carry large verbatim chunks of a body it also links. (The pre-dispatch order and the rule
never to paste `hermes handoff show` stdout are in `persistent-agent-triad`.)

**Code and command packets:**

- Separate characterization tests from requirement-conformance tests before reporting results. An assertion that confirms a known undesirable behavior can pass while the requirement fails; label each scenario's oracle (approved requirement, proposed invariant, or implementation formula) and report its architectural verdict separately from the green test count. Count explicit assertions separately from imports/setup expressions, because successful unit outputs can include both. For interpreters that can exit zero with failed imports or unreduced terms, require a functional value probe and negative controls; if evaluation halts at the first error, verify reached-expression counts so truncated execution cannot look like a complete pass.

- When narrowing a reviewed API, preserve historical counterexample harnesses and classify each changed outcome as same, intentionally stricter, retired implementation detail, or broken. Add a current-contract harness instead of rewriting old evidence to look green. Retire mutation targets only with explicit reasons; count non-matching edits as not applied, never caught, and fail the mutation gate if an expected edit does not apply.
- For schema reconciliation, compare semantic obligations field by field, not matching names. Classify reuse, adapter, separate concept, missing information and owner policy; refuse translations that discard context, authority or evidence lineage. Existing locked records in a deliberately separate track do not automatically authorize shared writes, canon promotion or truth-value conversion.
- Test universal adapter guarantees against a mechanically enumerated registry, not a hand-picked subset. Inject unexpected fields into every adapter and verify computed drop receipts; a hardcoded three-of-four test can falsely certify that all lossy translations are reported.
- For private publication packets, distinguish a private endpoint from verified target-card readership. Unknown inherited/card ACLs remain an explicit publication gate; never infer the intended audience from a hostname or authenticated access. Distinguish a pre-write timestamp/hash check from atomic compare-and-swap: without conditional-write support, document the remaining race instead of claiming concurrent-edit protection is atomic.
- For defensive security/audit packets, bind every finding to the audited commit and separate **repository risk** from **deployed exposure**. Before calling anything production-exposed, verify the serving path read-only (service unit -> working directory -> remote/HEAD -> flag names) and record when the deployed tree is a different remote, detached head, dirty worktree, or older commit; otherwise mark deployed-impact claims conditional.
- Phrase exposed credential findings as evidence, not liveness proof: use `live-format credential material; operational validity untested` unless the owner confirms current use or a strictly authorized read-only prod check proves the application loads it. Never test provider keys from an audit.
- When comparing an external assurance report, first bind its audited SHA and re-pin citations before merging findings; commits between the report SHA and current target can invalidate line numbers, mechanisms, and severity.
- Treat external verifier transcripts and generated findings as potentially secret-bearing until redaction regexes are validated against the actual token formats seen in the repo. Finish redaction and fixed-string secret sweeps before any Discord, GitHub issue, PR, or vendor disclosure.
- Include `git status --short` and package untracked files explicitly (full contents or
  `git diff --no-index /dev/null <file>`); plain `git diff` omits new files, so reviewers miss
  load-bearing modules and tests. Pair `.cs`/`.meta` and similar companion files.
- Label diff polarity. In `git diff main wip`, `-` is main and `+` is WIP; write `main:` / `WIP:` on every
  quoted hunk and verify surprising classifications against live source.
- Make audit sections mechanically executable against the final artifact: run the exact `bash -n`,
  sentinel, dangerous-action, privacy and expected-count commands before dispatch; keep dangerous-action
  greps separate from expected literal counts; don't let audit prose inflate the counts it checks. A
  reviewer-caught audit mismatch is `changes_required` even when the script is otherwise safe.
- Inspect programmatically generated packets for quoting/heredoc failures before routing; malformed
  evidence gets rerun and re-routed through Claude, not waved through.
- For timeout, deadline, retry, lock-hold, or transport-budget slices, distinguish the model from real
  wall-clock behavior in the packet: inspect the installed library/source path that enforces the timeout,
  probe the actual timeout class when feasible, and ask reviewers whether waits are re-armed inside the
  library. If a fix makes a narrower contract honest instead of implementing a deeper transport rewrite,
  add specs that fail on the old overclaim and list the deeper rewrite as a follow-up.
- For policy/configuration hardening, require lifecycle coverage and a state-transition matrix, not only helper tests: distinguish absent policy, explicit empty denial, failed observation and nonempty authorization, and test the consuming agent with a nonempty inherited/default chain. See the policy-hardening checklist in `references/code-slice-schema-and-mod-review.md`.
- For long prompts use a file or the CLI's stdin/session mechanism, never `tool -p "$(cat packet.md)"`.
- Write state/recovery notes with a file-write tool or Python, not shell `echo`/heredocs containing
  backticks or `$()`.

For deck/design packets, restate the current slide order, slide jobs, fork/shared boundaries and
do-not-regress decisions in the authoritative bundle, and reject revisions that polish wording while
drifting them.

## Handling verdicts

- **Verify verdict and scope.** Read the final `agent_message` of a completed turn or `-o` file for the exact revision. Exit zero or stdout grep may match quoted old verdicts, not approval. Detect format, not `.json` suffix. Passing audits do not close code blockers or deferred tracks; report scopes separately.
- **Disposition by phase.** In exploration, Claude fixes, rebuts or defers advice; require concrete
  failure evidence, the smallest fix and why it must precede feedback. Defer speculative concerns. In audits,
  resolve required blockers. Re-anchor on owner requirements, exclusions and withdrawals each pass; don't
  reopen settled items without new evidence. `No blockers` is valid; disagreement is not consensus.
- **Mechanical repair tails close by anchor/diff, not another full external gate.** When valid reviewer
  lanes have already found blockers on a byte-bound artifact and the next revision only applies their
  named mechanical fixes (stale labels, ledger/index rows, formatting, line locators, score-invariant
  wording), create a superseding checkpoint from the reviewed bytes, record each repaired anchor, and run
  programmatic stale-string, formatting and invariant sweeps plus a narrow anchor/diff reconfirmation. Do
  not rerun Codex/agy or a full-file review merely because the bytes changed; rerun external lanes only
  when the patch changes substantive claims, scores, rules, authorization, source interpretation or public
  write scope. If the repair adds a ledger or self-audit section, update that section's own index/counts in
  the same patch and re-sweep self-count and round-identity wording, because ledger prose easily
  contradicts the repair it certifies.
- **Material lane splits get reconciled, not churned.** When both lanes returned valid verdicts but
  disagree on the dispositive interpretation, do not re-run reviewers just to fish for consensus. Write a
  short reconciliation record that binds the artifact and both reviews by sha/bytes/lines, separates lane
  consensus from the pivot split, adjudicates the pivot or states exactly what ruling is missing, preserves
  nonclaims and gates, and recommends only the narrow next step. A blocking lane remains controlling until
  the reconciliation explicitly sustains or rebuts each blocker, or a focused correction plus closure review
  resolves it.
- **Split settled work from expanding blockers before the review loop traps the branch.** After repeated
`changes_required` rounds, if one slice is closed but new blockers keep expanding into another subsystem,
stop for a scope decision instead of forcing another technical round. If the user chooses to split, first
write a split-scope plan: preserve the full-tip anchor branch/tag, create the follow-up branch before
subtracting work, identify mixed commits that need path-scoped removals instead of whole-commit reverts,
prove subtractive diffs/reverts apply cleanly, and make the slice-A review packet lead with explicit
nonclaims so reviewers do not block it on deliberately deferred slice-B work. If a supposedly narrow
closure round surfaces a third distinct ordering/race defect in the same subsystem, stop for an
architecture/scope decision instead of dispatching another point fix; repeated race blockers usually mean
the invariant needs a shared epoch/liveness model across the subsystem, not another guard at one call site.
- **Design/authorization packets need byte-bound closure before the user is asked to act.** When an
  artifact is a decision surface for a later implementation, execution, publication or other gated action,
  bind the packet by sha/bytes/lines, keep explicit status flags (`text-only`, `not authorized`, `not
  implemented`, `selects nothing`), and do not ask the user to authorize the gated action until all required
  lanes are blocker-free on the same bytes. If one lane approves and another blocks, patch only the decision
  packet and reroute the exact revision; an approval on older bytes is stale.
- **Fix narrow defects in hash-bound artifacts by supersede-by-reference when needed.** If reviewers or a
  reconciliation already cite an artifact by sha, bytes, line numbers or exact text, avoid in-place edits
  that invalidate the reviewed bindings. Prefer a checkpoint-local correction/addendum that binds the old
  bytes, states the superseding text, preserves the original nonclaims, and routes a focused review asking
  only whether the named defect is resolved without new claim or scope drift. Edit in place only before the
  artifact is review-bound or when every downstream binding can be cleanly rebased.
- **Authorization/scope blockers are real decision points.** If a reviewer says an already-run action
  exceeds, lacks, or conflicts with the recorded authorization, do not infer retroactive permission or
  paper it over as approval. Ask the user to disposition the exact scope, record the answer as a small
  bound artifact/addendum, and reroute the same artifact for closure; the blocker is about evidence and
  authority matching the claim, not about whether the command already happened.
- **`approve_with_notes`:** classify each note. Blocking or `recommended_before_commit` items get
  resolved; a note exposing real ambiguity gets a small Claude revision and a quick closure so the file
  the user receives is the file reviewers approved; ordinary polish is recorded as carry-forward and must not
  expand a scoped branch late.
- **No verdict.** Quota exhaustion, timeout, empty or malformed output, path-not-in-workspace, a stale or
  off-topic review, or an error envelope without a complete current-topic verdict is `no_verdict`, never
  approval or rejection. A complete verdict inside an error envelope is advisory until one bounded,
  no-tools confirmation in the same conversation restates its verdict and blocker status; count a matching
  confirmation as `usable_with_transport_caveat`, not clean transport, even if its envelope also reports an
  error. Do not loop confirmations when the complete matching response is already captured.
  For a genuine `no_verdict`, save the raw output and lane ID and retry once with a compact self-embedded
  packet in the same thread.
  For a low-risk internal slice, proceed on the remaining reviewer(s) and note the gap; the user has a
  standing waiver to proceed on Codex's verdict when the Gemini/agy lane is blocked (label it
  `waived/no_verdict`). Ask the user about a missing lane only for high-risk, final or external-write scopes.
  Transport detail: `persistent-agent-triad/references/reviewer-transport.md`.
- **Stale approvals.** A source change after approval (a screenshot-driven fix, a post-review patch)
  makes the earlier approvals stale: send a focused delta review. An unchanged artifact is not re-reviewed.
- **Validate grounding before crediting a verdict.** Claude/Codex/Gemini outputs are analyst reports.
  Spot-check load-bearing claims with primary tools (MCP `get_card`, file reads, `git`/`gh`) before
  recording durable state or presenting a conclusion. For code reviews:
  1. Bind the review to the exact source revision and check its cited identifiers and quoted lines.
     Distinguish stale line numbers for real code from invented methods, tables or tests.
  2. If an approval relies on reconstructed or nonexistent code, mark the affected verdict
     `no_verdict/ungrounded`; retain independently verified findings, but do not count the approval.
  3. Recover in the same persistent lane with an actual source re-read. Require a small set of exact,
     load-bearing quotations with current path/line anchors before a fresh verdict, and verify those
     quotations against the frozen source. If sources remain inaccessible, report the lane unverified.
  A no-tools restatement can confirm transport consistency, not source grounding: repeating a verdict
  cannot repair a review that never read the implementation.

## Closing a round

- Claude authors the final user-facing wording from the full bundle (pass `approve_with_notes` blocks and
  questions back in a read-only closure packet); Hermes relays it verbatim, adding only mechanical notes.
- Read back files/results before telling the user a stage is complete; a reviewer's self-report is not the
  artifact. After a workdir boundary (packets under the Hermes profile, Claude running in a repo), check
  that the files exist and the key evidence holds.
- Match closure to the requested deliverable, not merely the reviewed checkpoint. When the task is to
  update a live control pack, verify that accepted findings reached every affected tracker, index,
  disclosure and candidate artifact before calling the update complete; an approved source packet does
  not update its consumers. Finish already-authorized local propagation without another permission
  question, keep unapproved external writes separate, and explicitly name any deferred targets.
- If parallel attempts produced competing specs/plans, pick a canonical base, have Claude reconcile
  material deltas, add a `SUPERSEDED` banner to the other, update state, and report one path.
- If a persisted Claude session ID is rejected, look for newer result artifacts first; otherwise start a
  new Claude run from a self-contained packet and record the replacement ID. Hermes does not become the
  substantive writer.
- Update `state.json` with verdicts, paths, lane IDs and next steps. Record the user's corrections
  (e.g. "AIRIS-like traces, not AIRIS integration") as draft constraints immediately so later agents
  inherit them.
- When the wiki is the planning surface, local checkpoint files are working artifacts; publish the
  reviewed plan as the canonical card instead of leaving it local.

## Source-grounded drafting discipline

- For multi-meeting transcript audits, key every citation by meeting, speaker and sentence-start timestamp before generating evidence windows; time offsets recur across meetings, so timestamp-only extraction can silently attach the wrong source. Verify reviewer quotes against the raw bodies, not merely generated windows, and reject quotations absent from the source even when a reviewer supplies precise-looking anchors.
- Before classifying transcript advice or assent, read the surrounding exchange and preserve its hedge, object and scope. Distinguish a question never asked from one asked but unresolved; do not extend agreement to an adjacent proposal or turn a requirement to prove demand into evidence that demand exists. Keep an uncertain referent unresolved rather than creating a user commitment from inference.
- Audit owner-policy provenance before dispatching reviewers: bind every claimed user constraint, rejection or settled choice to the user's actual message or a demonstrably owner-ratified source. Keep agent-authored cards, checkpoints and packet summaries labelled as proposals even when they describe owner decisions; `unratified` is not `rejected`, and assent to a direction does not settle adjacent schema choices. Ask reviewers to challenge the packet's constraint ledger itself, not merely assess the artifact under its assumptions, because repeated reviewer agreement can otherwise launder an invented premise into apparent authority. If a false premise is found, trace and correct its dependent rationale, launchers and verdict-scope claims; retain independently supported code findings without treating prior approvals as validation of the fabricated policy.

- For next-phase plan/handoff artifacts that connect existing workstreams or lanes, start with a bounded current-file research pass before drafting: repo docs, evidence dirs, current checkpoints and source files that the receiving lane can read, not prior chat/session history unless explicitly authorized. Build a source ledger of already-settled decisions versus genuinely open questions, then route the byte-bound proposal through Codex+Gemini before calling it reviewed or asking for implementation authorization.
- Separate public-facing text from internal provenance notes. Cite commit SHA + path + line anchors.
- For vendor-facing capacity or hardware briefs, classify every benchmark before it becomes a sizing claim: substrate-specific results (e.g. trie/index engine capacity), live-service capacity, batch throughput, and storage-footprint estimates are different classes. Do not phrase one class as a replacement for another; mark derived network/storage figures as illustrative unless benchmarked on the target workload.
- Conservative maturity labels: source/config can justify `Implementation-backed`, not `live`,
  `deployed`, `production` or `Operational` without a live check. Bridge code with stub-backed tests is a
  `prototype bridge` / `source-level bridge`, not a working integration.
- Keep local paths, credential-card names, internal card paths, private repo names and private meeting
  details out of public snippets. Treat README prose as context, not citable fact.
- No unsupported negative claims ("not integrated with X") unless a source pass established the absence.
  When the user says something is future work, encode it as scope, not impossibility.
- Architecture specs anchor to the runtime call path actually used, not a similarly named helper; ask
  reviewers whether sentinels can be swallowed by broad `except`, fallback chains or retry paths.
- Production go-live plans: reviewers challenge every read and restart path, not only the write hook.
- When one part of a spec is settled and another keeps expanding into new subsystems, present a split.
- When an upstream/reference pull lands after a checkpoint, write a short pull note (commits, maturity
  implications) and route it with the revised checkpoint to the same reviewers.
- An umbrella planning session that grows several tracks stays the owner of spec/state/decisions and
  issues bounded per-track handoff packets (goal, owner lane, scope, non-goals, authority, artifacts,
  verification, return format) rather than turning into an implementation session.

## Recovering a round after the worker dies

A reboot or killed lane loses the transcript but **not** the artifacts. Recover from disk, never from memory
or `chat_history_lookup`:

- **Trust the machine-readable dataset over the prose.** If the artifact has a companion decisions
  `*.json`/`*.csv`, that is the source of truth; diff every count and label in the prose against it. An
  interrupted revision pass characteristically leaves **prose drift** — sections still carrying pre-review
  wording for rows the dataset already corrected, including claims the reviewers explicitly overturned.
  Patch the prose toward the dataset, not the reverse.
- **Re-hash before quoting any prior sha.** The file on disk is usually *newer* than the hash in your
  context, because the dead worker revised it after its last report. Recompute and bind reviewers to live bytes.
- **Label self-audit as self-audit.** Fixing drift yourself is not a verdict. Record it as its own round with
  an explicit "no new reviewer lane" note, keep status *awaiting closure review*, and keep a pre-edit byte
  copy (`*.pre-<round>-fix.bak`) whose sha is cited in the artifact's review history.
- **Re-verify environment claims instead of carrying them over.** Pins, structure counts and mutation
  footprints asserted before the reboot are historical. Re-read them read-only and record the
  re-verification as a table; if a pin still matches, say the gate "still holds as written" but must be
  re-checked immediately before any write.

## Host pitfalls

- **Reuse a verified reviewer launcher instead of reconstructing flags at each handoff.** Keep the exact successful invocation in the workstream's transport artifact and give that path to successor workers. Diagnose stderr before retrying. For `agy`, check the installed help: `--sandbox` is a boolean, and a previously working plan-mode invocation uses `--mode plan --sandbox --output-format json --print-timeout 900s -p=...`; do not substitute guessed `--timeout`, `--prompt`, `--print`, or effort flags. For Codex scratch reviews outside a trusted repository, preserve `--skip-git-repo-check` and explicit read-only configuration. Treat these examples as version-sensitive, not permanent CLI guarantees.
- **Scope source-absence claims to searched refs and formats.** A default-branch or local-clone search cannot establish that an artifact is absent upstream: inspect relevant unmerged branches and cited sibling paths before treating a paper's implementation reference as nonexistent. Keep a missing runtime dependency distinct from an absent artifact, and prove load failure with a functional probe rather than exit status alone.

- **Keep re-verification from mutating reviewed evidence.** Before rerunning a verifier against a frozen or review-pinned bundle, inspect its result, log and cache destinations; an offline verifier can still overwrite its own prior evidence. If it writes into the bound tree, run it on a scratch copy or use a verified output directory outside that tree. Save fresh results separately and compare every review-pinned path against its original hash afterward, not only the ZIP hashes; a passing rerun does not establish preservation.
- **Preserve byte-bound artifacts with binary I/O.** Text-mode reads and writes can translate line
  endings differently across platforms, invalidating reviewed hashes and offsets or masking LF-only
  source matchers. Inspect raw bytes before diagnosing newline behavior; preserve the existing endings
  and verify the resulting bytes before rebinding reviewers. Do not force CRLF on an LF artifact.
- **Source-mutation evidence must fail closed.** Require a green unmutated baseline and an exactly-once
  source edit before crediting a caught mutant. Keep non-applying or ambiguous edits, missing test
  verdicts, and baseline failures distinct from a genuinely surviving mutant. For cross-platform
  reproduction and regression coverage, see the source-mutation procedure in
  `references/code-slice-schema-and-mod-review.md`.

- Never recursively search the user's home directory, Documents, Desktop, OneDrive or Dropbox for repos;
  cloud placeholders hydrate and can lock the machine. Use explicit paths and load
  `windows-safe-file-search` for uncertain discovery.
- `hermes profile list` / `hermes config path` may show the sticky default while the running session was
  started under another profile. If they disagree with the session's own guards, use explicit
  `profiles/<target>/...` paths, note the mismatch, and restart before relying on profile-scoped writes.

## Domain notes

Each domain file holds the review-specific pitfalls; generic craft lives in the named domain skill.

- **Wiki cards:** gate protected cards on body hashes, recorded field/history changes and ACLs, not
  `updated_at`: Decko can restamp related cards without content actions. Zero recorded actions is not
  hash-proven body preservation; timestamp movement alone does not block an authorized reversible local
  write. Recipe: `references/wiki-card-family-review.md`; drafting: `wiki-source-triangulation`;
  apply/readback: `wiki-publication-verification`.
- **Decks, creative strategy, game design, GM sessions:** protect locked slide structure; paste the
  actual text for voice decisions; classify every number before it reaches deck copy; add the Claude
  Design lane for visible artifacts; compare options with a ranked recommendation and leave the pick to
  the user. Read `references/deck-creative-and-gm-review.md`; craft in `investor-strategy-decks`,
  `claude-design-sync`, `live-gm-narration`.
- **Contracts, SOWs, financial workbooks, contract-to-implementation:** reviewers test whether clause
  mechanics implement the user's business instructions (payment trigger, cap leakage, acceptance); workbooks
  are versioned, never mutated. The same reference covers document-claim/ontology-projection review:
  precondition enforcement, evidence coverage, coherent epistemic corrections and consumer-specific meaning.
  Read `references/contracts-workbooks-and-rag-review.md`; craft in
  `business-contract-drafting`, `financial-workbook-modeling`.
- **Unity (simulation, UI, rules engines):** C# defaults, asset YAML, scene values and live editor state
  are separate evidence layers; runtime metrics are not pixels; a launched TestRunner run without its
  callback/result file is no verdict; harnesses prove mechanics, not feel. Read
  `references/unity-and-simulation-review.md`; mechanics in `unity-playmode-verification`,
  `unity-ui-visual-closeout`.
- **Schema/harness, DI transport, external-compiler mods, media catalogs:** challenge field lookalikes,
  hidden-information leakage and maturity labels; treat the user's compile report as the oracle for DSLs
  Hermes can't run. Read `references/code-slice-schema-and-mod-review.md`.
- **Hermes-fork specs and live operations:** relay-pipe defect classes, compaction/locking checklists,
  deploy/restart runbooks, destructive live-worktree clobber review. Read
  `references/hermes-fork-and-live-ops-review.md`.
- **Git, PRs and CI for code slices:** dirty-tree triage, WIP retriage, PR scope, CI failure
  classification without fake-green. Read `references/git-pr-and-ci-hygiene.md`.

## References

- `references/wiki-card-family-review.md` — reviewing and publishing wiki card families: loop shape,
  source passes, exact-edit packets, write/read-back pitfalls, cluster factory, umbrella programs.
- `references/deck-creative-and-gm-review.md` — decks, narration, voice calibration, option ranking,
  game-design vocabulary work, GM session planning and post-session review.
- `references/contracts-workbooks-and-rag-review.md` — contract/SOW review challenges, workbook update
  gates, contract-to-implementation (RAG) slices and data-provenance gates.
- `references/unity-and-simulation-review.md` — Unity simulation tuning, relay/TestRunner evidence, UI
  visual review, interaction-feel harnesses, rules-engine slices.
- `references/code-slice-schema-and-mod-review.md` — protobuf/harness schema reconciliation, DI transport
  seams, Hero Lab/embedded-DSL mods, large media catalog pipelines.
- `references/hermes-fork-and-live-ops-review.md` — Hermes-fork architecture/implementation review and
  live-ops change review (deploys, restarts, env grants, hardware RC).
- `references/git-pr-and-ci-hygiene.md` — packaging and closing code slices: worktree/WIP triage, PR
  scope, commits under consent gates, CI classification, fork visibility.
- `references/load-harness-review.md` — reviewing a load/capacity test: production refusal in the
  harness, status classes, raw samples, rate-limit attribution, reviewer questions.
