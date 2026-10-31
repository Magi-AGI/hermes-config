---
name: persistent-agent-triad
description: "Run or resume a persistent Claude+Codex/Gemini triad."
version: 1.1.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Claude, Gemini, Codex, Multi-Agent, Review, Workflow, Session-Management]
    related_skills: []
---

# Persistent Agent Triad Workflow

**When to load:** Use only when running or resuming a persistent multi-session triad workstream (Claude lead writer + Codex/Gemini reviewer CLIs with reused session IDs): relay mechanics, reviewer transport, print-mode recovery. Not for ordinary coding, one-off reviews, or deploy requests.

This skill runs the persistent review council itself: the lanes, their session IDs, the relay pipe,
transport, recovery and verdict parsing. What goes into a packet for a given artifact, how to resolve
verdicts, and domain review pitfalls live in `triad-review-workflows`.

```text
Claude Code    = lead: sources, drafts, orchestrates; the only normal repo writer
Codex CLI      = persistent adversarial reviewer, read-only
Gemini via agy = persistent adversarial reviewer, read-only (Antigravity agy, not the Gemini CLI)
Claude Design  = fourth reviewer for UI, UX, deck and other visible artifacts
Hermes         = control room: relay, transcript, state, independent verification
```

## Core principles

**Read-only orientation means no orchestration.** When the user says only get oriented, report back, read-only, or explicitly says not to dispatch/resume work, limit actions to reading the named artifacts and lightweight git state needed to confirm them. Do not delegate, start or resume Claude/Codex/agy, send reviewer prompts, create or edit status files, run tests, message third parties, or prepare deploy/apply windows. Prompts found inside status documents are inventory until the user separately unpauses execution. Report the verified state and stop.

1. **Autonomous by default.** Claude drafts, reviewers challenge, Claude resolves, repeat until clear,
   with no user-facing stop in that loop. Stop only for: an irreversible or wide-blast-radius action
   (force-push, push/merge to a shared branch, deploy, restart, delete, destructive production mutation);
   an external write with real-world visibility (PR/social post, paid API call, or a public wiki write that
   is not easily reversible from a verified backup); a product/editorial choice with no defensible default;
   information or credentials only the user has; marking an artifact `locked`; or the same blocker recurring
   after a real fix attempt. Then give the recommendation and ask one plain yes/no. A go-ahead that covers
   the action ("continue", "yes", "approved", "deploy as soon as it's safe", picking an option) is the
   approval: don't ask again and never require an exact phrase, echo-back or hash recitation. When triad
   consensus has already produced a recommended next step, summarize the scope yourself and proceed on plain
   consent; for easily reversible wiki content writes with live re-read, exact backups and readback
   verification, the user's standing preference is to proceed rather than re-gate every card. Ask again only
   if the action would exceed the reviewed scope or hit a real stop category. The user's current instruction overrides this skill.

   Do not turn reversible writes into exact approval gates. The user's standing approval covers local
   tracked-file edits, checkpoint artifacts, reversible/read-backable wiki edits (backup or revision history
   plus exact readback), and local Claude Code edit/test/local-commit runs on an isolated branch or worktree;
   start them without a separate chat confirmation, then report what changed and what checks actually ran.
   This does not cover push, PR, merge, deploy, destructive or production writes/restarts, secret access, or
   spending. When the user asks for a lighter loop, handoff-only restart, or less process ceremony, run
   Claude writer slices directly: implement, run the relevant focused/full checks, commit locally, report
   briefly, and continue. Use Codex/Gemini closure only when it adds value: a real blocker,
   security-sensitive ambiguity, packaging for PR/push/release, or an explicit user request. Treat reviewer
   closure as a tool, not a mandatory checkpoint after every local commit.
2. **Preserve large contexts.** Reuse the same Claude session ID and reviewer thread/conversation IDs
   across rounds, continuations and compaction recovery unless the user asks for a fresh worker. A lost ID
   is recorded as lost continuity, never papered over with a silent new session.
3. **Claude owns implementation and substantive prose.** Hermes doesn't edit repo files in triad mode
   unless the user asks; "continue" means "route the next packet to Claude / relay reviewer feedback".
   Claude authors repo/wiki writes, user-facing decisions and strategic replies; Hermes relays them
   verbatim with only mechanical notes (forwarding, verification status, tool failure, a narrow
   evidence caveat). If Claude overclaims, caveat narrowly and ask Claude to revise.
