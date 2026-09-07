# Deck/pitch drafting and convergence gates

Consolidated from the Magi investor-deck triad workstream (checkpoints 049-CP162 and the
read-aloud/narration convergence arc). Use whenever a triad is drafting, revising, or converging an
investor/strategy deck. For founder-voice calibration and cross-option comparison technique, see
`references/creative-strategy-voice-calibration-and-decision-comparison.md`. For read-only extraction/
hashing/financial-model gating specifics, see `references/commercial-documents-triad-drafting-patterns.md`.

## Minimal packet contents for a deck-strategy triad

- Workstream name and mode (usually read-only strategy/drafting analysis until approval).
- Governing brief/card links and any locked lines/constraints.
- Attachment paths and extracted text paths for PPTX/PDF/deck assets.
- Transcript excerpts or meeting notes explaining team disagreements.
- Current conversation decisions and unresolved user concerns.
- Explicit forbidden drifts (e.g. distribution-platform prominence, overclaiming live tech,
  unsupported stats).
- Required output schema: `TRIAD_CHECKPOINT` → `TRIAD_REVIEW` → `TRIAD_RESOLUTION` if reviewers
  require changes.

Reviewer prompts that worked: does the problem framing ring true for industry insiders or is it too
abstract; is TAM/market logic credible without slipping into a forbidden thesis; does the
enterprise-value/franchise chain support a venture-scale case or stay too niche; flag unsupported
stats, apples-to-oranges comparisons, unverified current-state claims; and always ask for cleaner
alternate formulations plus exact claims to cut/soften. If reviewers return `changes_required`,
send both reviews back to the drafter and require a `TRIAD_RESOLUTION` with `consensus_summary`,
the revised artifact section, market-logic/franchise-logic notes, `claims_to_cut_or_soften`,
`spine_changes`, and `open_questions_for_user`. For source-sensitive claims, run a separate narrow
verifier pass (quote-vs-source mismatches, transcript delivery inversions, workbook/value
provenance, missing artifact paths, normalized cohort/axis requirements, residual gates from
earlier checkpoints) before calling a direction settled — route any `changes_required` from that
pass back to the drafter with an explicit statement of which gates are new/reopened vs. still safe
to move vs. held.

## Drift control: reviewer fixes must not re-architect locked structure

**A revision that resolves line-level reviewer comments is not acceptable if it changes locked
slide titles, slide jobs, slide count, or A/B constant/fork boundaries.** In one deck-tail pass, a
revision fixed several comments but silently re-architected the locked tail (Market became Why Now,
Capital Ladder became Capital Efficiency, a numeric ask became non-numeric, fork-slide titles
drifted from the requested structure) — the control room correctly rejected it, wrote a strict
correction packet that inlined the last valid draft so the drafter didn't need file tools, and
asked only for the targeted fixes.

Pattern: before routing a revision, list the locked headings/order and the allowed changes; tell
the drafter explicitly to start from the last structurally valid draft and apply reviewer fixes
*only*. After a revision, machine-check: slide counts; exact headings/order; shared-tail purity/
A-B constant boundaries; required replacement phrases; absence of forbidden face-level claims.
Treat exact forbidden-phrase hits in guardrail/change-log notes differently from hits in face copy
or talk track. If a child session tries to use tools in a one-turn/no-tools drafting call, rerun
with the source draft inlined instead of raising max-turns blindly. Send a narrow closure-review
packet after any blocking issue is resolved — don't mark user-ready until the reviewer that blocked
either approves or reports no remaining blockers. Effective correction-packet language: "v2 is
void. It re-architected locked slides. Start from v1 and apply the reviewer fixes below ONLY. Do
not re-architect the deck," followed by exact headings and exact substitutions.

## After-assembly design gates

