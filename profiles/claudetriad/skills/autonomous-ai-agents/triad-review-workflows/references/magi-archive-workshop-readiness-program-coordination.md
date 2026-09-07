# Magi Archive workshop-readiness program coordination

Consolidated from the `magi-archive-polish-pass` workshop-readiness workstream (2026-07) and the
ruling-ledger indexing pattern. Use this whenever a wiki editorial pass turns out to actually be a
deadline-driven public/workshop-readiness program spanning backups, load, code/MCP porting, UI,
content, and workshop-specific cards. For the underlying card-review/exact-edit mechanics, see
`references/hyperon-wiki-pln-mork-card-review-case-studies.md` and
`references/wiki-editorial-packet-templates-and-write-gates.md`.

## Reframe as an umbrella program, not one linear content-polish lane

When a "wiki polish" request expands into public-engagement readiness, stop treating it as one
content lane and split it into a blocking restore gate plus separate implementation-track handoffs:

- **Gate -1: owner/admin backup and restore point.** Wiki card/content backup; server/EC2 snapshot
  or equivalent restore point; deployed app/MCP commit SHAs if available; record backup filenames/
  checksums, snapshot IDs, UTC timestamp, instance identity, and restore path/test. If the active
  profile isn't the admin profile, record the owner-reported completion and don't invent missing
  IDs/SHAs.
- **Track A — stress/load readiness.** Dev can validate the harness only; a production
  controlled-window test is required for real conference confidence, gated on an explicit window +
  stop thresholds. Include realistic workshop-surface traffic (rendered page reads, MCP
  `search/get/list/run_query`), ramp stages, percentiles, errors, server metrics, Cloudflare/cache
  caveats, and abort rules. Treat dev load tests as harness validation, not production capacity —
  say production remains unmeasured until the production test actually runs. Before that test,
  inspect origin `nginx limit_req` and Cloudflare real-IP restoration, or the test measures an
  unknown configuration. Conference NAT matters: many in-room participants can share one
  rate-limit bucket, while livestream viewers arrive from many IPs and add origin load without
  hitting the shared bucket. MCP tool-call load is not human-paced — a participant's agent can issue
  10-50 `search_cards`/`get_card`/`list_children`/`run_query` calls per minute, and unauthenticated
  `/mcp` 401 / `/health` checks don't exercise that path. If Cloudflare returns `DYNAMIC`/`BYPASS`
  and origin sets private/no-cache headers, the CDN may provide no practical load protection even
  though it fronts the domain.