4. **Reviewers are read-only.** They ask before writing temp files, modifying repos or generating
   exhaustive artifacts. Claude Design critiques the visible artifact and design intent, not runtime
   correctness.
5. **Hermes automates relay, not reasoning.** It packages and sends packets, collects verdicts, updates
   state and runs verification. Claude runs the triad; Hermes is the relay/control plane, not the lead
   adjudicator. Before presenting a Codex+Gemini result as triad consensus, verify that a Claude lead
   session exists for the workstream and that Claude has authored or accepted the packet/adjudication. If
   no Claude lead session exists, establish/resume Claude first and treat any Hermes-made packet or
   Codex+Gemini-only synthesis as non-authoritative scratch. Hermes never advances past
   `changes_required` or `blocked`; it relays the findings to Claude, autonomously unless the resolution
   itself hits a stop category. If Hermes or another agent has drafted an orientation note,
   recommendation, variant artifact, or placement decision inside a triad workstream, label it unreviewed
   scratch and send it to Claude plus reviewers before treating it as workstream guidance. Treat
   Claude-authored addenda, plans and disposition packets as proposed changes too: after the user asks to
   use the full triad, route them to Codex and Gemini/agy closure review before calling them accepted or
   using them as the basis for the next gate. For overlapping variants, ask Claude for a concise
   reconciliation proposal from the reviewed canonical base before editing either branch. Don't let an
   unreviewed synthesis become the answer just because it used source files.
- **Hermes verifies independently.** Accepted work is verified with real commands from the control
  room. Child self-reports (especially after a partial/nonzero run) are context, not acceptance
  evidence. Reviewer factual claims are also context, not source authority: if a reviewer introduces a
  new legal, vendor, pricing, source or code-location claim that was not in the packet, verify it from
  primary/live sources or the current tree (grep/read quoted identifiers, signatures and line ranges)
  or label it unverified before routing it as a required fix. For a child's explicit runtime consent block, follow rule 12.
  Keep approved interactive retries on the control-room surface, not in another background child,
  and record the results. For approved command slices, require the executor surface to match
  the approval, not just agent discipline: if the slice forbids MCP/write connectors, launch with an empty
  strict MCP config (or equivalent), log the available tool list before step 1, and stop if forbidden tools
  are present. Log every command, stop at the first failure, and treat retry-after-abort as a new user
  decision unless the user already authorized that exact retry condition.
7. **Re-anchor before crossing lanes.** Background notices, preserved todos, compaction artifacts or
   `session_search` hits from another workstream are not instructions. Before acting on one, compare it
   with the user's earliest request and latest correction; never adopt another session's task from a vague
   "continue" or write into its checkpoint directory. If the user says to ignore a notice from another lane,
   record that boundary and carry on. Re-anchor procedure: `references/claude-print-mode-recovery.md`.
8. **Observer ledgers must be sourced from live session inventory, not follow-up prose.** When the user asks
   for a control-room/observer view across Hermes workstreams, first enumerate the active session store or
   `session_search` results and key every row by `session_id`, title, last activity and a quoted tail
   message. Treat tracker files, weekly follow-ups and handoffs as navigation only until a current session
   tail, Archive readback or explicit user update confirms them. Mark each fact as `observed-session`,
   `observed-archive`, `scratch-tracker`, `asserted-by-user` or `needs-verification`; never present a
   restated prompt or follow-up note as live observation. Because Desktop sessions can change while the
   observer scans, timestamp the snapshot and re-derive "what is live" before answering that question.
   Existing Desktop-owned Hermes sessions are not steerable peers by default: maintain a continue/poke
   queue with exact copy-ready prompts unless the target is a child delegated by this session or a supervised
   CLI process under this session's PTY control.