Once a full deck has passed source/Codex/Gemini review and is moving through a design pass toward
a generated artifact: full assembly before further micro-feedback is valid once the user needs to
see the whole deck together — stop isolated slot-by-slot loops unless there's a hard blocker. After
a design `approve_with_notes`, separate visual-implementation notes from strategy changes; don't
rerun the content reviewers for visual-only notes unless a factual/strategic claim actually
changed. If the user gives a governing correction *after* design approval, record it as a new
checkpoint and route it through the drafter before materialization — don't silently fold it into
control-room-authored prose. Subtitle/voice choices may be explicitly provisional — if the user
wants to generate the deck now and reconsider during a manual pass, remove the pre-build voice-pass
gate and label the artifact provisional. A generated deck still needs pasteback capture, read-only
pull/verification where possible, and a visual/source audit before it's safe for a full manual
review pass.

## Financial-model read-only triad gates

When a deck workstream receives a new `.xlsx` model and asks whether numbers/graph bands are ready
for slide copy: the control room may do read-only extraction and hashing, but the drafter decides
whether the result is reviewer-ready or needs user decisions first — if it returns
`needs_lake_decision`, stop the loop and present that decision packet rather than routing a
reviewer just to keep the machine moving. A workbook can contain multiple live bases (e.g. an
additive allocation/front-summary layer plus a preserved legacy cash-flow/tranche engine) —
reviewer packets should ask explicitly whether tabs tie across *bases*, not just whether each tab is
internally consistent. A deck-facing finance line can be unsafe even when no formula is obviously
wrong — the real gate is whether the workbook *can contradict* the chosen slide wording. Ask
reviewers to classify numeric claims by concept (gross burn, ask stack, bridge/founder-cash ask,
loaded burn, revenue offset, net burn, capital efficiency, scenario endpoint, historical
documentation text) and, for retention/model graphs, to attack denominator/unit alignment before
copy is written (monthly transition probability vs daily cohort retention vs rounded workbook proxy
vs precise source artifact — don't let an omitted minor state silently become a separate visual
series). If graph endpoints come from a formula pattern but aren't materialized in cells, require
explicit user approval of a recalc/readback pass before using those endpoints in design or investor
copy.

## Narration source freeze and partial ratification

When a previously-uploaded narration file has been superseded by a newer slide-walk/read-aloud
regression card: don't keep telling a design pass to import the older "latest" file once a newer
card supersedes it, even if that older file was previously verified. Create a numbered source-of-
truth checkpoint that preserves the pasted/exported source verbatim enough to survive context loss
and names exactly which slides it supersedes. Ratify **only** what the user actually ratified (e.g.
"ratify 4 & 5; save the rest until the specific slides" means only those slides move, everything
else stays deferred) — don't silently auto-fix a deferred slide-specific gate. If the source
includes non-clean elements (read-aloud variants, migration notes, pending markers), label it a
source-of-truth card, not a design-ready narration file, and generate a clean narration extract only
after the user resolves the variant(s). Route acknowledgment through the drafter for the substantive
resolution — don't let the control room author it. Useful checkpoint fields: `source_of_truth`
(path + superseded slide range), `ratified_now` (exact approved slides/items), `deferred_gates`
(slide-specific gates preserved, not auto-fixed), `design_handoff_warning` (clean narration vs
source-with-caveats), `next_step`.

## Read-aloud convergence and no-verdict gates

When a strategy/deck workstream receives one or more read-aloud synthesis cards needing a
convergence pass: read the latest synthesis return packet first; read prior synthesis/briefing
cards only for evidence deltas and standing locks; write a self-contained checkpoint packet with
local copies or absolute paths to full source cards; ask for a **read-only convergence checkpoint**,
not final copy; route it to both reviewers before requesting resolution, unless the drafter
explicitly stops on a user-only decision (a `status: needs_user` response that still includes
`reviewer_focus` and a next-action naming reviewer routing means the reviewers should still
evaluate the *decision-packet shape*, not canonical edits).

Required checkpoint contents: `ratify_first` (corrections/supersessions gating dependent drafting);
a classified ledger of return-packet items (formal signoff, evidence leans, carry-forward, defer-
until-wording-settles); newly-arrived items classified by type/blocking level; a bounded plan for
any structure/spine reopener; an explicit word-level patch policy (exact candidates only, no
canonical promotion); guardrail risks and external-send blockers; reviewer focus questions; and a
`needs_user_decision` block containing only true owner decisions.

