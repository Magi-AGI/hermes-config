# Deck, creative-strategy and GM review

Read this when a triad reviews a creative or strategy artifact rather than code. That covers
investor/strategy decks, narration and read-aloud scripts, founder voice, choosing between wording
or mission options, game-design vocabulary and cycles (Ledge Wheel), and tabletop GM session plans
and post-session reviews. This file holds only the triad and review lessons. Craft lives in:
- `investor-strategy-decks`: spine, problem framing, TAM, variants, mission boards;
- `claude-design-sync`: Design packaging and upload;
- `live-gm-narration`: table-ready text;
- `campaign-session-archive-logs`: session artifacts (player handouts: `live-gm-narration`);
- `magi-archive-game-naming`: names.

## Roles and general rules

- **Roles.** Claude is the canonical strategist, drafter or GM-plan author. Codex and Gemini/agy
  challenge sources, logic, continuity and playability. Hermes builds mechanical packets, extracts
  text, hashes, scans, relays and tracks state. Hermes never writes the substantive creative answer,
  the resolution of a `changes_required`, or the memo the user reads.
- **Is the triad active?** When the user asks, or asks to "spin up" Claude-led work, check the real
  lane outputs; a profile name proves nothing. Start or attach the lanes, write packets to the
  workstream's `checkpoints/`, record the real CLI session IDs in `state.json`, and report only once
  every lane has produced output.
- **Resolving verdicts.** `changes_required` controls the loop until Claude resolves it. Send both
  reviews to Claude and ask for a `TRIAD_RESOLUTION`. After any blocker, run a narrow closure review:
  the prior review plus the fix, and the blocking reviewer clears only the named blockers. Claude
  correcting itself is not closure. `approve_with_notes` usually needs only a narrow resolution pass,
  not new source discovery. The final artifact should come out shorter and more operational than the
  provisional one; leave appendices in earlier checkpoints.
- **Decision status.** An agent recommendation is `proposed`. The user agreeing to a description is
  `acknowledged`. Only the user's explicit manual review or test of the full artifact makes it `locked`.
  A ratified direction does not make the copy canonical.
- **Check in early.** Get a provisional direction or alignment checkpoint first, then the full
  reviewer-ready artifact. Don't run reviewers until there is a draft or a contentious decision.
- **The user's latest correction governs.** Put their exact text into the next packet as the primary
  source, ranked above prior consensus. Earlier reviewer cautions are not immutable when the user
  deliberately changes the design. Ask Claude to name the conflict and keep the underlying safety or
  continuity concern where it can.
- **Overclaims.** If Claude presents speculation as confirmed, send a narrow verifier correction back.
  Don't relay it silently, and don't rerun the whole creative pass.
- **Verify before claiming.** Read files and run `wc -c` before saying they exist. If a print-mode
  run exits nonzero or hits max-turns but the target file exists, read and verify it before retrying.
  If Claude stops partway through a multi-artifact write, verify the partial files, fix stale state
  from what you verified, and send a narrow follow-up for the missing artifact class only.
- **Transport pointers.** Quota handling and the agy wrapper-`ERROR`-with-verdict case:
  `persistent-agent-triad/references/reviewer-transport.md`. MCP reads blocked in print mode:
  `persistent-agent-triad/references/claude-print-mode-recovery.md`. Resume the same session with a
  narrow allowlist of read-only MCP tools, and keep MCP write, update and delete tools out of it.
- **No-verdict lanes.** A quota-blocked or dead Gemini/agy lane gives `no_verdict`, never approval.
  Under the user's standing waiver, proceed on Codex's verdict and label Gemini `waived/no_verdict`. Record
  the gate in state before you summarize. The waiver moves the loop; it is not the user ratifying
  anything and never promotes copy. If Codex is blocked, ask the user plainly: wait, substitute or pause.

## Deck-strategy packets