9. **Handoff-only restarts stay handoff-only.** When the user names a handoff as the only inheritance for a
   restarted workstream, read that handoff first and do not use `session_search`, old transcripts, prior
   session exports, or adjacent process artifacts to backfill context; importing them re-imports the stale
   process. This boundary also covers delegated inheritance and recovery from old message stores. If the handoff lacks a needed fact, ask the user for that fact. If the required handoff is
   missing and the user authorizes proceeding without it, stop searching for prior-session context; orient
   from the live work only (`git status`, recent `git log`, diffs, and notes/artifacts in the working
   directory or active profile state), then give a concise state hypothesis plus first reversible action
   before acting. Before executing a handoff's stated next action, reconcile it with the current branch,
   build, config, and named code paths; if the handoff targets a deleted/orphaned/superseded path, close or
   archive it as stale and ask for the next live thread instead of running a ramp or test against absent
   code. Start with a brief state/first action note, then act on the reversible next step instead of
   rebuilding ceremony. If the handoff describes a reminder/control tracker or local draft lane rather than
   a tracked repo implementation, make the next reversible local artifact/edit with Hermes file tools
   instead of launching a full Claude/reviewer loop; reserve the triad lanes for repo writes,
   publication-ready prose, or decisions that need adversarial review.
9. **Hermes must not replace its own live install.** It may prepare and verify the merge/install
   packet and do read-only post-install checks, but an outside Claude/process performs the live
   replacement.
10. **Lock rule.** Recommendations are `proposed`, the user agreeing to a description is `acknowledged`, and
   only the user's explicit full-artifact manual review/test makes a decision `locked`. It governs freezing,
   not proceeding. Don't ratify narration, deck copy, public prose or code behavior from a summary.
11. **Clear stops.** Say running, finished, or waiting for your answer; questions first. Relay Claude's context/options/stakes/recommendation in chat, including unseen widgets. Name who acts/decides.
12. **Runtime consent blocks are authoritative.** If a tool or Hermes returns a consent block
    ("BLOCKED: ... without user response", "Do NOT retry"), stop, report the exact gated action, and ask
    the user plainly. Don't retry, rephrase, split or switch tools to get around it; a chat approval after
    the fact doesn't override it unless a fresh attempt's prompt is actually accepted. If the user later
    reports that the approval surface, Hermes app, terminal, or machine was restarted or that they are now
    watching for the prompt, treat that as changed control-plane state and make one fresh bounded attempt
    before saying the lane is still blocked; do not answer from the stale block result. This applies
    to nominally read-only reviewer dispatch too; keep the thread and packet path for the fresh attempt.
    One lane started plus one lane blocked is not consensus.

## State and relay pipe

One state directory per workstream under the active profile:

```text
%LOCALAPPDATA%/hermes/profiles/<profile>/triads/<workstream-slug>/
  state.json      # repo path, Claude session ID, agy conversation_id, Codex thread ID,
                  # round counter, packet/result paths, verdicts, waivers, status, safety notes,
                  # lean_triad_mode (truthy)
  README.md
  checkpoints/
  logs/           # raw CLI JSON/JSONL, stderr
```

Captured bodies and decision state live next to the workspace so reviewer lanes can read them without
extra grants:

```text
<workspace-root>/.triad/<workstream-slug>/   # git root, else cwd; gitignored
  <label>.md                                 # `hermes handoff capture` output
  decisions.jsonl                            # proposed / acknowledged / locked
```

`triad.handoff_dir` in `config.yaml` or `--dir` overrides the location; both need a per-lane grant and
a readability smoke test first. Pre-dispatch order, every time:

```bash
# 1. Capture the authoritative body once, exactly as stored. Prints the path.
hermes handoff capture --workstream <slug> --label <label>   # --session <id> / --message-id <id> to select
# 2. Smoke-test readability from the RECEIVING lane's workdir. Record only metadata:
#    lane=<claude|codex|agy> workdir=<path> path=<path> show_rc=0
hermes handoff show <path>
# 3. Render decision status into the packet.
hermes handoff decisions --workstream <slug>
# 4. Finish all other packet content.
# 5. Lint last; non-zero exit blocks dispatch. Re-run if anything changes afterwards.
hermes handoff lint --strict --path <packet>
```

- **Never paste `hermes handoff show` stdout into a packet or chat.** That stdout is the protected body;
  readability proof is the metadata line. "Verbatim command output" in evidence means test/build/status
  output only.
- Capture once and relay the path; don't read the body into Hermes' context and re-emit it. A packet
  must not also carry large verbatim chunks of a body it links.
- A path that fails its smoke test is never dispatched: add `--add-dir <dir>` (or the lane's
  equivalent), copy the bundle into an allowed workspace, or inline.