If a reviewer quota-blocks with an empty response and no verdict block, save the raw JSON/error,
packet path, and conversation ID; record the gate in state before summarizing; present explicit
options (wait for reset, waive for the narrow checkpoint, substitute reviewer, pause) — and if
waiving, scope the waiver narrowly (e.g. "decision-packet momentum only," never enough to promote
narration copy or declare triad closure). Concrete pattern: one reviewer `approve_with_notes` while
the other quota-blocks means the safe state is `pending_user_gate_..._no_verdict`, not `complete` —
recommend either proceeding on a narrow waiver toward a compact user decision packet, or waiting for
the blocked lane to reset for strict closure.

### Applying a ratified compact decision without promoting canonical copy

After the user ratifies a compact convergence path: record it as a **scoped ratification**, not a
final-text approval — separate `accepted_for_dependent_drafting` from `canonical_promotion`, and
explicitly preserve that no wiki/PPTX/design/source-of-truth edits happen yet, and all wording stays
pending the user's verbatim narration pass plus a two-gate check. Treat provisional baselines as
provisional in the packet language too — "current baseline is late" or "provisional keep" should be
phrased as a working position with the user's call still open, not rewritten as a final
recommendation; if a placement choice can move a slide in either spine, say explicitly that it is
not a spine fork.

Send the drafter a read-only application packet containing: accepted decisions and still-open
gates; hard guardrails; a request for the baseline candidate package; a request for a separate
evaluator-readable alternate-structure skeleton; team/stakeholder briefs; and explicit non-promotion
language. Review the corrected package for **silent structure drift** — a real example: an
alternate-structure skeleton omitted two invariant slides from its all-slide map, and separately
misplaced a tooling slide under the wrong section. The durable check: an evaluator-readable
proposal must map the *whole* deck, not just the forked slides — if the rule is "only slides X/Y/Z
fork," the packet should explicitly list every other slide as shared/invariant. Run a blocker-
clearance closure review after any `changes_required` fix — don't treat the drafter's self-
correction as closure; send a narrow packet with the prior review plus the fix and ask the reviewer
to clear only the named blockers unless the fix introduced new ones.

## PPTX deck-fork comparison with contact sheets

When multiple deck forks or adviser responses arrive and the task is discussion, not immediate
editing:

1. **Preserve source objects first** — copy each attachment into the triad state area, compute
   bytes + SHA-256, keep original path provenance. Don't rely on chat-visible filenames alone.
2. **Extract both face and notes** — parse `.pptx` OpenXML (or a PPTX reader) for slide order,
   visible text, speaker notes, media count, slide count. Notes absence is itself a strategic fact —
   adviser decks often strip load-bearing narration.
3. **Render visual evidence when possible** — prefer `soffice`/PDF rendering; on Windows with
   PowerPoint + `pywin32`, a safe fallback is read-only COM export (`ReadOnly=True`, export each
   slide to PNG, close, quit).
4. **Build contact sheets** — one per deck plus a combined sheet, to classify structure/density
   before line-editing.
5. **Classify artifact type before content judgment**: narrated canonical deck with load-bearing
   notes/gates; investor leave-behind/face-first compression; worktable/component library with many
   exploratory slides; appendix/diligence packet.
6. **Route a read-only comparison packet** to the drafter with copied file paths, extraction JSON/
   Markdown, a slide-title/job matrix, render/contact-sheet paths, known gates, and the requested
   output (a discussion brief, not a deck decision).
7. **Compare at spine level before merging** — what each deck preserves, simplifies, adds, or makes
   unsafe; explicitly separate `winning spine` from `harvestable components` (a 20+ slide adviser
   deck is often a component library, not a deck to adopt wholesale).
8. **Preserve gates** — noncanonical stays noncanonical; external-send is not implied; source gates
   stay named; stripped adviser notes never replace load-bearing narration.

