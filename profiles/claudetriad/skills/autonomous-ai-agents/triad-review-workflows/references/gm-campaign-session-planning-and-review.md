# GM/campaign session planning and review

Consolidated from the tabletop GM-planning triad pattern and the Butterfly Galaxii / Domino's Fall
Session 18 case study. Use whenever planning a tabletop session from Magi Archive source cards, or
running a post-session plan-vs-log review before writing the final review card.

## Session-planning triad pattern

1. **The drafter owns source discovery.** Pass the user's GM-planning prompt through as-is, with
   only mechanical session/workstream metadata added if needed. The drafter reads Magi Archive/
   source cards, assembles any source handles/bundle, and authors the runnable plan. The control
   room should not spend the first minutes doing its own card search/source-handle assembly unless
   explicitly asked.
2. Create only minimal state (checkpoints + `state.json`) before dispatch — state is transport/
   session tracking, not a substantive source brief.
3. Ask for early visibility plus finalizable artifacts in two passes: first a provisional direction/
   plan for user alignment, then a source-bundle/reviewer-ready plan only after the direction is
   acceptable. Require source handles, exact card names, and a runnable GM plan, not a summary.
4. If MCP reads are permission-blocked in print mode, resume the same session with a self-contained
   continuation prompt and a narrow allowlist of read-only MCP tools plus local file reads/writes
   (e.g. `claude -p --resume <session_id> --permission-mode bypassPermissions --allowedTools
   "mcp__...__get_card,...,Read,Write,LS"`) — keep write/update/delete MCP tools **out** of the
   allowlist.
5. Verify artifacts directly (file reads, `wc -l -c`) before telling the user they exist — don't
   rely only on the drafter's self-report.
6. Route a drafter-authored reviewer packet/source bundle to both reviewers for a verdict with
   blockers/required changes, relayed back to the drafter.
7. Codex CLI: `--ask-for-approval` may not be accepted by `codex exec` — prefer
   `codex exec --json --sandbox read-only --skip-git-repo-check -C <workdir> -o <review.md> - <
   <packet.md> > <events.jsonl>` and extract the `thread_id` from the JSONL events for state.
8. If agy/Gemini returns individual quota reached, save the output as evidence and record
   `waived_quota_blocked`/`no_verdict` — never approval.
9. Route meaningful reviewer notes back to the drafter for a resolution and final user-facing plan;
   for `approve_with_notes`, a narrow resolution pass is usually enough.
10. Close state with session/thread IDs, reviewer status, artifact paths, and final checkpoint
    status — mark todos complete only after reading back the final file.

**Session-planning review checks:** source/canon names and GM-only vs. player-facing facts; whether
the plan closes the live knot rather than opening new faction/location load; per-scene faction load
and whether hidden factions stay active; whether crowded-out players get concrete early levers;
whether NPCs frame stakes without solving them; Fate/runnable prep (scene aspects, clocks, attacker
ratings, outcome matrix, compression path, handouts).

**Pitfalls:** a public wiki/browser fetch may show sign-in/403 even when MCP access works — use MCP
as the authoritative source and don't preserve a transient HTTP failure as a durable tool
limitation. A provisional plan can look large and impressive but still not be table-runnable —
reviewer notes asking for concrete clocks, proof packets, fail-forward outcomes, or compression
paths should be routed back before finalizing. Don't let a half-session fallback simply punt closure
to next session if the actual goal was to close tonight — add a 10-15 minute compression path that
still lands required consequences.

## Post-session review: plan-vs-log prep before final review

This is a **review-prep** task, not final-review authoring: compare the session log to the session
plan, surface divergences, ask the user targeted questions, then wait for their rating/insights
before drafting review cards.

**Source order:** the published/current Session N Log (actual-source); the Session N Plan parent
plus all runnable child cards (detail often lives in subcards); the previous session's review/
carry-forward card for the review schema and carried obligations; transcript-hour cards only for
spot checks (don't flood prompts with full transcript text when a curated log exists); if the log
was just published, include the publication/read-back report as provenance but keep it separate
from creative review analysis.

**Reviewer loop:** ask the drafter for a pre-final plan-vs-actual packet, not a final review. Use
the prior review's schema/glyphs where available (e.g. `✅ fired`, `◑ partial/transformed`,
`❌ did not fire`, `⤴ carried/pulled forward`, `⚠️ guardrail changed`). Send it to both reviewers
focused on: missing divergences, leading questions, accidental finalization, unsupported ratings,
name/pronoun regressions, and GM-only leakage. If a lane is quota-exhausted or pre-waived, record
`no_verdict`/waived and proceed with the other lane — don't treat the waived lane as approval. If a
wrapper reports `ERROR` but the body is substantive, treat it as advisory unless a clean confirmation
is obtainable — for a pre-final question packet, advisory notes may still be relayed with a caveat.