- Plain `lint` is for mid-draft; `lint --strict` is mandatory at dispatch.
- `locked` needs a recorded review event in the user's own words:
  `hermes handoff decide <id> --status locked --review-event "<what the user reviewed>"`; the command refuses
  `locked` without one. Render status inline in packets:

```text
DECISION STATUS (from `hermes handoff decisions`)
  proposed      deck-slide4-layout  - not binding, agent recommendation
  acknowledged  narration-split     - not binding, the user has not reviewed the artifact
  locked        slide-order         - [reviewed: "<the user's words>"]
```

## The loop

Lean thin-relay is the default for every workstream (details in `triad-review-workflows`):

1. Hermes passes the user's message to the same Claude session as-is, adding only transport metadata
   (slug, session/lane IDs, response marker). Claude does source discovery and assembles handles.
2. Claude returns a proposal/checkpoint. Relay its first provisional plan to the user as
   `provisional - review running` on creative/wiki work; code can stay heads-down until testable.
3. Dispatch reviewer packets to Codex and agy independently (plus Claude Design for visible
   artifacts), each in its persistent thread, carrying the artifact/diff and focused open blockers.
4. Relay reviews back to Claude by handle; Claude addresses each issue. Record the exact fix-packet
   revision sent at dispatch. Queue reviewer findings or addenda that arrive after the writer starts for
   an explicit same-session follow-up after that pass exits; updating a linked file does not prove the
   running writer read it. Before closure review, reconcile every finding against Claude's resolution so
   late-arriving blockers cannot silently disappear from the fix scope.
5. Update `state.json` (verdicts, paths, IDs, next step). Repeat until no blocking issues, then
   implement. Batch `approve_with_notes`; after two `changes_required` rounds on one artifact, ask
   whether it is a scope split.

For manually launched visible section sessions this chat is coordinator-only: supply copy-paste starters and readable sources, never substitute `delegate_task` implementation without background authorization. A prompt file is not a running session; a user-relayed return is received, not approved or delivered; an archived child chat closes neither its parent nor a parked request; a historical lane label proves no live owner. Report accidental hidden execution plainly and stop it.

### Cross-lane alignment checks

When the user sends an alignment check or cross-lane status request, preserve the user's text verbatim as
the governing prompt and ask the Claude lead for exactly the requested lane reply artifact. This supersedes
queued next steps in that lane until the requested reply is delivered. Do not turn the reply into a new triad
round, dispatch reviewers, contact other lanes, or synthesize a consensus unless the prompt explicitly asks
for that.

A pasted team thread or incident discussion is not a request for prose: if the user asks whether issues are
handled, produce a coverage tracker (issue → status, owner, next action, risk); draft wording only when asked.
A prompt that approves a bounded slice but asks for a plan first gets only the plan: no execution, no source
edits, no endpoint contact, and no approval inferred from placeholders like `[endpoint]` or `[N]`. Once every
placeholder holds a literal value and the slice is opened, run exactly that slice (bound values, no fallback
host/provider, every attempt and setup failure recorded) and stop with the requested report. Gate closure is
plain language, not exact-phrase ceremony: ask any remaining boundary question plainly, take the plain answer,
and proceed when only local/reversible execution remains. Keep word caps, evidence tiers and glossary
requirements exactly. An "attached" reply from another lane must be real before dispatch: copy and byte-verify
the named artifacts into the receiving lane's inbox, or have Claude note that they are missing rather than
inferred. Save the lane's answer as the checkpoint and relay it verbatim with path/hash notes only.

### Lead-presence recovery

If the user questions whether Claude is actually leading: check logs/state for the Claude `session_id` and
recent checkpoint/resolution outputs; create or repair `state.json` (repo, branch, lane IDs, waivers,
current round); resume the same Claude session for the next packet; route corrected output back
through the reviewers before committing or pushing.

### Background delegation recovery

A `delegate_task` or wrapper timeout is transport state, not a verdict. Before retrying, list live children
(`delegate_task(action="list")`) and read the live transcript, subagent summary and target artifact paths. A
running child is reported as running, never duplicated against the same artifact; a process-completion notice
from inside a child is not the child result. If the reviewer subprocesses finished but the wrapper keeps
retrying, steer it to stop, parse the existing stdout/stderr/done files and finalize. If the user needs the
result now, extract a clearly labelled interim answer from verified evidence and replace it when the result
lands. If no child is live and nothing surfaced, recover from disk: bind the landed artifacts, read the
transcript for verdicts, retry only the missing step. A truncated or iteration-capped result, or a report with a
pending hash/count, gets a read-only verification pass before it is relayed as final. After a reboot check for
the expected output file first; the timeout is never the substantive blocker when the real issue is a lane split
or an unverified artifact.