**Packet contents:** mode (usually read-only drafting analysis); governing brief and card links
plus locked lines; attachment paths with extracted PPTX/PDF text; transcript excerpts on team
disagreements; the current decision state; explicit forbidden drifts (platform prominence,
overclaimed live tech, unsupported stats); and the schema `TRIAD_CHECKPOINT` → `TRIAD_REVIEW` →
`TRIAD_RESOLUTION`. Ask for class-level output (consensus framing, claims to cut or soften, affected
spine slides, open decisions, verification needs), not finished copy unless requested.

**Reviewer prompts that worked:** Does the problem ring true for insiders? Is the TAM logic credible
without a forbidden thesis? Does the enterprise-value or franchise chain support a venture-scale
case? Flag unsupported stats, apples-to-oranges comparisons and unverified current-state claims.
Always ask for cleaner alternative wordings and the exact claims to cut or soften.

**Resolution fields:** `consensus_summary`, the revised section, market and franchise notes,
`claims_to_cut_or_soften`, `spine_changes`, `open_questions_for_user`.

**Verifier pass.** Before a direction counts as settled, source-sensitive claims get a narrow
verifier pass: quotes against sources, transcript delivery inversions, workbook-value provenance,
missing artifact paths, cohort and axis normalization, and residual gates. Route its
`changes_required` back to Claude, saying which gates are new or reopened, still safe, or held.

**Claude Design as a fourth lane.** Add it whenever there is a visible deck, prototype or
screenshot, or when legibility is in question. Give it previews, brand guardrails and exact criteria:
hierarchy, density, pacing, legibility, polish, design-system fit, and whether the face/talk-track
split reads coherently.

## Drift control: reviewer fixes must not re-architect locked structure

- A revision that fixes line-level comments is void if it changes locked slide titles, slide jobs,
  slide count, or A/B constant and fork boundaries. One real case fixed every comment, yet Market
  became Why Now, Capital Ladder became Capital Efficiency, the numeric ask went non-numeric and the
  fork titles drifted.
- **Before routing a revision,** list the locked headings, their order and the allowed changes. Tell
  Claude to start from the last structurally valid draft and apply only the reviewer fixes. Inline
  that draft for no-tools calls. If a no-tools call tries to use tools, rerun it with the source
  inlined; raising max-turns won't help.
- **After a revision,** check mechanically:
  - slide counts, and exact headings and order;
  - shared-tail purity and A/B constants;
  - required replacement phrases are present;
  - forbidden face claims are absent.

  A forbidden phrase in guardrail or change-log notes is expected. In face copy or talk track it is
  a blocker.
- **Correction wording that worked:** "v2 is void. It re-architected locked slides. Start from v1
  and apply the reviewer fixes below ONLY. Do not re-architect the deck." Follow it with the exact
  headings and substitutions.
- **Whole-deck maps.** A proposal an evaluator reads must map the *whole* deck, not only the forked
  slides. If "only X/Y/Z fork", list every other slide as shared. A real alternate skeleton dropped two
  invariant slides and filed a tooling slide under the wrong section.

## Narration: source freeze, ratification, convergence, restoration

**Source freeze.**
- When a newer slide-walk or read-aloud card supersedes a verified narration file, stop telling
  Design to import the old "latest".
- Create a numbered source-of-truth checkpoint, close enough to verbatim to survive context loss,
  that names the slides it supersedes.
- If it still carries variants, migration notes or pending markers, it is a source-of-truth card,
  not design-ready narration. Produce a clean extract only after the user resolves the variants.

**Partial ratification.**
- Ratify only what the user ratified. "Ratify 4 & 5; save the rest" moves only those slides. Every
  other slide stays deferred, and its gates are not auto-fixed.
- Fields: `source_of_truth` (path and range), `ratified_now`, `deferred_gates`,
  `design_handoff_warning`, `next_step`.
- Claude writes the substantive acknowledgment.

**Read-aloud convergence.**
- Read the newest synthesis return packet first. Read earlier cards only for evidence changes and
  standing locks.
- Write a self-contained checkpoint with local copies or absolute paths. Ask for a **read-only
  convergence checkpoint**, not final copy, and route it to both reviewers before resolution.
- If Claude stops on `status: needs_user` but includes `reviewer_focus`, reviewers judge the shape of
  the decision packet, not canonical edits.