- **Track B — code/MCP update port inventory.** Compare source-wiki changes to the target wiki at
  both app-code and MCP-tooling layers. First handoff should be inventory/classification only
  (`applies | adapt | does-not-apply`), app/MCP lanes split, no source writes/deploys. Flag
  deployed-SHA unknowns rather than guessing — deployed/published status stays `unknown` until an
  owner/wikiadmin or package-registry check proves it. Inventory should classify repository/main/
  branch presence separately from deployed-live status; a local-only dirty security branch is not
  an implemented fix (build follow-up security lanes from clean current main and cherry-pick/
  reapply intended changes, don't deploy a dirty drifted clone). A workshop proposal supplied as
  external context can legitimately reprioritize (not expand scope into) the inventory — promote
  rows affecting participant MCP installation/config, tool discovery in fresh agent clients (Claude
  Code, Cursor, Codex, Gemini/agy, ChatGPT/web), auth/role/OAuth/session continuity/localhost
  fallback, wiki-as-source-of-truth orientation tooling (`get_site_context`), and live
  agent-session reliability/structured MCP output — ahead of lower-priority editorial/query
  conveniences. Classification pitfall: a Hyperon-side defect (e.g. `get_site_context` describing a
  Magi-oriented hierarchy on the Hyperon wiki) is workshop-critical but is **not** a Magi port —
  mark it `does-not-apply` for Hyperon→Magi and route it to Hyperon MCP readiness / a separate
  Track-F/umbrella handoff instead of miscategorizing it.
- **Track C — content/editorial pass.** Long-term goal is every card; the immediate pilot is
  workshop-visible surfaces only. Build editorial guidelines and lessons-learned as living outputs
  while the pass proceeds.
- **Track D — UI/layout/sidebar pass.** For public first impressions include Home/landing and
  sidebar/navigation restructuring, not just color changes; require screenshots/visual review
  before applying, coordinated with the workshop card path.
- **Track E — component documentation.** Scaffold late unless other tracks are stable —
  documentation can easily consume the schedule if started too early.
- **Track F — workshop-specific card set.** A separate, disposable/revisable tree for orientation,
  agenda, guided path, starter prompts, a participant-safe subset, and curated links. Run this
  **first** if capacity is limited — it feeds Track C priorities, Track D layout, and Track A load
  scenarios.

## Handoff packet pattern for each track

Each track handoff should be copy/pasteable into a new session and include: exact handoff doc path
and umbrella spec path; workstream name; goal and owner lane; exact scope and non-goals;
prerequisites and gates; credential/profile constraints; read/write authority; artifacts to
produce; verification evidence; reviewer/user approval gates; and the return-packet format expected
back at the umbrella session. Also produce a `session-start-snippets.md` with one short paste-ready
starter per active track in recommended start order — each starter should tell the new session to
read the handoff doc first, name the workstream, state the key gate, and return its report to the
umbrella session. Update state both when a handoff is issued and again when the user reports it's
running; track readiness belongs in a handoff README/index plus the triad `state.json`.

## Reading results back and synthesizing across tracks

When several bounded track sessions have returned and the umbrella session must identify open
decisions:

1. Read return artifacts, not only session chat — inspect each track's local result directory and
   return packet, plus any reviewer logs.
2. Verify mutation boundaries before synthesis: run/read source repo status if source edits were
   out of scope, and report dirty/drift states honestly, distinguishing pre-existing local drift
   from actual track mutations.
3. Ask the drafter to author the user-facing synthesis from the full packet; the control room stays
   relay-only (package read artifact paths, verification notes, no-overclaim constraints, required
   headings).
4. Synthesize **across** tracks, not just per-track — one workshop risk can appear simultaneously as
   a content/routing finding, a load/capacity finding, and a code/security finding in different
   lanes.
5. Separate `ready_for_review` from `ready_to_publish/run/deploy` — a track can complete its
   inventory/discovery lane while still blocking publication, production load, or implementation.
6. End with a decision order: the smallest set of choices that unlocks parallel follow-up lanes,
   not a dump of every artifact list. A useful default order: (1) canonical home + scope (where does
   the workshop actually live), (2) participant MCP access model, (3) owner/wikiadmin quick reads
   (nginx limit config, deployed app/MCP SHAs), (4) MCP load mitigation choice, (5) reviewer-gap
   handling (substitute/waive/wait/pause), (6) parallel mechanical follow-ups (anonymous public-web
   verification, anchor discovery, clean-machine install dry run, MCP security lane, offline
   fallback packet).

### Workshop-specific lessons worth generalizing

- **The workshop proposal can invert the assumed route.** A generic Magi Archive tour became wrong
  once a real proposal showed the event was actually built around a *different* wiki as the primary
  reference. Prefer a two-surface split when the supporting wiki isn't the canonical workshop
  source: the primary wiki hosts setup/reference/prompts, the secondary wiki hosts a thin bridge
  plus a Home link explaining its role as a worked example. Don't invent anchors on the wiki that
  wasn't actually read — run an anchor-discovery lane on the *correct* wiki before drafting
  source-of-truth cards or starter prompts there.
- **Authenticated MCP reads are not enough for participant routing.** Anonymous/unauthenticated
  browser access can differ (a card readable via MCP returned public 403) — any routed card needs
  unauthenticated HTTPS verification. Avoid routing a hub page whose TOC exposes off-route material,
  even if the individually-excluded children look fine in isolation — the hub's own table of
  contents can leak spoilers/permission-gated/unreviewed content.
- Don't publish operational load findings publicly as-is (hostnames, nginx version, rate-limit
  thresholds, cache posture, mitigation ideas are operationally sensitive); don't claim workshop
  readiness until production and authenticated-MCP risks are tested or explicitly mitigated; don't
  claim quota-blocked reviewer approval; don't invent backup filenames, snapshot IDs, deployed
  SHAs, or token availability when the owner only reported that Gate -1 was "done."