### Recovery when Hermes implemented out of band

Treat the unreviewed diff as suspect: snapshot `git status --short`, `git diff --stat` and a full patch
of tracked and untracked files; send Claude a read-only checkpoint asking `accept_base` /
`revise_first` / `rollback_partial` / `rollback_all` / `pause_for_review`; route Claude's answer plus the
bundle to the reviewers; get Claude's resolution before further writes; stay in relay mode until Claude
starts the next writer packet.

### Writer passes

- Before a writer pass from a handoff, release-scope row, or frozen inventory, verify the active branch
  actually contains the code baseline the row describes: `git rev-parse --short HEAD`, `git branch --contains
  <scope-commit>` when a commit is named, and the named authority/source files. If the scope's files or
  commits live only on a side branch/worktree, integrate or deliberately switch to that track before asking
  Claude for row-level fixes; a writer on the pre-integration branch patches stale or missing code.
- Scope each Claude writer packet to one revision with explicit non-goals; split broad cross-surface
  packets (config + Electron main/preload + renderer + tests) into sequential ones early.
- Maintain one writer per worktree. Do not dispatch overlapping Claude or child writer tasks against the same
  repository; reviewer lanes stay read-only. If a writer reports a file collision, patch failure, or
  unexpectedly reverted diff, wait for every writer process to finish, verify `git status`, no git lock
  files and no native writer process, then retry as a serialized slice. Git has no per-file locking, so
  parallel writers can silently clobber edits.
- For handoff-only restarts, forbid new tracked handoff/status/process documents unless the user asked for
  one. Put relay prompts and evidence under the triad state or untracked artifact directories; if an agent
  creates or commits process ceremony, inspect it as suspect debris before carrying it forward.
- Tell Claude: if turns run out, stop changing code and write a minimal checkpoint (files done, gaps,
  tests not run).
- A clean pass doesn't need its own checkpoint; checkpoint on a blocker, a partial/nonzero result, a
  review handoff or final verification.
- Before risky continuations on dirty work, save a full patch bundle (`git diff --binary` plus
  `git diff --no-index /dev/null <untracked>`); if a run leaves the tree unexpectedly reset,
  `git apply --check` first, then send Claude a recovery packet that forbids destructive git operations.
- A dirty tree holding an uncommitted security fix or other high-value work is snapshotted outside the repo
  before nearby slices run (binary patch of tracked changes, verbatim untracked copies, SHA256 manifest,
  re-apply notes; HEAD/status/diff/reflog proven unchanged). The snapshot removes loss risk; it does not decide
  who lands the fix.
- When a reviewer finds a lifecycle bug (restart/stop/reset/repair/reconnect), have Claude audit sibling
  paths that could bypass the same invariant, and ask the closure review about them explicitly.
- When authoring executable scaffolds under an author-only/no-execution approval, treat every CLI path as
  an execution surface: gate `--help`, `--describe`, parser errors and metadata modes behind the same
  approval as real runs. Use fixed `prog`, `add_help=False`, pre-argparse closed-vocabulary token scanning,
  and fixed-category diagnostics; never echo supplied values, paths or unknown field IDs in refusal output.

### Claude print-mode exit triage

Treat exits as a state machine, not pass/fail (detail: `references/claude-print-mode-recovery.md`):

- Exit 0 with a checkpoint: inspect it, then verify from Hermes.
- Nonzero / `error_max_turns` / partial with a changed diff: read the JSON log subtype, inspect targeted
  `git status`/diff, run cheap gates, then continue the same session with unchanged scope and only the
  remaining gaps. If commits or other side effects may exist, verify them directly; if they are correct
  but the report is missing, ask for a no-write final report from Hermes-verified evidence.
- Nonzero with no diff: look for auth, permission, allowlist, capacity, rate/session limit or stale
  deferred-tool markers; fix the cause before retrying. `subtype: success` whose `result` is only a
  session-limit message is incomplete: queue the same narrow packet after the reset.
