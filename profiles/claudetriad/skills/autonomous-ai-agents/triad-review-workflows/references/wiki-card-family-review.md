# Wiki card-family review (Hyperon Wiki, Magi Archive / Decko)

How to run a triad review loop over public wiki cards: the per-family loop, source passes, exact-edit
(`old_string`/`new_string`) packets and their machine checks, reviewer catches worth reusing, the
public-draft safety screen, the read-only-first / narrow-write split, write-phase and read-back
pitfalls a reviewer must force, cluster-factory posture for large families, umbrella readiness
programs, and ruling-ledger filing. Read it before opening a wiki card-family triad or reviewing a
wiki edit packet.

Owned elsewhere: source research, Deep Dive/Primer shaping, `+proposal`/Draft conventions,
weekly-summary MCP workflow, anonymous public-route checks, Decko runner env ->
`wiki-source-triangulation` (guidelines + feedback ledger:
`wiki-source-triangulation/references/hyperon-editorial-process.md`); apply
phase, byte/hash checks, cache/sanitizer normalization, Markdown/autolink bugs, resume ->
`wiki-publication-verification`; many-card runs -> `wiki-bulk-apply-safety`; onboarding docs ->
`decko-wiki-operational-onboarding`; AtomSpace mirror go-live -> `hyperon-wiki-atomspace-phase5`;
reviewer CLIs -> `persistent-agent-triad/references/reviewer-transport.md` and
`persistent-agent-triad/references/claude-print-mode-recovery.md`.

## Approval shape for wiki work (binding)

- Public wiki writes need **one plain go-ahead from the user per card family** (any affirmative reply,
  or a request that already asked for the cards to be written). Local drafts, exact-edit packets,
  source passes, reviewer rounds and read-only verification never wait on the user.
- Ask once, as one plain yes/no with a recommendation, bundling the family's edits (cosmetic
  cross-links and Primer/Deep Dive navigation fixes ride along). Ask separately only for genuine
  editorial choices, a destructive action (delete/retype/tag mutation, trash-not-purge by default),
  production/admin work, or a new audience.
- Reviewer `changes_required` is controlling until Claude resolves it (no user stop); a missing or
  empty reviewer lane is `no_verdict`, never approval; a lane waived by the user is `waived/no_verdict`,
  it removes the gate but creates no consensus.
- A runtime consent block with no-retry language is authoritative: stop, report the exact gated
  action, don't reroute through another tool, and let the user's next message start a fresh attempt.
- Never promote `human_reviewed` / `human_approved` / Published status, or answer a public
  `+discussion` thread, unless the user says so.

## Card-family loop shape

- One card family at a time: source discovery -> Claude draft -> Codex/Gemini review -> resolution ->
  exact-edit packet -> the user's go-ahead for the family's public write -> write -> read-back
  verification. Don't open the next family until this one is closed or explicitly held.
- Scope: substantive public `Draft`/`Published` cards and their children (Deep Dive, Primer,
  Tutorial, Applications, Implementation Family, Ecosystem, Status and Resources, Publication Map).
  Index/navigation cards are context; once human authorship is verified they get cosmetic link fixes
  only, not substantive rewrites.
- Self-contained family packet: target card name/type/ID; current raw and rendered content; child/
  subcard list; existing sidecars (`+AI`, `+proposal`, `+base`, `+provenance`, `+last_verified`);
  related public source cards and local repo files needed to check claims; prior editorial log
  entries; exact reviewer questions (broken links, dead anchors, unsupported claims, maturity label,
  public/private boundary); a note that the public write waits for the user's go-ahead. Save every
  packet/result under the workstream checkpoint directory so the loop survives compaction.
- Between families, route reusable lessons into the class-level Editorial Guidelines (human-readable,
  checklist-shaped for AI reviewers) and put per-card findings in the child feedback ledger, not the
  main guidelines. See
  `wiki-source-triangulation/references/hyperon-editorial-process.md`.
- Standard Draft/Published bodies use the titled discussion inclusion
  `{{+discussion|titled;title:Discussion}}` (encoded in `Draft+*type+*default` and
  `Published+*type+*default`); don't regress new cards to bare `{{+discussion}}`.