## Integrating user decisions back into active docs

When the user resolves open questions or waives a reviewer mid-program, treat that as a
coordination checkpoint, not just a chat reply:

1. Record the decisions as a new checkpoint packet/state entry with exact wording.
2. Distinguish **active** deliverables (handoff README, `track-*/...plan.md`, dependency tables,
   edit packets, preflight checklists, `state.json`) from **historical/control** artifacts (old
   draft packets, final-report packets, reviewer event logs) — patch only the former; leave the
   latter as-time-written unless the user explicitly asks to rewrite history.
3. Search active docs for stale decision labels and root names (old event-root names, questions
   already resolved but still listed as open blockers, a second-reviewer gate after the user waived
   it, install wording contradicting the actual chosen access path) and patch them so gates stay
   precise — a resolved question becomes a **constraint**, not a blocker, while a still-open
   question stays visible.
4. Re-run a targeted stale-string search after patching, excluding historical/control files from
   interpretation. If participant-facing wiki body drafts are involved, parse **only** the drafted
   card-body fenced blocks for banned participant-facing terms — keep planning-meta mentions
   separate from public-body hygiene (e.g. checking that 11 draft body blocks return zero hits for
   internal project/product names, "allowlist," "safe subset," "participant-safe," "out-of-path").
5. Update `state.json` and the handoff README timestamp **last**, after verification.
6. Pitfalls: don't treat a lane's return-time statement as current truth after another lane has
   since returned — reconcile active docs to the latest umbrella state while leaving historical
   return packets untouched; don't let one resolved question erase a related still-open one (e.g.
   resolving the account-creation question doesn't resolve whether the actual UI dry-run has been
   done); don't treat a waived reviewer as approval — it removes the gate, it doesn't create
   consensus; don't update live wiki cards or create event roots from the control-room profile — the
   apply lane needs explicit user approval and the proper write route.

## Ruling-ledger indexing (filing without ratifying)

When a card is relayed into an active strategy/deck/wiki triad and the ask is to file/mirror it
into the system of record — *without* ratifying it or materializing a new package (e.g. "file the
card in the pitch-deck thread index," "mirror per the system-of-record protocol," "assign the next
CP number," "do not materialize a Design package yet," "everything PENDING [user]"):

1. Treat the source card as a **ruling ledger entry**, not an instruction to ratify — preserve its
   status language verbatim (capture/session recommendations, pending-user, no-triad-claims,
   noncanonical/no-circulate flags, holds, route requests).
2. Find the actual thread index before writing (often a `...+table-of-contents` card, even if the
   source card is already a direct child of the parent).
3. Assign the next checkpoint number from actual local checkpoint filenames under the triad state
   directory, never from memory.
4. Write a local mirror checkpoint before/with the index update, including source card name/ID/URL,
   status, quarantine flags, ratification surface, and explicit non-actions.
5. If the available tooling is read/search-only, route the narrow index write through the
   persistent lead-agent session with a full packet (exact old/new TOC text, safety constraints,
   required verification) rather than hand-editing through unsupported tooling or inventing a write
   API.
6. Use targeted replacement, not a whole-card rewrite: require a pre-write old-line occurrence
   count and a post-write match check.
7. Verify independently via read-only access afterward: read the raw target card, verify
   `linked_by`/`referers` for the new card, and inspect card history for the update act ID.
8. Update live task state: mark the filing/mirror checkpoint complete; add pending tasks for the
   owner's ratification surface and any reviewer/register-lane route not yet actually run.

Always state these caveats explicitly in the result: no Design package/fork created; no deck
artifact altered; nothing ratified or made canonical; adviser variants remain noncanonical/
no-circulate unless the owner explicitly changes that; source-of-truth lineage remains whatever the
governing card says; share offers stay on HOLD until a ratified export exists. A complete filing
report includes: the target index card updated; the source card linked from the index; a
`linked_by`/`referers` confirmation; the history act ID/actor/timestamp; the local checkpoint path;
and a clear list of non-actions and remaining pending gates.