- Work appears done but no checkpoint: no-tools checkpoint-only prompt to the same session; Claude must
  declare `complete` or `needs_review`. Don't infer acceptance from the diff.
- Repeated partial exits on a broad packet: split it.
- Permission-gated or interrupted pass: inspect for partial edits; continue with an explicit allowlist in
  the same session. After a kill on Windows, check for orphaned `claude.exe` writers before relaunching.
- A resumed writer with no stdout/stderr, tool activity or side effects for roughly 10 minutes may be
  stalled. Check its live process and recorded project directory before diagnosing it; a different launch
  cwd is a possible cause, not proof. Stop only the identified owned writer and confirm no orphaned writer
  remains, then retry the SAME session from its recorded cwd with a narrow packet and stream-json output.
  A stall alone does not establish lost continuity, and a routine mechanical slice does not justify a
  fresh session. Start fresh only when the user explicitly requests it or the stored session is genuinely
  lost/rejected; record the continuity break and carry forward the complete authoritative source bundle.
- Long Claude authoring passes run as a background terminal process (`notify=true`, stdout/stderr files, an
  explicit target path) with `--output-format stream-json --verbose`; a JSON-only run that hangs silent with no
  diff is relaunched as a smaller same-session stream-json slice before the lane is called blocked. On a
  foreground timeout with empty output, inspect the output/stderr/target and the live process, and let the
  original writer exit before starting any other writer (duplicates race partial files). If a resumed and a
  fresh writer both stall with no side effects, kill the orphan, use a fallback worker only under an exact
  file allowlist/no-execution scope, route its artifact through the reviewers and record the continuity break.

## Packet and verdict format

Default for routine work: three plain Markdown sections, no boundary tokens, no rigid schema.

1. **Proposed changes / commits** - what and why.
2. **Verification & test evidence** - what was actually run and what it showed.
3. **Blockers / open tradeoffs.**

A reviewer's verdict in its own words (approve, or specific blocking issues) is valid; don't demand
keyword compliance.

**Classic/full-audit mode** (production, destructive ops, publication finality, or when the user wants the
paper trail) uses structured blocks. A block is countable only when complete (start and end markers
present); a truncated block is `no_verdict` until a retry returns it whole.

Redact security/audit packets before dispatch; retain only non-secret class/length/hash evidence and keep
unredacted findings machine-local. Scope credential-absence claims to the inspected runtime. Before
requesting credentials or changing guards, trace the working launcher, relevant user/service configuration
and cache path with presence-only checks: child processes may inherit different environments. Distinguish
transcription, diarization, cached loading and provider authentication. Format/history do not prove a
credential valid or unrevoked; report operational validity untested unless an authorized provider check ran.
Keep unverified prod alignment a blocking review question before severity/remediation is finalized.

```text
TRIAD_CHECKPOINT   status: ready_for_review | needs_user | complete; task; summary; proposed_changes;
                   verification_needs; reviewer_focus; next_intended_action   ... END_TRIAD_CHECKPOINT
TRIAD_REVIEW       reviewer: Gemini | Codex; verdict: approve | approve_with_notes | changes_required |
                   blocked; blocking_issues; non_blocking_issues; hallucination_or_drift_risks;
                   privacy_or_publication_risks; recommended_verifications; questions_for_claude
                   ... END_TRIAD_REVIEW
TRIAD_DESIGN_REVIEW  same shape for Claude Design: visual_blocking_issues; visual_non_blocking_issues;
                   hierarchy_density_accessibility_notes; design_system_or_brand_fit;
                   recommended_visual_verifications; questions_for_claude
TRIAD_RESOLUTION   status: revised_plan_ready | needs_user_decision | blocked; addressed (issue,
                   resolution); disagreed (issue, reason); needs_user_decision;
                   revised_blocking_verifications (id, command_or_source, purpose);
                   (older checkpoints spell `user` statuses with the owner's name, e.g.
                   `needs_<owner>_decision`; treat them as the same status)
                   public_draft_safety_rules; next_checkpoint_plan   ... END_TRIAD_RESOLUTION
```

## Lane quick reference

Full variants and recovery: `references/reviewer-transport.md`.

**Model pinning.** A resumed session keeps the model it started with, so pass model flags on every
invocation, fresh and resume. The user's standing preference is the latest model at maximum effort on every
lane.