- When a reviewer returns `changes_required`, verify its load-bearing claims directly (MCP/file/git)
  before updating state, then send a resolution packet to Claude. Require a `TRIAD_RESOLUTION` that
  explicitly upgrades/downgrades each issue before moving to exact edits. A concrete
  `changes_required` on editorial precision controls even when the other reviewer approves; never
  average verdicts.
- Reviewer and child-session output are analyst reports, not evidence: spot-check decisive claims
  (including path confusion) and record what was independently verified.

## Source pass before settling an outline

- Don't merely soften disputed claims: investigate them against wiki source cards and local repos,
  then label maturity: Operational/verified, Adjacent/partially verified, Design-stage/proposal,
  Historical, Paused, Unverified (planning talk without a plan and "not found in checked sources" are
  distinct from proposals). Avoid "under development" without current concrete evidence; a design
  note or chat question is not enough.
- Don't settle a Primer/Tutorial/on-ramp outline from agent synthesis alone. If the user says a pass
  still feels like "the same material", **pause writes** and run a genuine new source pass, not a
  cleanup pass.
- Source-pass order: read current card state first (Primer, Deep Dive parent + children, Index,
  discussion cards; check which child a comment actually lives on, since comments may predate a
  Primer/Deep Dive split); preserve user/reviewer notes verbatim; then public repo examples/tutorial
  dirs -> RawData cards with tutorial/example terms -> publication introductions/abstracts ->
  study-group/transcript expert explanations -> legacy wiki/tutorial surfaces (imported RawData
  first, live-fetch only if in scope) -> prior local ingestion findings.
- Map every useful snippet to an **approved** destination bucket: Primer (intuitive, no formal
  notation), Deep Dive (rules, formulas, syntax, implementation caveats), Status/Resources (brittle
  specifics with last-verified framing, or omit), Publication card (paper-specific claims),
  History, exclude, deferred. Reviewers correctly reject invented buckets.
- Split public content from engineering backlog: sign-in UX bugs, playground/runtime gaps, demo
  candidates and chat-only performance heuristics are backlog items, not Primer/Deep Dive prose.
- Broken tutorial/example links are source-discovery problems, not just link cleanup: search current
  repos and archived surfaces for the intended example, HTTP-verify replacements, and decide whether
  the recovered example belongs in Primer, Deep Dive, or both with different framing.
- Recheck stale "wiki gap" claims: if a source card now exists, name the specific remaining gap
  (implementation source not located, synthesis pending).
- Repo/card/transcript triangulation mechanics: `wiki-source-triangulation`. Review wording traps:
  encode the user's relationship corrections ("X-like traces, not direct X traces") immediately and
  require downstream agents to use them; older proposal cards describing superseded integration are
  history, not controlling wording; translate internal milestone labels into features.

## Playground / runtime "run it now" claims

- Source validity is not runtime validity. A checked-in example with expected outputs justifies
  explanatory prose, not "run this command" or "try it in the playground".
- Smoke-test the real reader path: playground health endpoint + trivial expression, then the exact
  import prologue, then the exact candidate example; run any local CLI instruction exactly as
  written (not an equivalent-looking command). Preserve smoke-test output and projected post-patch
  HTML under the checkpoint and point reviewers at them.
- Ask reviewers to verify code snippet, expected output, run instruction and playground claim as four
  separate truths; a broken run instruction is `changes_required` even if the concept is sound.