- Contents:
  - `ratify_first`: corrections and supersessions that gate dependent drafting;
  - a classified ledger of return items: signoff, evidence leans, carry-forward, defer until the
    wording settles;
  - new items, classified by type and blocking level;
  - a bounded plan for any spine reopener;
  - a word-level patch policy (exact candidates only, no promotion);
  - guardrail and external-send risks;
  - reviewer focus questions;
  - a `needs_user_decision` block with true owner decisions only.
- One `approve_with_notes` plus one no-verdict makes the state `pending_..._no_verdict`, not
  `complete`.

**Applying a ratified compact decision.**
- Record it as a *scoped ratification*, not text approval. Keep `accepted_for_dependent_drafting`
  separate from `canonical_promotion`.
- State that no wiki, PPTX, design or source-of-truth edits happen yet. Wording waits for the user's
  verbatim narration pass and the two-gate check.
- Word provisional baselines as working positions ("provisional keep"). If a placement works in
  either spine, say it is not a spine fork.
- Claude's read-only application packet holds the accepted decisions and open gates, the
  guardrails, the baseline candidate package, a separate alternate-structure skeleton, stakeholder
  briefs and explicit non-promotion language. Review the result for silent structure drift.

**Restoration.**
- Narration is verbatim-only. Rebuild from the original verbatim text or the user's latest spoken text,
  then apply only the finite list of guardrail patches, at word or phrase level.
- Never inflate compressed review beats back into prose, summarize, re-extract a spine, or replace
  performance text with audit minutes.
- Once the user edits a restored script aloud, that version is canonical for the slide's notes until the
  next explicit patch.
- For a shorter read, don't compress every slide proportionally. Give each slide a fixed spoken core
  (about 130-150 words per minute) plus a marked Q&A and interrupt pocket. Cut whole beats or move
  defenses into the pocket; don't thin every sentence into committee English.

**Source sync and rulings** (layer-parity details:
`claude-design-sync/references/deck-artifact-audit.md`):
- Rebase a stale notes range from the live source mechanically, but hold any slide that still needs
  the user's side-by-side review. "Verbatim" needs a character-level `data-speaker-notes` diff; anchor
  sweeps don't prove it.
- Record each of the user's picks (option label, exact wording, layer scope, deliberate amendment or
  drift) and apply it to every layer in one edit.
- Paste the real draft for voice gates; never ask the user to ratify from a summary. Flag stale
  `remaining_gates` in pasted history.

## Batch-to-artifact discipline and ruling records

- Don't relay twenty separate decisions through chat. Collect proposals and rulings on ruling cards,
  ship consolidated design passes, and show unratified items with visible `PROPOSED` chips so the user
  decides in context. Save chat decisions for true blockers.
- During a batch pass, every ruled item is either written and chipped in the next artifact or named
  as an open gate.
- A missing dependency file is a named source gate; don't reconstruct it by inference.
- "Convert X to Y" means a full sweep with occurrence counts across face, notes, metadata and chips.
- Wiki and session cards are the authoritative ledger of rulings. Mirror each ruling into a triad
  checkpoint within one cycle, and cite the card or checkpoint ID in later audits. When they
  disagree, reconcile; don't re-litigate the decision.

## After-assembly and design-pass gates

**Assembly and approval.**
- Once the user needs the whole deck, full assembly beats slot-by-slot micro-feedback unless there is a
  hard blocker.
- After a design `approve_with_notes`, separate visual notes from strategy changes. Rerun content
  reviewers only if a factual or strategic claim changed.
- A governing correction from the user after design approval is a new checkpoint. It goes through Claude
  before materialization and is never folded silently into prose Hermes wrote.
- Voice choices may be explicitly provisional. If the user wants to generate now, drop the pre-build voice
  gate and label the artifact provisional.
- A generated deck still needs pasteback capture, a read-only pull where possible, and a visual and
  source audit before the user's manual review.

**Visible artifacts and handoffs.**
- A strategy draft is not a visible slide artifact. "I don't see the slides" is a routing failure:
  render something visible (HTML preview, Design handoff) instead of iterating on markdown.
