Scope: generic, cross-project triad-process rules distilled from GAIA/Differentiable-Intelligence checkpoint files, GAIA/DI-domain-specific knowledge (attribution/credit invariants, PRIMUS/MAGUS/HERMES layer distinctions), and orphaned cross-session-followup-routing content that did not fit the desktop-isolation or fork-reconciliation reference files.

> **NAMING COLLISION WARNING — READ THIS FIRST**
> The GAIA project uses **"HERMES"** as the name of a GAIA/Differentiable-Intelligence *sub-component* — its causal-attribution module (`AttributionTrace`, `CausalLink`; answers "what caused what"). This is a **completely different thing** from the **Hermes AI-agent-runtime** that this entire skill library documents (Desktop, backend isolation, fork reconciliation, compaction queue, etc.). Whenever this file says "HERMES (GAIA)" or "HERMES [GAIA's causal-attribution component]", it means the GAIA sub-component, never the agent runtime. Do not merge GAIA-HERMES content into any `hermes-*` runtime reference file, and do not let GAIA-HERMES content shape assumptions about the Hermes agent runtime's architecture.

## Generic cross-project triad-process rules

These rules were extracted from GAIA-project checkpoint files but are general triad-process lessons, reusable for any persistent-triad workstream regardless of project.

### Caveated reviewer results

If a persistent reviewer transport returns wrapper `status=ERROR`/quota exhaustion but the response body contains a complete, coherent `TRIAD_REVIEW` block, record both facts (wrapper/error state and the full review body) — do not count it as unconditional hard approval by default. For planning-only checkpoints, ask the user whether to accept it as sufficient with the caveat recorded, treat it as advisory, or wait/retry. For execution/deploy/admin gates, keep the stricter posture: no-verdict unless the user explicitly waives or accepts the caveat for that gate.

### Architecture alignment before implementation

When a discussion uncovers sequencing drift, create a lightweight architecture checkpoint before further code:
1. Record the accepted summary/reference.
2. Compare it to live repo facts.
3. Ask Claude for a `TRIAD_CHECKPOINT` deciding sequence and scope.
4. Route the checkpoint to reviewers.
5. Ask the user for exact gates before commit/push/PR or contract-scope decisions.

### Dirty worktree PR packaging

For a narrow PR from a dirty worktree — preserve unrelated dirt and never stage it by accident; stage exact file paths only; verify the feature commit's path list with `git diff-tree --no-commit-id --name-status -r <commit>`; reconcile with `origin/main`, rerun verification, push, open the PR, poll PR checks; report merge/deploy/restart/live actions as separate non-actions unless explicitly authorized.

### Claude Code permission false positive

If Claude Code blocks git in a linked worktree despite an exact user gate — stop, verify no changes happened; record a rerun note with exact scope and non-actions; rerun only that bounded task with `--permission-mode bypassPermissions` if the user's gate already authorizes the git operations; independently verify status, commit files, PR, CI, and non-actions afterward.

### Independent implementation branches for disjoint checkpoints

When the next checkpoint has no code dependency on an open PR, prefer a fresh worktree/branch from current `origin/main` rather than stacking on the open PR — keeps the next PR's diff clean and lets the earlier PR land on its own timeline. Still check file overlap and merge-tree/conflict risk before later merge sequencing. Use this when the open PR awaits a separate merge/deploy gate, the next slice touches mostly disjoint files, or a stacked PR would carry the earlier PR's diff until it merges. Keep the older PR explicitly unmerged and untouched.

### Local implementation vs packaging gates are separate approvals

A user saying "continue with the recommended next steps" can cover local uncommitted implementation when the prior checkpoint already scoped it as safe/local — it does not automatically authorize packaging. Keep a separate gate for: staging exact paths; committing; pushing; opening a PR; merging to main; deploy/restart/live/browser/prod actions.

### Review bundles must be refreshed after fixes