- Claude lead and Claude Design: `--model opus --effort max` (`opus` is a rolling alias).
- Fable is a Claude CLI model (`claude --model fable`), not a Hermes tool: don't search the tool catalogue for
  it. `delegate_task` children use their configured route and cannot self-select Claude CLI models.
- Codex: `~/.codex/config.toml` sets the default model and `model_reasoning_effort`; there is no rolling
  alias, so check it (or `codex exec --help`) at the start of a workstream and bump it when a newer model
  ships. Override per call with `-m <MODEL> -c model_reasoning_effort=max`.
- agy: pin a `-high` model id (check `agy models`; this lane tends to lag, so re-check per workstream).
  Prefer the current flash-high tier for reviewer cadence; the pro-high tier is too slow. Don't add agy's
  `--effort` flag on top of a suffixed model id.

**Claude (print mode).** Flags first; end variadic `--allowedTools` with `--` or use stdin. Grant paths
with `--add-dir`; edits need `Edit`. For read-only work use hard `--tools`, not permission-preapproving
`--allowedTools`.

```bash
claude -p --model opus --effort max --resume <session-id> --add-dir <state-dir> \
  --output-format json --tools 'Read,Grep,Glob' -- "$(<packet.md)"
cat packet.md | claude -p --model opus --effort max --resume <session-id> --add-dir <artifact-dir> \
  --output-format json --allowedTools 'Read,Edit,Write,Grep,Glob'
```

**Codex.** Flag placement is version-sensitive: check `codex exec resume --help` before trusting an old
shape. For resumed read-only reviews, do not put `--sandbox`/`-s` after `resume`: current Codex rejects it.
Enforce read-only with `--config 'sandbox_mode="read-only"'` on `codex exec`, keep the packet on stdin,
and preserve the JSONL `thread_id` for closure reviews. If a flag is rejected, fix the invocation shape
once; don't loop malformed commands.

```bash
codex exec --json --sandbox read-only --skip-git-repo-check -C <workdir> -o <review.md> - \
  < <packet.md> > <events.jsonl> 2> <stderr>
codex exec --json --skip-git-repo-check --config 'sandbox_mode="read-only"' -o <review.md> \
  resume <thread-id> - < <packet.md> > <events.jsonl> 2> <stderr>
```

`refresh_token_reused` / `token_expired` in stderr is auth state: ask the user to run `codex login`, then
retry the same thread. A complete `-o` artifact with `turn.completed` in the JSONL counts even if the
wrapper hangs; kill only the stale wrapper. If a Codex review stream disconnects after substantive agent
messages but before a final report, extract the available agent messages, verify new claims against the
sources/arithmetic, then try one concise final-report resume after the prior writer exits. If resume hits
an active-writer/thread-lock conflict or fails again, stop relaunching, mark the lane `partial/no_clean_verdict`,
and finish from the verified partial findings plus the other reviewer lanes instead of letting transport
retries block the workstream.

**agy (Gemini lane).** Use `antigravity-agy-worker.sh` when present, else `agy` with the same posture.
Do not insert an `agy run` subcommand: current agy treats `run` as an unexpected argument/prompt hazard and exits before the review starts. Do not use `--message`: current agy has no such flag; pass the prompt with `-p="..."` / `--print="..."` or stdin/stream mode when supported.
Before invoking, unset `GOOGLE_API_KEY`, `GEMINI_API_KEY` and `GOOGLE_GENAI_API_KEY` so the lane stays on
subscription OAuth, not metered API billing.

```bash
agy --conversation <conversation_id> --add-dir <checkpoint-dir> --mode plan --sandbox \
  --output-format json --print-timeout <duration> -p="Read the packet file: <abs-path>"
```

- `-p` swallows the next token as the prompt: write `-p="..."`, never `-p --add-dir ...`.
- `--print-timeout` expects a duration with a unit (`540s`, `10m`), not a bare number; a bare integer
  fails before the review starts.
- Pass a short `-p` naming the absolute packet path; never expand the packet into argv
  (`Argument list too long`). Bare positional prompts are rejected; prefer `-p="..."`/`--print="..."`
  over putting the prompt last. A path isn't readable unless its directory is granted with `--add-dir`.
  If a headless reviewer attempted unnecessary shell work, retry once in the same conversation
  using permitted file reads only, explicitly forbidding shell and `RunCommand`. If sources remain
  unreadable, use the no-tools embedded transport in `references/reviewer-transport.md` and limit the
  verdict to those sources. Explicit runtime consent blocks follow rule 12, not a fallback route.