- When a transcript supersedes a clean handoff, never upload raw transcript. Stage a sanitized
  package (`claude-design-sync/references/deck-handoff-packages.md`).
- Keep authorship apart from transport. Claude drafts narration packages. If Claude can't write
  locally, it returns a bundle without writing, and Hermes materializes, hashes and verifies it.
- Scan retired strings *in context*: mentions in prohibitions, checklists and source maps are
  expected, but occurrences in active narration or face copy are blockers
  (`claude-design-sync/references/deck-handoff-packages.md`).

**When a generated deck drifts.** If the user says a deck has drifted, or that copy and narration are
bleeding together, stop generating the full deck and go one slide at a time:
1. The user describes the slide.
2. Claude splits the content into face and talk track, and offers 1-3 sparse rewrites.
3. The user implements one by hand.

Triad packets cover only that slide.

## Financial numbers in deck copy (review gate only)

Workbook modeling is covered in `references/contracts-workbooks-and-rag-review.md` and
`financial-workbook-modeling`. The gate that stays here:

- A finance line can be unsafe with no formula error. The test is whether the workbook *could
  contradict* the wording.
- Have reviewers classify each number by concept before it enters copy: gross burn, ask stack,
  bridge or founder-cash ask, loaded burn, revenue offset, net burn, capital efficiency, scenario
  endpoint, historical text.
- For retention and model graphs, attack denominator and unit alignment first. Monthly transition
  probability, daily cohort retention, a rounded workbook proxy and a precise source artifact are
  different things. Don't let an omitted minor state become its own series.
- Formula-pattern endpoints that aren't materialized in cells get a recalc and readback on a copy of
  the workbook before use.
- If Claude returns `needs_user_decision`, present that packet; don't route a reviewer just to keep
  moving.

## PPTX deck-fork comparison (adviser variants)

Use this when several forks or adviser responses arrive for discussion, not editing.

1. **Preserve.** Copy each file into triad state with its bytes, SHA-256 and original path.
2. **Extract** face text *and* speaker notes, slide order, media count and slide count. Missing
   notes are a strategic fact: adviser decks often strip narration that carries weight.
3. **Render** via `soffice` to PDF. On Windows, fall back to a read-only PowerPoint COM export via
   `pywin32` (`ReadOnly=True`, export each slide as PNG, close, quit).
4. **Build contact sheets:** one per deck plus a combined sheet, to judge structure and density
   before line edits.
5. **Classify the artifact type** before judging content:
   - a narrated canonical deck whose notes carry weight;
   - a leave-behind compressed to the face;
   - a worktable or component library (20-plus-slide adviser decks often are);
   - an appendix or diligence packet.
6. **Route a read-only comparison packet** to Claude: paths, extraction files, a matrix of slide
   titles and jobs, renders, known gates, and the requested output (a discussion brief, not a
   decision).
7. **Compare at spine level:** what each deck preserves, simplifies, adds or makes unsafe. Keep the
   `winning spine` separate from `harvestable components`.
8. **Preserve gates.** Noncanonical stays noncanonical, no send is implied, and stripped adviser notes
   never replace load-bearing narration.

**Watchlist:** a human-ceiling statement turned into a product, benchmark, ARPU or revenue claim;
hype words (`only`, `winner-take-most`, `until now`, `can't fake`, crisis language); unsourced TAM or
model numbers; gate labels left on a slide face; team or bio claims copied without consent or source
checks; duplicate spines, which suggest a worktable.

**First brief:** a read-only, provisional status block; a comparative read; spine candidates and
classification; the risk watchlist; 5-8 discussion questions; and "nothing is canonical or approved
to send".

## Founder-voice calibration and message-architecture resets

Craft rules (the face / talk-track / proof split, keeping human problem slides human, softening
absolute claims) are in `investor-strategy-decks`. The review lessons:

- **Run the full loop** after each major voice correction: Claude synthesizes, reviewers challenge,
  Claude resolves.