Watchlist for adviser rewrites: metric regressions (a human-ceiling statement quietly converted into
a product claim, industry benchmark, ARPU, or revenue claim); hype words (`only`, `winner-take-most`,
`until now`, `can't fake`, infinity/scalable-trust claims, unsupported crisis language); new TAM/
model numbers without sources; gate labels accidentally left on an investor-facing slide face; team/
bio claims copied from an adviser deck without consent/source verification; duplicate spines (a deck
containing both the original problem framing and an adviser reframe may be a worktable, not a
finished deck). A useful first brief has: a checkpoint/status block (read-only, provisional, no
files modified); a comparative read of each deck; spine candidates and artifact classification; an
investor-risk watchlist; 5-8 discussion questions; and an explicit statement that nothing is
canonical or investor-send approved.

## Distribution-slide message-architecture reset

When distribution slides are being rewritten from source-card/narration history and the user flags
jargon, AI-voice, or a lost main message: be honest about review status (say plainly if an artifact
only went through the drafter, never imply triad review or directional stability until both
reviewers have actually returned or the user has explicitly waived a lane); reset to message
architecture before more line edits (restate the commercial message in plain language first, then
draft face copy and spoken notes — don't keep polishing a jargon-heavy draft); route the message-
level draft through both reviewers focused on message clarity, investor logic, jargon/AI-voice, and
current-state overclaims; treat present-tense claims about unshipped capability as blockers (e.g.
"our game is run by an AI Director," "the Director already knows them" imply solved/shipped systems
that don't exist yet); keep the mechanism conditional in the fix ("the core of what we're building,"
"if it runs enough good sessions," "if we earn that trust," "direction we're building toward, not
shipped"). Preserve the agy wrapper caveat pattern from
`references/triad-reviewer-transport-and-verdict-hygiene.md` — a wrapper `ERROR` with a complete
verdict block inside is a caveated review, not a failure, but an empty quota response is still
no-verdict. Reusable reviewer focus for this class: is the structural move obvious without jargon;
would a sophisticated investor credit the mechanism as a plausible channel; does any line imply a
live autonomous system, solved user model, live platform, solved content-generation loop, zero-CAC,
or no paid acquisition; do spoken notes sound like a founder explaining a mechanism rather than deck
notes; did parking an adjacent topic (moat, open-code, a funding round) leave a real gap or correctly
keep the current pair focused.

## Batch-to-artifact and ruling-system-of-record discipline (Magi-specific but generalizable)

For a long-running deck workstream, avoid twenty item-by-item chat-relay decisions — accumulate
proposal/ruling material on ruling cards, ship consolidated design passes, and render unratified
proposals with visible `PROPOSED` chips so the user can approve/reject/revise in the rendered
context; reserve chat-relay decisions for true blockers. Once a batch-to-artifact pass is active,
there is no "direction pending drafting" lane — every spoken/ruled item from session notes is either
authored-and-chipped in the next artifact or explicitly named as an open gate; if a dependency file
is missing, stop with a named source gate rather than reconstructing from inference, and treat any
"convert X to Y" instruction as requiring a full sweep with occurrence counts across face, notes,
metadata, and chips — not a spot-fix. Treat wiki/session cards as the authoritative ruling ledger:
mirror every relayed ruling into a triad checkpoint within one cycle, and cite per-item provenance
(card or checkpoint ID) in later audits; if checkpoint files and ruling cards disagree, reconcile
rather than re-litigate the underlying decision. When comparing a canonical-lineage deck against
adviser variants (e.g. differently-styled counterparty responses), don't jump to line edits or merge
synthesis — first preserve each as a source object (copy, hash, extract face text + speaker notes,
render contact sheets), classify by artifact type, then compare at spine level (what's preserved,
simplified, added, or regressed against locked gates), explicitly separating harvestable components
from the winning spine. Never let an active profile name imply a triad actually ran — verify actual
reviewer outputs before claiming consensus. Avoid apples-to-oranges retention/market comparisons
(horizontal TAM aggregation is often wrong for a franchise/studio pitch; mismatched cohorts should
be internal intuition only, or replaced with better evidence); keep abstract terms out of headline
slide text until a concrete role/problem has been established in body copy; make any causal chain
(architecture + world grammar + player model + shared-canon compounding, for example) explicit
rather than implied; put any current-vs-future technical distinction on the "what's live" slide or
equivalent, not buried in narration.