- Resume with `--conversation <conversation_id>` from the JSON output. There is no `--list-sessions`; a
  lost ID means a fresh, fully self-embedded review with the continuity loss recorded.
- Keep `--mode plan --sandbox`; do not add permission-bypass flags as denial recovery. Request genuinely
  needed new access: a prompt and timeout do not enforce read-only permissions.
- `SUCCESS` with an empty `response` is `no_verdict`. Inspect the denial, use permission-preserving
  recovery, and verify reviewer quotes against supplied sources before crediting approval.
- agy has no MCP allowlist; keep reviewer packets filesystem-readable.
- **Resource guard.** After a memory runaway, quarantine the lane as `no_verdict/resource_guard_required`
  until it runs with: preserved conversation ID, `--mode plan --sandbox --output-format json`, packet
  paths, minimal `--add-dir` grants, no MCP/shell side work, a wall-clock timeout, and a
  process-tree RSS watchdog.

**No verdict is never approval.** Quota, timeout, empty or wrong-shape output, a clarification prompt, or
a status/content mismatch with no complete parseable review is `no_verdict`: save the raw output and ID,
retry once in the same thread with a compact self-embedded packet, then proceed. For agy JSON, a
`status: ERROR` caused by a retry/capacity notice is transport metadata, not automatically `no_verdict`,
when `response` contains a complete current-topic review. Preserve raw output/hash/error and validate its
source reads; count it only after one bounded, no-tools, same-conversation confirmation matches the verdict
and blockers. A complete matching confirmation counts as `usable_with_transport_caveat` even if its
envelope reports ERROR; never call it clean transport or loop confirmations. Empty, incomplete, off-topic
or source-unreadable results remain `no_verdict`: retry once before waiving. The user has a standing waiver for the claudetriad profile to proceed on Codex's
verdict when the Gemini/agy lane is blocked by quota, resource guard or repeated transport failure; label it
`waived/no_verdict`, never `approved`, and don't stop to ask. If Codex itself returns no verdict, retry once,
then report it.

## Windows notes

Detail: `references/windows-and-mcp-permissions.md`.

- In Git Bash use `/c/...` paths for shell commands, but pass `C:/...` paths into native Python/Node
  (`pathlib.Path('/c/...')` breaks). Node CLI shims may be `.CMD`; call them via `cmd.exe /c`,
  `shutil.which`, or a shell.
- Never recursively search the home directory or cloud-synced folders; load `windows-safe-file-search`.
  A broad home scan needs the user's okay.
- External agents can reintroduce CRLF; if `git diff --check` fails only on that after green tests,
  normalize the touched files to LF mechanically and rerun.
- A native Python process running `bash -lc 'git status'` can falsely report every file modified; use
  direct `git` calls for evidence.
- Killing a Hermes wrapper can leave native `claude.exe` writers alive; clean them up and restore a
  single writer before trusting any tests.
- Headless MCP authorization shows up as invisible denials. When the user wants to approve, run the agent
  interactively from the narrow workstream directory, approve read/search tools only, and don't persist
  approvals to `settings.json` unless the user says so.

## References

- `references/reviewer-transport.md` — agy and Codex flags, invocation variants, conversation/thread ID
  recovery, empty/ERROR/stale reviews, large packets, sanitization, reviewer branch safety. Read when a
  reviewer dispatch fails or returns something odd.
- `references/claude-print-mode-recovery.md` — Claude lead recovery: session limits vs max turns,
  timeouts with side effects, resume recipes, stream-json read-only recovery, drift re-anchoring,
  exit-code capture bugs, orphaned writers. Read when a Claude run exits nonzero, stalls or hits a limit.
- `references/evidence-and-status-honesty.md` — reporting status honestly, exact-packet audit
  discipline, ledger closure, parallel-agent interference, status during long work. Read before
  reporting consensus or when an audit/evidence result looks off.
- `references/windows-and-mcp-permissions.md` — Windows/Git Bash quirks, dependency/lockfile and
  installer pitfalls, MCP connection vs tool permission, browser-control MCP routing. Read when a lane
  fails for host or permission reasons.