- **Reviewer checks:**
  - Does it sound like the founder, or like deck jargon in casual clothes?
  - Does the copy read on a slide, or only work as a talk track?
  - Does concrete behavior come before the abstraction?
  - Has market proof slipped into a human-problem slide?
  - Is it live versus build horizon overclaimed?
  - Is a talk track being rebuilt from compressed review beats instead of patched minimally?
- **Translate before shorthand** (`adaptive runtime` → "the game listens and changes"; `franchise
  engine` → "how the world grows").
- **Patch classes:** research direction presented as practical; a frontier-model dependency named
  where a scoped baseline exists; long-term capability conflated with the current wrapper; a design
  thesis listed as solved; destination tense ("capable of anything") instead of build-horizon tense;
  a speculative percentage presented as measured; live and build tense mixed across slides.
- **Message-architecture reset.** When the user flags jargon, AI voice or a lost message, stop line
  editing. State the commercial message plainly, then draft the face and the spoken notes, and route
  that draft to both reviewers.
- **Review-status honesty.** Say so if only Claude has seen something; never imply triad review
  before both lanes return or one is waived.
- **Unshipped capability.** Present-tense claims about it ("our game is run by an AI Director") are
  blockers. Keep the mechanism conditional: "the core of what we're building", "if we earn that
  trust".
- **Reset reviewer focus:** Is the structural move obvious without jargon? Would an investor credit
  the channel? Does anything imply a live autonomous system, a solved user model, zero CAC or no paid
  acquisition? Do the notes sound like a founder explaining the mechanism? Did parking an adjacent
  topic leave a gap?
- **Headlines and claims.** Keep abstract terms out of headlines until the body establishes a
  concrete role. Make causal chains explicit. Put live-versus-future distinctions on the "what's live"
  slide. Avoid apples-to-oranges retention or TAM comparisons; mismatched cohorts are internal
  intuition only.

## Comparing options before the user decides (candidate ranking)

Use this when the user wants rankings before choosing: mission lines, positioning, public prose, deck
language, design direction.

1. **Honor the settled architecture.** Start from the newest decision ledger and say what is *not*
   reopened; "compare options" is not a redesign licence.
2. **Claude curates.** Pull exact texts from persisted files and classify each by layer, lane and
   origin. Include the finalists plus only the strongest earlier contenders. A missing historical
   candidate is a `record_gap` with its retrieval scope, never rebuilt from vibes.
3. **Eligibility column:** `eligible_as_written`, `ineligible_as_written`, `phrase_bank/salvage`,
   `wrong_layer`. A flat ranking misleads when most old lines break the guardrails.
4. **Give reviewers criteria:** architecture fit, why-first strength, sayability, ratification
   risk, stakeholder compatibility, lane fit, and pass/fail guardrail compliance. Ask for a ranking
   plus the strongest counterargument to the top pick.
5. **Rank independently.** The best question is often which single assumption decides the top-two
   order.
6. **Route findings back to Claude** for the memo the user reads. Never summarize a `changes_required`
   yourself.
7. **Gates, not a pick made for the user.** Give each real choice a ranked recommendation with rankings
   side by side, the tally and confidence, what is unmeasured, and the next options (choose, absorb a
   lane, authorize a new card or trim, defer). Offer them as plain text; the user may not see UI pickers.
8. **No new contenders mid-ranking.** A reviewer's new variant becomes an option for the user to
   authorize.

**Pitfalls:**
- If the user says "show me rankings", switch modes instead of pushing the earlier binary choice.
- "Does the line survive quoted alone?" is a real axis, but it is judgment unless actual usage was
  inspected.
- If a stakeholder's thesis ranks low at the top layer, say where it moves (method, first-proof,
  talking track) and what gets written later, so it reads as subsumption, not rejection.

**Memo shape:** a headline (how the models landed, whether the lead changed its view); the core
disagreement in one paragraph; rankings with the eligibility column; open items answered; what is on
the user's desk; and a resolution block with verdicts, unresolved gates and the no-write guardrails. The
ranking exists to expose which assumption controls the top-two order, and that assumption goes back
to the user as a gate.

## Wording, mission and branding finalist review