When reviewer packets include a full diff bundle, refresh it after any post-review fix before using it as archival evidence or closure-review context — Codex may correctly approve current source while flagging a stale bundle as nonblocking process debt. Include untracked files explicitly (`git diff --no-index -- /dev/null <file>`). Recommended refresh shape:
```text
git status --short --branch
git diff --name-status -- . ':(exclude)<unrelated-dirt-glob>'
git diff -- . ':(exclude)<unrelated-dirt-glob>'
git ls-files --others --exclude-standard -- . ':(exclude)<unrelated-dirt-glob>'
git diff --no-index -- /dev/null <untracked-file>   # for each untracked implementation file
```
After refreshing, grep for the exact fix markers the blocker required before claiming the bundle is current.

### agy/Gemini quota after code changes is not closure approval

If agy/Gemini produced an earlier caveated review inside an ERROR/quota wrapper and the code changed afterward, do not count that earlier review as closure approval for the new diff. If quota remains exhausted, record the closure lane as `waived/no_verdict_due_quota` under the user's standing quota waiver and route the changed diff through the remaining reviewer(s).

### Pre-review smoke probes

Do not rely only on the lead agent's green test list before reviewer dispatch — run one or two cheap, adversarial probes against the new API boundary to catch untested fail-closed behavior. Example: a direct probe found `build_attribution_trace(..., evidence=None, ...)` leaking a raw `TypeError`; routing a micro-fix before review reduced churn. Good probes are small, deterministic, and directly tied to the packet's contract: malformed inputs should raise the domain error, not raw exceptions; one-shot iterators should either be supported or fail closed consistently.

### Reviewer closure after code changes

A concrete `changes_required` from Codex controls even if Gemini/agy has an approval. After the lead fixes the issues: (1) rerun Hermes verification; (2) refresh the diff bundle; (3) route a focused closure review on only the blockers and regression risk; (4) ask Claude for a final resolution only after closure is nonblocking.

### PR packaging vs merge gates are different gates

Packaging a PR (stage exact reviewed non-image files, exclude unrelated LFS/image dirt, commit, push, open PR, poll PR checks, record PR-triggered deploy jobs as skipped when the event is `pull_request`) is not a merge gate. For a merge gate: inspect the workflow before asking for approval — if `.github/workflows/*` deploys on `push` to `main`, prepare a non-executing gate packet stating the exact workflow side effects. A vague "continue" or "I'll approve prompts" is not enough for a merge that may trigger dev/prod deploy jobs. Ask for copy/paste approval naming: PR order, merge method, branch deletion, acceptance of GitHub Actions deploy attempts if configured, no manual deploy/restart/live actions, and an explicit stop point.

## GAIA/Differentiable-Intelligence domain knowledge

This section is GAIA/DI-domain-specific content, not general Hermes-runtime process guidance. Load it when actually working on the GAIA project.

### Attribution/credit-system invariants

**Weight/polarity credit systems**: treat `weight` as a non-negative magnitude and make polarity the sole source of direction. Add regression tests proving negative weights fail closed; otherwise a negative magnitude can invert loss penalties into rewards.

**Validate-then-store iterable helpers**: materialize one-shot iterables exactly once and store the validated materialized value (a validate-then-`tuple(iterator)` pattern consumes generators and silently drops data). Add tests for generators, strings/bytes, scalars, and bad elements — reject strings/bytes and non-iterables with the domain error rather than leaking a raw `TypeError` or iterating characters. Example bug caught: `build_attribution_trace(..., evidence=None, ...)` leaking a raw `TypeError`.

### Architecture-alignment-before-runtime-slices pattern