**Divergence framing:** distinguish *failure* from *intentional carry-forward* — if the user says a
thread was deliberately left open for a later arc, mark it `⤴ carried by design` or
`◑ transformed-away-from-plan`, not `❌ failure`, even if the plan said "always run to a result" —
but still record it as a plan-vs-actual divergence so the final review can explain the deliberate
sequel hook. When a plan guardrail shifts mid-session (e.g. a constraint expanding into a villain's
confession), ask the user whether that's canonical truth, self-mythologizing, or scope drift to
quarantine before it hardens into review canon. Treat emergent table material (player-built plans,
post-credit scenes, Fate-point awards, unexpected NPC turns) as "what worked" evidence, not just
deviations.

**User question packet before final review:** GM self-rating and one-line reason; whether the
session felt like closure, finale-plus-sequel-hook, or partial closure; how to frame intentionally
open threads; which transformed beats landed better than the plan and which cost something;
spotlight distribution across present PCs/NPC focus characters; canon/name normalizations
(especially ASR-derived spellings); whether post-credit scenes/Fate awards should be logged as
permanent canon/engagement signals; whether tech/process failures should become review action items.

**Output boundary:** end with an explicit note that the review is not final and will only be
written after the user supplies rating/insights — don't write review cards or wiki pages before
that.

## Case study: overloaded carry-forward session (Butterfly Galaxii S18)

Distilled lessons that generalize beyond this one campaign:

- **Treat the prior review's "carried into session N" section as a contract, not a summary.** If it
  says the prior session was a half-run and the episode remains open, unreached beats are
  carry-forward by default, not failures.
- **Ask for an alignment checkpoint before a full plan**: a concise source-read summary, a
  recommended session spine, explicit GM decisions, and pushback on overload — don't run reviewer
  passes until there's a draft or a genuinely contentious decision to review.
- **Preserve the user's latest guardrails verbatim** in the packet (reveal boundaries, name/canon
  rulings, unsettled transcript-derived names). Normalize canonical spellings in the *output*, but
  never rewrite quoted source text.
- **Favor a bounded spine for an overloaded carry-forward session**: recap/opener → return/
  interrupted-leave → briefing + relationship beat → PC reactions → one actionable clue/decision
  fork → optional spotlight → closing hook. Defer full new-location NPC rosters and deep clue lists
  to the next episode unless the user explicitly wants to reach that location this session.
- **When both an entire unspent prior plan and newly generated consequences are queued**, state the
  overload plainly and recommend cuts by session *function*, not by lore importance — e.g. close on
  the crew formally taking the case and reserve the full location/roster for the next episode,
  rather than trying to cram two episodes' worth of content into one.
- **Culture-grounded NPC naming workflow** (generalizes to any setting with distinct in-world
  naming conventions): search the exact culture/species/faction subtree first; read the relevant
  "roots"/naming-convention card plus existing-character lists; check proposed names against
  existing cards and the user's unsettled/session-transcript-derived name list; distinguish personal
  names from earned work-names/titles/callsigns (a work-name used as an example in a roots card is
  not automatically an established NPC unless the user promotes it); if no personal-naming
  convention exists for a culture, say so explicitly and anchor the new name through an attested
  mechanism (adoption into a sourced house, a callsign, another culture's naming system) rather than
  inventing from vibe; record provisional vs. user-selected names clearly and never publish/update
  wiki cards without an exact approval gate.
- **A live intro/opening interruption should get table-runnable text immediately**, pausing the
  broader plan: use an omniscient previously-on / command-channel / station-mission opening frame,
  avoid inventing in-universe date/log conventions the campaign hasn't established, run a final
  forbidden-name scan against any unsettled transcript-derived names before relaying live read-aloud
  text, and end with a hard cut into interactive play.
- **Heavy/sensitive content handling** (e.g. reproductive trauma used as a relationship/injury
  reveal): prefer character-controlled disclosure over clinical discovery; give the supporting
  player an out-of-character heads-up when their PC is expected to carry a support/counselling
  scene; don't use trauma content as shock value — tie it to already-built stakes and give it real
  scene time, or defer it entirely if it can't be the emotional centerpiece this session.
- **Transport/consent pitfall:** a dispatch that's conceptually read-only may still need local
  checkpoint write permission. If a consent-gate timeout blocks the command with explicit no-retry
  language, stop and present plain-text options; after the user explicitly approves a fresh pass,
  rerun as a new attempt and verify the local artifact readback before relaying it.