Use this when a small finalist set is being reconsidered against earlier research or team context,
especially when consensus rests on one argument. Mission boards and the purpose, mission and slogan
taxonomy live in `investor-strategy-decks`.

1. **Recover the criteria first:** preserved best practices, the user's original preferences, meeting
   notes, the earlier board, the latest objections. A compressed handoff checklist is *criteria*,
   not a source quote.
2. **Ask for a scorecard audit, not another ranking.**
   - Rows: verb-led; word count; concrete noun first with resonance at the end; a named
     beneficiary; an outcome, not an activity; no buzzwords; a real point of view; layer
     separation; the "so that" test; the obituary test; sayability; no jargon; team-fit risk;
     guardrails.
   - Add a **constraint test**: what does the line rule out in a real decision?
   - Add **moral warrant**: does it justify action from capability or from a beneficiary or
     obligation? "We do what we must because we can" is great slogan craft and forbids nothing.
3. **Separate evidence from consensus.** A worksheet shows a theme mattered, not that the team
   ratified the wording. Unknown participants stay unknown.
4. **Variants are diagnostics.** Label trims and test cards provisional, and never slip them into the
   finalist set.
5. **Route reviewers at the crux.** Have them contest specific rows: does this phrase already imply
   an outcome, and is a cross-layer echo reinforcement or duplication? Verbatim mantra reuse, a
   thematic vision echo and credo-into-method collapse cost different amounts.
6. **Discount text-only consensus on sayability.** When every model ranks against the option that
   wins read aloud, warn that they can't hear cadence and offer a read-aloud protocol.

A guardrail-failing option is never a live contender; rank it for salvage value only.

**Closure once a line is chosen:**
- Record the relationship (primary, fallback, runner-up); don't keep every finalist live.
- Claude writes the decision memo and updates state.
- Preserve prior artifacts under `history/<checkpoint>/`.
- Update every dependent artifact (candidate list, ratification board, external packages,
  stakeholder prep), with current data kept separate from historical.
- Wiki and public gates stay closed until the team actually ratifies.

## Game-design vocabulary and cycle refinement (Ledge Wheel)

Use this for conceptual or taxonomy work (color-pair vocabulary; emotion, ideal, role and element
cycles), especially when the user says "start the triad".

- **Read sources before asking for proposals,** so reviewers challenge drift instead of re-deriving
  the model. Order: the immediate handoff and live working section; the foundational color cards;
  the cycle hub and core subcards (Attribute, Modalities, Expressions, Role, Element, Ideals,
  Dimensional, Divine Aspects); expression-cycle handoffs and WIP cards for analogies; old
  brainstorms as word banks only. Recency never overrides card authority. If the user asks whether the
  broader cycle context was pulled and it wasn't, say so and pull it.
- **Packet.** State the trust hierarchy: color cards > cycle body and structural cards > live Open
  Work > word banks. Include the locked, do-not-rederive model; the user's current reframes and open
  decisions; the cross-cycle constraints that matter; and a request for compact proposals with
  questions for the user. Proposals stay proposals for external or public targets until the user okays the
  write; local drafts proceed.
- **Reviewer checks:** Is the cycle geometry overclaimed? Are the terms felt emotions, or states,
  traits, virtues, faculties or statuses? Is foundational-card authority preserved? Are locked slots
  being casually reopened? What exact decision does the user need to make before any write?
- **Charge is not heat.** "Give every color its full emotional charge" gets misread as "make it
  hotter". Charge is the intensity of felt affect, stakes and grip. Heat is arousal and temperature.
  - Cold, sharp or suspenseful feelings can be fully felt and high-charge. Pfi, Quae and Vei need
    not become Rha-like.
  - The filter is *felt affect versus a standing state, trait, virtue, faculty or status*, not hot
    versus cold.
  - Mirror symmetry is a diagnostic, not proof that both poles share a temperature or arousal
    register.
- **State.** Keep a triad directory per slug with packet, review and resolution files and the real
  CLI session IDs. Resuming by session ID is fine without a multiplexer. Don't claim the triad is
  active until all three lanes have produced output.