Use this when a GAIA/DI implementation workstream has advanced through adapter/transport/bridge mechanics while the user asks how broader GAIA plans (PRIMUS, MAGUS, HERMES [GAIA's causal-attribution component — **not** the Hermes agent runtime], inference control, Magi Plan) should factor into the architecture.

Pattern:
1. Treat the prompt as a design-alignment checkpoint, not an implementation continuation — do not package/merge/deploy while the user is asking whether the architecture is still right.
2. Pull the current canonical Plan/GAIA wiki cards before answering, especially: `The Plan+Magi cognitive architecture`; `GAIA Project+Differentiable Intelligence+Overview`; `+Implementation Plan`; `+Control Plane`; `+Hyperon Component Map`; `+V1 Engineering Blueprint`; `GAIA Project+Semantic Parsing and Inference Control Plan`; HERMES(GAIA)/MAGUS reference/proposal cards as needed.
3. Distinguish the layers explicitly:
   - **PRIMUS** is a style/reference for neurosymbolic cognitive architecture, not a blueprint Magi owns or clones.
   - **MAGUS** answers *why* the agent acts (motivation, goals, `goal_id`, policy/budget modulation) — in GAIA V1 it should remain configured/stubbed unless the user explicitly changes the plan.
   - **HERMES (GAIA component)** answers *what caused what* (`AttributionTrace`, `CausalLink`, outcome-to-goal credit, later reasoning-about-reasoning trails) — the V1 differentiability spine, but not a mature autonomous RSI engine.
   - The Hyperon/AtomSpace lane is early/useful but V1 smoke must not depend on it — keep it kill-switch/default-off and non-authoritative unless a later gate promotes it.
4. Look for sequencing drift: adapter/command transport can become deeper than the first-turn slice needs — if T7 attribution hasn't landed, recommend letting minimal HERMES(GAIA) attribution lead or merge into T8 rather than adding more transport polish first.
5. Preserve bridge gates: anything touching live bridge/runtime behavior still needs local `Eval > Sims` smoke — GitHub CI alone is not enough.
6. Keep ownership language source-honest: Magi builds MAGUS/HERMES(GAIA) and integrates GAIA; do not claim ownership of PRIMUS, AIRIS, FRAG Elowyn, Ignis, OpenCog, Hyperon, PLN, etc.

Pitfall: do not let a successful command-transport checkpoint become an implicit architecture decision — transport can be correct and still be sequenced ahead of the differentiating cognitive layer. The next checkpoint should state whether the work is advancing the V1 cognitive loop or merely hardening adapter mechanics.

## Cross-session followup routing (orphan topic)

Use when routing decisions/followups from one session into already-existing Hermes sessions instead of starting new workstreams. (This is agent-runtime process content, not GAIA-specific, but it didn't fit the desktop-isolation or fork-reconciliation files, so it's collected here.)

Pattern:
1. **Map before sending.** Search/list candidate sessions, then create a routing manifest recording: followup, chosen session ID/title/link, why it belongs there, message file path, and any followups intentionally bundled or left unsent because no dedicated session exists.
2. **Write passive packets.** Each packet should identify the source artifact, state the followup for that session, and include a hard boundary: do not send external messages, edit files, run implementation/tool actions, or infer approval from this note alone. Ask only for a brief receipt plus the next user-approval gate.
3. **Use tool-disabled resume for passive notes.** Prefer:
   ```bash
   hermes chat --resume <session_id> \
     --query-file <packet.md> \
     --quiet --max-turns 1 \
     --toolsets '' --reasoning none --safe-mode
   ```
   Avoid giving the recipient normal tool access for a passive routing note — otherwise it may load skills, call tools, or hit max-turns before acknowledging.
4. **Do not collide with a live turn.** Before injecting into a session that may be active in Desktop/CLI, check whether the session already has an active turn/lease when possible. If mid-turn, wait for a non-empty assistant final (or a clearly expired idle lease) before resuming it with the routed note.
5. **Repair interrupted receipts narrowly.** If the routed user message landed but the acknowledgment turn was interrupted after a tool call or max-turn cap, send a second no-tools acknowledgment request to the same session — do not resend the full packet unless it failed to land.
6. **Verify against the session store, not just CLI stdout.** Query/read session history for the routed marker and the following assistant receipt. Include inactive/compacted messages in verification: a resumed session can compact/inactivate the routed note after subsequent activity, but the note still landed.
7. **Report receipts and gaps.** Final report should list routed sessions with `@session:<profile>/<id>` links, the followup category, delivered/receipt status, and bundled/no-dedicated-session items.

Pitfalls: `hermes chat --max-turns 1` plus enabled skills/toolsets can cause the recipient to spend its one iteration loading a skill, then summarize from a cap warning instead of giving the intended receipt. Active Desktop turns can keep extending `session_turn_leases` — injecting while the session is still working risks cross-lane confusion; wait for a safe point. Filtering verification to `active=1` can produce a false negative after compaction — for delivery proof, search all messages for the routed marker and separately note whether it is now inactive/compacted. Do not invent a new session for every unmatched followup — if no suitable existing session exists, bundle it into the nearest business/deck/workstream context or leave it in the source followup ledger as unsent/open.