- If runtime fails, split the work: the card states only what is verified (template: "Full source is
  public; the values shown are the repository's checked-in expected results. The current wiki
  playground does not yet bundle the library/import support needed to run this example as-is."), and
  a separate infrastructure task records the exact blocker, enablement paths (bundle/cache the
  library, preload a module, curated server-side preset) and acceptance tests (trivial smoke still
  works, example returns expected values within limits, sandbox stays network-disabled).
- Don't over-diagnose: an import prologue returning an error proves that path fails, not the
  engine/API/security root cause. Likewise, a card documenting a runtime gotcha isn't disproven by a
  local smoke test that doesn't reproduce it; say "the card documents the gotcha and the safer
  pattern".

## Reviewer catches worth reusing

- **Formula paraphrases must imply the same arithmetic.** (PLN Modus Ponens confidence is
  `Ps * PQs * Pc * PQc`, not "both premise confidences".)
- **No brittle formal claims in beginner cards.** Prefer "STVs can be interpreted through a Beta
  distribution over event frequencies" over "strength is the mode of a Beta distribution"; don't
  smuggle statistical assumptions ("independent observations") into paraphrase ("evidential
  support"). Treat math bullets as skeletons unless the implementation uses that formula directly.
- **Remove brittle current-status specifics rather than relocating them unverified** (rule counts,
  commit SHAs, evergreen HEAD SHAs, crate/member counts). Don't replace a stale SHA with another
  brittle SHA.
- **`+last_verified` moves only after a fresh status-verification pass**, never for wording, link
  casing or brittle-text deletion.
- **Claim exactly what was checked.** Don't write "per project README" if the README wasn't read; a
  Cargo.toml member check is not a build-success claim; "compiles on nightly" becomes a toolchain
  requirement unless compiled.
- **Source-scoped absence wording**: "not found as integrated runtime features in this review", not
  "not yet evidenced in committed code". Don't swap stale prose for present-tense "supports/can
  delegate" without current implementation evidence. Description cards attract overclaims
  (promotional speedup ranges, sector-deployment examples) - check them too.
- **Case-sensitive URLs**: verify both GitHub blob and raw URLs (`toothbrush.metta` 404 vs
  `Toothbrush.metta` 200); patch only the minimal href/label.
- **HTTP 200 is not semantic sufficiency.** It closes "does not lead to any page"; if the label
  promises an explanation, read the target before closing the comment.
- **Content-side resolution is not comment closure.** A card edit can resolve the substance behind a
  `+discussion` comment while the thread remains open; say "content-side resolution" in packets and
  user-facing notes, keep the comment summary as a local note, and don't edit `+discussion` unless
  the user okays the reply text.
- **Reviewer-forced readback is blocking.** Before claiming a prior update resolved an external
  comment, re-read the live card and verify the exact additions; local apply reports are not enough.
- **Links and anchors**: Primer/Tutorial/on-ramp links must target real non-virtual cards (the
  in-family Primer, not a virtual top-level one); every `href="#fragment"` needs a matching `id`;
  after a rename/move, grep the family for stale cross-links (e.g. `X Full+Status and Resources` ->
  `X Deep Dive+Status and Resources`) and malformed nested file-line anchors.
- **Stale-string inventory across the family** for counts and names that changed (e.g. a new crate
  turning an 8-member workspace into 9).
- **Don't call a toolchain a pipeline.** If ingestion/edit generation is human/agent-initiated,
  it is an editorial workflow; the stronger public claim is usually the governance layer (proposal
  workbench, provenance/base stamping, review queue, merge audit).

## Exact-edit packet preparation

Once review converges and the user (or the family decision set) is settled, convert decisions into an
exact-edit packet before any write. The packet is its own reviewable artifact.

1. **Read-only readiness pass first** (especially when targets mix `Published` roots, included
   `RichText` subcards and description/default subcards): full raw bodies of every card likely to
   change; rendered checks for raw-HTML that may not survive (nested anchors, stripped IDs, Decko
   inclusions); family-wide stale-string inventory; current-source checks only for facts you will
   actually claim; routing map by card type; explicit defaults for routing, citation inclusion and
   optional/deferred edits.
2. **Drafter stays read-only**: route accepted decisions with current raw snippets and reviewer
   constraints; require exact `old_string`/`new_string` pairs plus a verification plan.
3. **Split broad requests by surface** (root structural rewrite / tags + small formal edits /
   guidelines doc) instead of retrying a prompt that times out; recombine parsed edits into one
   review packet if independent and clean on preflight.
4. **Parse to machine-checkable JSON.** Parse only the `edits:` block and restrict IDs to the expected
   edit-family prefix (reviewer-question entries like `RQ-B1-1` look like edits). Every parsed edit
   needs card name, card ID, old_string, new_string.
5. **Preflight before reviewer dispatch and again before write**: fetch live raw content; each
   `old_string` must match its card exactly once (abort on 0 or >1); apply edits in packet order to a
   projected in-memory body; scan the projection for forbidden/overclaim/stale phrases.
6. **Preserve raw encoding.** Smart quotes, `&ldquo;`/`&rsquo;`, UTF-8 arrows/em dashes, `U+00A0`
   non-breaking spaces and Decko inclusion syntax make a reviewed `old_string` miss while looking
   identical (straight vs curly quotes around a word; two spaces vs NBSP). Fix that specific
   `old_string` from a raw fetch; never broaden the match.
7. **Send reviewers the parsed JSON plus scan evidence**, not only Claude's prose. Split focus: one
   reviewer on old_string uniqueness, math correctness, public wording safety, HTML escaping,
   ready-to-apply status; the other on omissions/coverage, clarity, stale/harmful claims, ordering,
   and whether the pending decisions are sufficient.
8. **Reviewer fix loop**: apply wording fixes to the parsed JSON (not the wiki), re-run old_string
   preflight (old strings unchanged unless the reviewer asked), re-run the projected dry-run, and log
   the fix so the applied packet differs traceably from the first draft. If a resolution changes one
   sensitive edit, a narrow single-edit follow-up review is enough; don't reopen the whole packet.
   `approve_with_notes` is apply-ready only when notes are non-blocking; fold cheap safety fixes in.
9. **Content-safe normalizations**: dated review phrasing ("source reviewed <date>") instead of
   "current HEAD" for implementation-specific links; verification text matching the actual card
   name; proper escaping (`&lt;ExampleFile&gt;`, `&amp;&amp;`); no "locally reproduced" unless it was.
10. **Routing**: for ambiguous `RichText`/`Published` targets pick by precedent (direct
    `update_card` where precedent exists, otherwise conservative `+proposal`) and state the choice;
    ask the user only if no precedent exists (proposal-child format: `wiki-source-triangulation`).
11. **Presenting to the user**: keep the full packet in a local checkpoint; show a compact plain-text
    choice line only for real questions (`Q6=A/B, Q7=A/B`, recommendation on each, visible text since
    pickers can be invisible); re-screen the note for overclaims ("comment resolved").

## Public-draft safety screen

Run on the projected card body before presenting final snippets and again on the staged payload.

- **Hard markers (block)**: local/server paths (`C:\Users`, `E:/`, `AppData`, `/home/<user>`,
  `/mnt/...`), DB filenames, backend/app dir names, helper script or prompt filenames, internal
  checkpoint/log paths, secret-bearing forms (`Bearer `, `Authorization:`, `Set-Cookie`,
  `access_token`, `refresh_token`, `PRIVATE KEY`), private repo names (use capability-category labels),
  credential card names, internal branch names.
- **Soft markers (inspect context)**: "token", "secret", "password", "key" (may be in-fiction or
  third-party), and `production`, `deployed`, `live`, `powers <domain>` (allowed only when a liveness
  check actually ran).
- **Public-prose rules**: no clickable `RawData` links or RawData citations (Mattermost etc.) in
  Draft/Published prose - link a public publication/source card or name the source in plain prose;
  replace internal pipeline phrases (`RawData`, `raw-source archive`, `synthesis cards`,
  `reader-facing publication cards`) with public wording (`source materials`, `working drafts`,
  `recent related literature`, `publication-card synthesis pending`); rephrase backend provenance at
  a high level ("per-speaker tracks recovered by session ID; server paths intentionally omitted").
- **Evidence rules**: README prose is context, not citable fact (use source lines, manifests, LICENSE,
  commit SHAs, live card text); a missing README means "unverified", not "absent"; a spec proves a
  spec, not an implementation; read existing card content verbatim before proposing edits; fix
  impossible/future dates; verify external URLs immediately before the write; unpublished papers or
  demos need the user's explicit decision.
- **Excluded targets**: confirm no excluded card (reference/index cards, standalone entries, surfaces
  the user fenced off) is touched.
- **Scope discipline**: if broad sanitization is out of scope, record residual provenance phrases as
  deferred rather than touching every one.
- After a reviewer blocks a payload: regenerate from the patched builder, rerun the validator, grep
  the staged payload for hard markers, rerun the dry-run, then publish.
- Transcript-derived cards: audit names against canonical reference cards first, keep old spellings
  only in a "Name audit" section, flag ambiguous artifacts instead of resolving them
  (`campaign-session-archive-logs`).

## Read-only first, then a narrow write packet

1. **Read-only/draft phase**: dispatch the drafter with read-only tools and profile; ask for exact
   card bodies plus an exact TOC-patch proposal. No broad writer authority or bypass-permissions mode
   just to do reconnaissance.
2. **Independent verification**: read back the local packet/bodies, check protected-card
   guardrails and required sections, spot-check load-bearing claims against primary sources.
3. **Narrow write packet**: named target cards, exact type, exact body, exact TOC insertion, no
   restructuring, allowed commands and forbidden scopes, cleanup rule, required report fields. If the
   original request already asked for the cards to be written, that is the go-ahead; otherwise ask
   the user once for the family. The user approves a concrete body and TOC delta, not an open-ended writer
   session.
4. **Stop lines**: if the handoff says "report before Task C", the write packet carries "do not touch
   <later task>" and the report verifies the later target is still absent/untouched.
5. **Claude-led publishing**: Claude runs the side-effecting commands from the narrow packet; Hermes
   relays and then independently verifies with read-only tools, reporting mechanical evidence only.
   Minimal skeleton:

```text
You are Claude Code acting as publisher. Hermes is only relaying.
The user okayed these side effects: <cards> on <wiki>, from these exact local files: ...
Allowed: <staging dir create>, <copy listed files>, <runner/MCP write>, cleanup after success.
Forbidden: repo edits, commits, deletes outside staging, any card not listed.
Final report: success/failure, exact runner output, cleanup status, verification, blockers.
```

6. **Quiet or interrupted runs**: print-mode CLIs may emit nothing until exit while writes are already
   happening; `error_max_turns` is neither success nor failure. Poll process state and read-only-check
   target cards (`updated_at`, expected headings/markers, staging presence) before deciding; after an
   app/backend interruption check live state before rerunning to avoid duplicate writes, then resume
   with a narrow finish packet rather than redoing the audit.
7. **Addenda after publication** (e.g. the user's verbal review): keep the structure, add a clearly
   marked addendum section/subcard through the same flow.

Post-write: cards read back with expected type/status; TOC has only the intended additions; protected
cards retain their pinned body bytes, types, access rules and intended status; later-task card absent;
lanes not run before a stop point are `no_verdict`. Classify `updated_at` movement separately: a Decko
restamp is not by itself a content change or a blocker for an authorized reversible local edit.

## Write-phase and read-back pitfalls a reviewer must force

Generic apply/readback mechanics live in `wiki-publication-verification`; these are the review-side
lessons that recurred.

- **Raw and rendered are separate evidence.** Raw MCP reads prove required additions present /
  forbidden phrases absent; rendered DOM checks prove headings, code blocks, discussion inclusions and
  link labels display. An apply script's self-report is neither. For participant-facing routes add an
  anonymous public check (`wiki-source-triangulation`); authenticated reads can succeed where the
  public route 403s.
- **Decko strips authored attributes.** In-page `<h2 id=...>` anchors for an "On this page" list did
  not survive storage. Fall back to durable subcard links for sections that are real child cards;
  use heading anchors only after readback proves the IDs persist. This is a fallback, not abandoning
  the restructure.
- **Literal-safe write paths for math.** A double-quoted Ruby heredoc (`<<~HTML`) ate LaTeX
  backslashes (`[llbracket`, `where (X)`). Use a single-quoted heredoc (`<<~'HTML'`) or file-based
  body, then search for representative commands (`\llbracket`, `\mathbf`, `\(`) and likely mangled
  forms before closing.
- **Read-only chat toolsets can be bridged** by a local script using the installed MCP library's
  authenticated `update_card` (one card at a time, backup + readback, credentials never printed).
- **Idempotent, shape-tolerant apply scripts**: normalize response shapes (a `type` that is sometimes
  a string, sometimes a hash) before writing so a rerun continues from live state; fix a post-write
  regression with a small bounded script, not a rerun of the large multi-card apply.
- **Sibling timestamps are observations, not preservation gates.** Compare protected sibling body hashes,
  types, access rules and status with their baselines, then inspect recorded field changes in the bounded
  write window. Decko callbacks can restamp `updated_at` without a content action. Label reference-reindex
  causation as inferred unless traced, and distinguish zero additional recorded content actions from
  proven byte-preservation of every restamped card; only baselined bodies support the latter claim.
  Apply/readback mechanics: `wiki-publication-verification`.
- **Closeout target-identity audit.** Don't relay Claude's closeout just because implementation and
  verification are green: compare every card identity in the prose against verifier evidence (full
  compound path vs empty part card sharing the short label vs out-of-scope `+AI`/proposal child; ID,
  latest act, role). If a full compound target was collapsed into an empty part-card ID, send Claude a
  tiny correction packet naming the overclaim and verified facts, save the revision as a superseding
  checkpoint, and relay only once it no longer overclaims. Template: "The verified relationship count
  is for the full compound path `<path>`. Part card `<label>` / `<id>` remained an untouched empty
  bystander. Any referer consolidation is a separate graph-change packet." (Compound-target details:
  `wiki-publication-verification`.)
- **Say what a gate closed and what it didn't**: a local PASS plus local commit closes traceability,
  not the live reader path (deploy sequencing: `code-only-production-deploy-handoffs`).
- Write state notes with a file tool or Python, not shell `echo`/heredoc containing backticks/`$()`.

## Cluster-factory posture for large families

Use when a finalization pass moves many card families and classic packet overhead threatens the
schedule.

- **Escalation is artifact-scoped.** A classic/full-audit loop triggered by an apply runner,
  transport defect or approval question covers only that artifact and expires once it is verified or
  split off; the family lifecycle stays lean. If a reusable runner/tool needs more than two blocker
  rounds, move it to a tooling lane and return the content cluster to lean mode once the tool works.
- Workflow: one read-only global inventory/triage pass; collapse the worklist into card-family
  clusters (subcards travel with parents); risk tiers A = metadata/link hygiene, B = standard content,
  C = foundational/highly cross-linked; one owner/writer lease per cluster, scouts and reviewers
  read-only, no overlapping writes; reusable scanners (link-target validity, retired destinations,
  orphan/source-map checks, type/status drift, RawData/public-visibility risk, label-vs-target drift);
  one standard cluster dossier (inventory, source handles, scanner output, proposed edits, open
  decisions, exact apply/readback plan).
- Reviewer budget: one round by default, two maximum; a third round means split scope or move the
  mechanism to tooling.
- Promote only reusable lessons to Editorial Guidelines; per-cluster status is a compact
  ledger/worklist row, not a transcript-style packet. The user asks are one page and only for external
  writes or real product/editorial decisions.
- Throughput after setup: roughly 8-12 tier-A, 3-4 tier-B, ~1 tier-C cluster per week; re-estimate
  from a 5-10 cluster pilot.
- Escalate back to the classic detailed loop for production/admin work, destructive operations, novel
  workflow/tooling changes, unreadable source handles, repeated reviewer complaints about missing
  context, the user asking Hermes to assemble sources, or source-heavy editorial drift not yet collapsed
  into a lockable decision ledger.

### Broad read-only cleanup inventory (Gate-0 style)

- Posture: unknown visibility is private until proven; no mutation of cards, tags, types, assets,
  routes or admin settings; family-specific rubrics (don't apply public-wiki rules blindly to a
  mixed public/GM/business/admin archive); overlap with an active publication lane is observation
  only, routed back to that lane.
- Concrete visibility states: `anonymous-reachable`, `intentionally-public`, `authenticated/internal`,
  `GM/private/spoiler`, `operator/admin`, `archive/retention`, `unclassified-private`.
- Discovery: topology before prose (`get_types`, per-type `run_query` totals, `list_children` true
  total vs returned); never conclude the tag model is absent from `get_tags` alone; sample per family;
  detection-only searches (generated titles, `Unknown User`, TODO/TBD, RawData, render errors,
  malformed links); anonymous checks small and sequential.
- Artifacts: inventory + JSON counts, family rubric, priority worklist, 3-5 pilots, next-handoff
  lanes, return packet; then an adversarial review on scope, privacy, lane overlap, rubric and pilot
  order (`changes_required` routes to Claude).
- Reviewer-learned gates: nav/home-overlap stays observation-only unless delegated; exclude business,
  campaign/GM, admin and archive/IP families from "low-risk" batches; split public capability docs
  from operator runbooks; structured/tag/media data is schema work, not prose cleanup; say
  `write_possible_later`, not implied writes.
- Later exact-edit lanes: fresh raw read, uniqueness proof, backup/readback plan, batches of 10-25,
  the user's go-ahead for the batch's public write; retype/delete/tag mutation flag-only until the user says
  yes (trash, not purge). Anonymous-route status proves behavior, not intended publication status.

## Umbrella readiness programs and track handoffs

When a "wiki polish" request becomes deadline-driven public/workshop readiness, stop running it as
one content lane. The current session becomes the umbrella owner of spec, state and decisions, and
issues bounded track handoffs; it does not quietly start privileged/admin/load-test work.

- **Backup and restore point first**, before substantive production-facing work: wiki content backup,
  server snapshot or equivalent, deployed app/MCP SHAs if available. Privileged backup commands go
  through the owner/admin profile. If the user reports it done without IDs, record owner-closed and
  keep filenames/snapshot IDs/SHAs as optional follow-up; never invent them.
- Typical tracks: **A load** (dev validates the harness only; a production window with stop
  thresholds and abort authority is the user's call; harness safeguards and reviewer questions: `load-harness-review.md`); **B code/MCP port inventory** (`applies | adapt |
  does-not-apply`, repo presence separate from deployed status, which stays `unknown` until an owner
  check; a local dirty branch is not a fix); **C content** (event-visible surfaces first); **D UI/
  sidebar** (screenshots first); **E component docs** (late); **F event card set** (first if capacity
  is short; it feeds C, D, A).
- An external proposal may **reprioritize** an inventory (participant MCP install, tool discovery,
  auth/session continuity, site orientation) but not expand its authority; a Hyperon-side defect is
  `does-not-apply` as a Hyperon->Magi port even when workshop-critical - route it to its own lane.
- **Each handoff** is copy/pasteable: spec paths, workstream, goal/owner lane, scope and non-goals,
  prerequisites, credential/profile constraints, read/write authority, artifacts, verification,
  reviewer gates, return-packet format; plus `session-start-snippets.md` with one starter per track
  in start order. Record readiness in a handoff README and `state.json` when issued and when running.
- If the user wants to run tracks manually in visible Hermes sessions, don't use `delegate_task` or hidden
  workers; give paste-ready starters plus an index and mark any accidental delegate output
  non-authoritative scratch.
- **Reading results back**: read each track's return artifacts and reviewer logs, not only chat;
  check mutation boundaries (repo status, pre-existing drift vs track mutations); have Claude author
  the user-facing synthesis from the full packet (Hermes relays paths and verification notes);
  synthesize **across** tracks (one risk can surface as routing, load and security findings in
  different lanes); keep `ready_for_review` separate from `ready_to_publish/run/deploy`; end with the
  smallest decision order that unlocks parallel lanes (e.g. canonical home/scope -> participant
  access model -> owner quick reads -> load mitigation -> reviewer-gap handling -> mechanical
  follow-ups).
- Event lessons: a real proposal can invert the assumed route (the event may live on another wiki;
  put setup/prompts there and a thin bridge on the secondary); run anchor discovery on the wiki you
  will cite; a hub whose TOC exposes gated material leaks even if its children look fine; operational
  load findings are not public content; don't claim readiness until production and authenticated-MCP
  risks are tested or mitigated.

## Integrating user decisions back into active docs

1. Record the decisions as a new checkpoint/state entry with exact wording.
2. Patch only **active** deliverables (handoff README, track plans, dependency tables, edit packets,
   preflight checklists, open-question ledgers, `state.json`); leave **historical/control** artifacts
   (old drafts, final-report packets, reviewer logs) as written unless the user asks.
3. Search active docs for stale decision labels and root names (resolved questions still listed as
   blockers, a second-reviewer gate after a waiver, install wording contradicting the chosen access
   path). A resolved question becomes a **constraint**; a still-open one stays visible; one resolved
   question must not erase a related open one (account creation decided != UI dry run done).
4. Re-run the stale-string search excluding historical files. For participant-facing drafts, parse
   **only** the card-body fenced blocks for banned public terms (internal project names, "allowlist",
   "safe subset", "participant-safe", "out-of-path"), keeping planning-meta mentions separate.
5. Update `state.json` and the README timestamp **last**, after verification.
6. Don't treat one lane's return-time statement as current after another lane has returned. If a slot
   or agenda change shrinks scope, keep the full route as the master asset and define modular live
   cuts before writes. Don't write live cards or create event roots from the control-room profile; the
   apply lane uses the proper write route after the user's go-ahead.

## Filing to a ruling ledger without ratifying

When a card relayed into an active strategy/deck/wiki triad must be filed or mirrored into the system
of record ("file it in the thread index", "assign the next CP", "don't materialize a Design package",
"everything PENDING the user"):

1. Treat it as a ruling-ledger entry, not an instruction to ratify; preserve its status language
   verbatim (recommendations, pending-owner, noncanonical/no-circulate flags, holds, route requests).
2. Find the real thread index (often a `...+table-of-contents` card) before writing.
3. Take the next checkpoint number from actual local checkpoint filenames, never memory.
4. Write a local mirror checkpoint with source card name/ID/URL, status, quarantine flags,
   ratification surface and explicit non-actions.
5. If available tooling is read-only, route the narrow index write through the lead-agent session
   with exact old/new TOC text, constraints and required verification; don't invent a write API.
6. Targeted replacement, not whole-card rewrite: pre-write old-line count, post-write match check.
7. Verify read-only afterwards: raw target card, `linked_by`/`referers` for the new card, card history
   act ID/actor/timestamp.
8. Update task state: filing checkpoint complete; pending tasks for the owner's ratification surface
   and any reviewer lane not yet run.

Report the non-actions: no Design package/fork, no deck altered, nothing ratified or canonical,
noncanonical variants and share holds unchanged.

## Packet skeletons and state layout

```text
<triad-root>/
  state.json                 # checkpoint_counter, current_status, per-checkpoint packets/outputs/verdicts/next_step
  checkpoints/NNN_<kind>_packet.md
  logs/NNN_<lane>_<kind>.result.md   # plus raw stdout/stderr per lane
```

```markdown
# TRIAD PACKET NNN - <title>            (drafter; read-only / draft-authoring, no external writes)
Context: prior packet/result paths; source artifacts; the user's decisions; open reviewer comments.
Output headed exactly `TRIAD_PACKET_NNN_<KIND>`: status; <task sections>; source_notes;
privacy_and_scope_screen; reviewer_focus. Public snippets separate from internal provenance.

# TRIAD REVIEW PACKET NNN - Review <artifact>   (read-only adversarial review)
Artifact: logs/NNN_claude_result.md (+ parsed edits JSON and preflight/scan evidence).
Known: the user's decisions; prohibited claims; required maturity labels; excluded targets.
Output headed `TRIAD_PACKET_NNN_<LANE>_REVIEW`: verdict (approve | approve_with_notes |
changes_required); blocking_fixes; per-draft review; safe_revised_snippets; presentation_to_user.

# TRIAD RESOLUTION PACKET NNN - Apply reviewer fixes
Reviews + verdicts (Codex <v> | Gemini <v or no_verdict>); controlling fixes 1..n.
Output headed `TRIAD_PACKET_NNN_FINAL_DRAFTS`: final snippets only, no invention beyond the fixes.
```