## GM session planning with the triad

**Setup.**
- **Claude owns source discovery.** Pass the user's planning prompt through as-is, adding only
  mechanical metadata. Claude reads the Archive cards, builds the source bundle and writes the
  runnable plan. Hermes creates minimal state only and does no card search of its own.
- **Two passes.** First a provisional direction for alignment, then a reviewer-ready plan with source
  handles, exact card names and a runnable GM plan, not a summary.
- **Wiki and VTT prep.** Ask for unpublished local card bodies plus an asset manifest (reuse /
  verify / generate; see `foundry-vtt-asset-operations`). Archive publishing and Foundry changes wait
  for the user's yes on the target and content.

**Steering follow-ups.** When the user calls a plan broadly reasonable and then corrects it, capture their
message in full as a checkpoint. Normalize ASR and canon spellings in the *output* only, never in
the quoted source. Ask Claude for a revised plan plus change notes (what changed, what is still
open), point reviewers at the *new* risk instead of re-litigating everything, and track which file
supersedes which.

**One unit at a time.** When the user plans scene by scene (or corrects broad prep into that), Claude
writes only the current scene or beat and Hermes relays it for the user's steer. Later scenes wait
until the user steers the current one.

**Fast scene-card pass before a session.** Once a scene or two is accepted and the session starts
soon, the user may ask for one quick pass over the likely routes, often as a card for Claude Mobile or
table lookup.
- Keep Claude as lead author but narrow the ask to a compact route menu (card shape and parent/child
  layout: `live-gm-narration`, "Quick scene cards"). Don't expand every route into prose or reopen
  the mystery design.
- Putting the cards on the wiki is a wiki write. If the user asked for them on the wiki, that request
  covers it; otherwise ask one plain yes/no. Read back the exact targets before saying they're
  available.
- A reviewer lane that times out or returns nothing usable is `no_verdict`; record it and carry on
  for live use rather than delaying the table. Never call it approved; review the durable or public
  revision later.
- Final relay: the wiki URLs and the practical running order, not the whole plan again.

**Review checks:** canon names and GM-only versus player-facing facts; whether the plan closes the
live knot or adds faction and location load; faction load per scene and whether hidden factions stay
active; early concrete levers for players who might be crowded out; NPCs framing stakes without
solving them; Fate prep (scene aspects, clocks, attacker ratings, an outcome matrix, a compression
path, handouts); pacing and closure realism; thread convergence versus continuity drift; and whether
the "open decisions" carry weight.

**Pitfalls:**
- An NPC who becomes the emotional focus still needs a PC decision that sets the outcome.
- An offscreen or compressed action never solves the plot; the PCs supply the decisive asset, roll,
  order or clue.
- An impressive provisional plan can still be impossible to run. Route notes that ask for clocks,
  fail-forward outcomes or compression paths back before finalizing.
- If the goal is to close tonight, don't punt with a half-session fallback. Add a 10-15 minute
  compression path that still lands the required consequences.

**Overloaded carry-forward sessions.**
- Treat the previous review's "Carried into Session N" as a contract. After a half-run, unreached
  beats are carry-forward by default, not failures.
- Ask for an alignment checkpoint first: a source summary, the recommended spine, GM decisions, and
  pushback on overload.
- With both an unspent plan and new consequences queued, say plainly that the session is overloaded.
  Cut by session *function*, not lore importance; for example, close on the crew taking the case and
  keep the location roster for next time.
- A bounded spine that worked: recap → return → briefing plus a relationship beat → PC reactions →
  one actionable clue or fork → optional spotlight → hook.

**Guardrails and naming.**
- Keep the user's latest guardrails verbatim in the packet: reveal boundaries, name rulings, unsettled
  transcript-derived names.
- Use `magi-archive-game-naming` for names. For review:
  - a work-name that appears as an example in a roots card is not an established NPC unless the user
    promotes it;
  - if a culture has no naming convention, say so and anchor new names through a mechanism the
    sources attest;
  - record which names are provisional and which the user selected.

**Sensitive content:** prefer character-controlled disclosure over clinical discovery, give a
heads-up out of character to a player whose PC carries a support scene, and tie the content to built
stakes with real scene time or defer it; never use it for shock value.

**Tools and closing state.**
- A public wiki fetch can return sign-in or 403 while MCP works. MCP is authoritative, so don't
  record a transient HTTP failure as a durable limit.
- A read-only dispatch may still need to write local checkpoints. If a consent gate blocks it with
  no-retry language, stop and give the user plain options, and rerun fresh only after their go-ahead.
- Close state with IDs, reviewer status, artifact paths and the final checkpoint. Mark todos done
  only after reading back the final file.

## Live narration: the deadline override

When the user is about to use narration, dialogue or a scene beat at the table, get a fast runnable
artifact written by Claude instead of running a review loop. The craft (captain's-log protocol, the
anti-AI-tell checklist, the prompt skeleton, character-knowledge boundaries) is in `live-gm-narration`.

**Triad-specific rules:**
- **Narrow packet.** Send the existing Claude session only the draft, the facts to keep, the secrets
  to hold, a timing cap and voice bullets. Claude writes a checkpoint file and returns the read-aloud
  text; relay both immediately.
- **Tone critiques.** If the user critiques tone or AI-isms, include earlier artifacts of the same class
  and have Claude infer the in-world protocol first. For logs, briefings and reports, protocol comes
  before punchy recap.
- **Scene beats** get one checkpoint artifact: purpose and timing, the map or VTT reference, a
  read-aloud block, the NPC's directive, fear, want and concealment, a visible rule or clock, 3-5
  approaches with consequences, recoverable clues, and a hard transition. Keep dual-frame facts explicit (objective versus subjective time, public versus GM-only truth).
  Hermes checks mechanics only. For a narrow wording fix, patch it and disclose the patch.
- **Openers after a side episode** do two jobs: enough closure on the previous episode, and tonight's
  playable situation (active orders, what is fixed or broken, the first choice). An opener that only
  recaps is the common failure. Follow the formal record with a scene cut in a status-report voice,
  and keep sealed side-POV knowledge out of the main crew's knowledge.
- **Still a draft.** Text that worked at the table is a runnable draft, not locked. Review it later,
  and only if it becomes a durable, wiki or public version.

## Post-session review: plan versus log

This is *review prep*, not the final review. Compare log to plan, surface divergences, ask the user
targeted questions, and wait for their rating and insights before drafting any review card. Log and
card mechanics: `campaign-session-archive-logs`.

- **Source order:**
  1. the published Session N Log (the actual source);
  2. the Plan parent plus all its runnable child cards, where the detail lives;
  3. the previous review and carry-forward card, for the schema and obligations;
  4. transcript-hour cards for spot checks only.

  Keep the publication read-back report as provenance, apart from the analysis.
- **Loop.** Claude writes a plan-versus-actual packet using the earlier review's glyphs (`✅ fired`,
  `◑ partial/transformed`, `❌ did not fire`, `⤴ carried/pulled forward`, `⚠️ guardrail changed`).
  Reviewers look for missing divergences, leading questions, accidental finalization, unsupported
  ratings, name or pronoun regressions, and GM-only leakage. A wrapper `ERROR` around a substantive
  body is advisory here and can be relayed with a caveat.
- **Divergence framing.**
  - A thread left open on purpose is `⤴ carried by design` or `◑ transformed`, not `❌`, but it is
    still recorded as a divergence.
  - When a plan guardrail shifts mid-session (a constraint grows into a villain's confession), ask
    the user whether it is canon, self-mythologizing, or drift to quarantine.
  - Emergent table material (player plans, post-credit scenes, Fate awards, NPC turns) is evidence
    of what worked.
- **Questions for the user:** their self-rating and why; closure, finale plus hook, or partial; how to
  frame threads left open on purpose; which transformed beats landed or cost something; spotlight
  distribution; canon and ASR name fixes; whether post-credit scenes and Fate awards become canon;
  whether tech or process failures become action items.
- **End** by stating the review is not final. No review cards or wiki pages until the user answers.
