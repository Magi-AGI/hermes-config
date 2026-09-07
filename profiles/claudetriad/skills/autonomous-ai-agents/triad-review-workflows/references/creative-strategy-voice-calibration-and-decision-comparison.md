# Creative/strategy voice calibration and decision comparison

Consolidated from the Magi pitch-deck voice-calibration session, the mission-statement comparison
triad (CP010), and the Ledge Wheel game-design taxonomy triad. Use whenever the task is a creative/
editorial/strategy *decision* — wording, positioning, taxonomy, design direction — rather than a
code or deck-assembly task. For deck-specific drafting/convergence mechanics, see
`references/deck-pitch-drafting-and-convergence-gates.md`.

## Comparing options before deciding

Use this shape when the user asks to see rankings/options before choosing, rather than accepting an
immediate single recommendation — mission statements, positioning, wiki/public prose architecture,
deck language, design direction.

1. **Honor the settled architecture first.** Start from the newest handoff/decision ledger and
   state explicitly what is *not* being reopened. "Compare options" is not permission to redesign
   the whole stack.
2. **The drafter curates the comparison set**, pulling exact candidate texts from persisted source
   files and classifying each by layer/lane/origin. Include current finalists plus only the
   strongest prior contenders. If historical IDs are missing from the files, label them
   `record_gap` — don't reconstruct missing candidates from vibes.
3. **Separate live contenders from salvage value.** A flat ranking misleads if most prior lines
   violate the settled guardrails. Add an eligibility column: `eligible_as_written`,
   `ineligible_as_written`, `phrase_bank/salvage`, or `wrong_layer` — this lets reviewers rank
   usefulness without implying every line is a real alternative.
4. **Give reviewers criteria, not just text**: architecture fit, why-first strength, sayability,
   team-ratification risk, named-stakeholder compatibility, open-lane/stewardship fit, and pass/
   fail guardrail compliance. Ask for both an ordered ranking and the strongest counterargument to
   the top recommendation.
5. **Run independent reviewer rankings** on the same packet. For creative/strategy work, the most
   valuable review question is often not "is this good?" but "what single assumption decides the
   top-two ordering?"
6. **Route reviewer findings back to the drafter** for the user-facing memo — don't summarize a
   `changes_required` yourself.
7. **Present decisions as explicit gates**, not a choice made for the user: side-by-side rankings,
   model tally/confidence, what remains unmeasured, and the exact next decisions available (choose
   a finalist, accept a lane absorption, authorize a new card/trim, or defer).
8. **Don't author new contenders mid-ranking without authorization** — if a reviewer proposes a new
   lane/tightened variant, surface it as an option to authorize, not a smuggled-in new candidate.

Pitfalls: an initial "the next action is a choice" framing doesn't override a later "discuss options
and show me rankings" — switch modes, don't keep pushing the earlier binary choice; a "does this
line survive quoted alone, without its surrounding context" question is a real review axis for
mission/strategy lines — flag it as judgment, not measured evidence, unless actual usage examples
were inspected; if a stakeholder's preferred thesis ranks low at the top layer, state explicitly
where it moves (e.g. to method, first-proof, or talking-track layer) and what must be written later
so the move reads as subsumption, not rejection; missing historical variants are **record gaps**,
report the exact retrieval scope and say they were absent, don't invent replacements; a wrapper
`ERROR` with a complete verdict inside needs the transport-anomaly handling from
`references/triad-reviewer-transport-and-verdict-hygiene.md`; a resumed session rejecting a stored
ID (`No conversation found`) is continuity loss, not task failure — rebuild from checkpoint files
and label it.

Recommended memo shape: headline (how the models landed, whether the lead changed its view); the
core disagreement in one paragraph (the assumption that flips the top choice); side-by-side
rankings with the eligibility column; open items answered from reviewer feedback; what's actually
on the user's desk (a short explicit list of next gates); and a resolution block with reviewer
verdicts, rankings, unresolved gates, and no-write/publication guardrails. Concrete example (CP010
mission line): the drafter initially ranked one candidate over another for respecting a layering
convention and being more sayable; both reviewers independently ranked the other candidate higher
because the line is likely to travel without its surrounding context and one candidate better
preserved the differentiator standing alone. The durable lesson isn't which line won — it's that
reviewer ranking should expose *which assumption* controls the top-two order, then route that
assumption back to the user as a decision gate.

## Founder-voice calibration

Use when a deck/strategy draft has drifted into investor buzzwords and the user wants the triad to
recover a casual, earnest founder voice while keeping a credible scale story.

1. **Treat a user voice correction as governing source material** — include the exact latest
   correction in the next packet and make it primary, above prior triad consensus.
2. **Run the loop after major voice/strategy corrections**: drafter synthesizes, reviewers
   adversarially challenge, drafter resolves objections into a revised consensus.
3. **Always split slide face copy from presenter talk track** — reviewers may approve a narrative
   that works aloud but is too long for a slide. Require three explicit layers: concise slide text,
   longer founder talk track, speaker-note/supporting proof.
4. **Keep human/emotional problem slides human** — don't interrupt them with market stats or supply
   proof; move those to later proof/market slides.
5. **Soften absolute category claims** — e.g. "X has not been built" becomes "most X still cannot
   do this well" when existing adjacent products approximate part of the behavior.
6. **Close a problem slide on the missing capability, not just supply scarcity** — scarcity can
   bridge to the solution, but the main problem should be the missing capability itself.

Translation technique — introduce investor shorthand only *after* a concrete image lands, and prefer
concrete player/user language first: e.g. `multi-modal` → concrete examples of the different things
people can do; `unified game grammar` → `common design language` (the games share enough rules/
world/canon that events in one matter in the others); `adaptive runtime` → `the game listens and
changes` / `reads the room`; `franchise engine` → `how the world grows` / `why each entry makes the
others more worth having`; `persistent social world` → `a world people keep coming back to`; `host
function` → `the person running the session` / `someone reading the room`.

**Narration-layer restoration rule** (for recovering a compressed/drifted script back toward an
earlier verbatim version): do not inflate compressed review beats back into prose. Use the original
verbatim narration or the user's latest spoken text as the base whenever an ancestor exists, then
apply **only** the finite guardrail-patch list surgically at word/phrase level — not a rewrite, not
a summary, not a new "spine" extraction. The narration layer is verbatim-only: no summarization, no
compression, no replacing performance text with audit minutes. Once the user edits a restored script
aloud, that edited script becomes canonical for that slide's notes until the next explicit
word-level patch. For a shortened investor read, use a two-tier architecture rather than
proportional compression — each slide gets a fixed-length spoken core (e.g. ~130-150 words per
minute of runtime) plus a marked pocket of Q&A/interrupt beats; cut whole beats from the core or
move defenses to the pocket, don't thin every sentence into committee-English. Known patch classes
worth recognizing in any founder-voice pass: overclaiming an aspirational research direction as
already-practical; naming a frontier-model dependency where a scoped baseline is what's actually
built; conflating a broad long-term capability with the current narrow wrapper; enumerating
mechanisms as if solved when they're a design thesis; using destination/fantasy-tense language
("capable of anything," "finally deliver") instead of build-horizon language; presenting a
speculative small percentage as if it were measured; and inconsistent live-vs-build tense across
adjacent slides.

Generalizable reviewer checks for this class: does this sound like founder voice or deck jargon
wearing casual clothes; is the copy slide-readable or only good as a talk track; are we leading with
concrete behavior before naming the abstraction; did a market-proof line sneak into a human-problem
slide; are we overclaiming what's live vs. build horizon; is a talk track being rewritten from
compressed review beats instead of minimally patched from the verbatim performance text.

## Game-design taxonomy / conceptual-refinement triad (Ledge Wheel pattern)

Use for delicate conceptual/taxonomy work (color-pair vocabulary, emotion/ideal/role/element
cycles, or similar structured creative systems) where the task is conceptual refinement rather than
code or public-card editing — especially when the user asks to "start the triad" for input.

**Source-read order before asking the triad for proposals** (so reviewers can challenge drift
rather than re-derive the whole model): the immediate handoff card(s) and live working-card section;
the relevant foundational cards (these outrank cycle text and word-banks); the cycle hub and core
subcards; expression-cycle handoffs/WIP cards for cross-cycle analogies; older brainstorms only as
word-banks (recency does not override card authority). If asked whether broader cycle context was
pulled and it wasn't, say so directly and pull it before drafting further.

**Packet shape**: keep read-only/proposal-first unless the user has approved exact writes. Include:
the trust hierarchy (foundational cards > cycle body > live working notes > word-banks); the
locked/do-not-rederive model; current user reframes and open decisions; broader cycle constraints
that materially affect the current vocabulary problem; a request for compact proposals plus explicit
questions for the user. Ask reviewers to check: is cycle geometry being overclaimed; are terms felt/
emotional vs. states/traits/virtues/faculties/statuses; is foundational-card authority preserved; are
locked slots being casually reopened; what exact user decision is needed before any write.

**A recurring vocabulary trap:** a directive like "give this its full emotional charge" gets
misread as "make the term hotter." Charge (intensity of felt affect/stakes/grip) and heat (arousal-
temperature) are different axes — a cold, sharp, icy, or suspenseful feeling can be fully felt and
high-charge. The robust filter for this class of taxonomy work is *felt affect vs. standing state/
trait/virtue/cognitive-faculty/status*, not "hot vs cold"; symmetry across a cycle is a diagnostic,
not proof that both poles must share the same temperature/arousal register.

State management for this pattern: record the workstream under a per-slug triad directory with
packet/review/resolution files and actual CLI session IDs. If a terminal multiplexer is unavailable,
preserving persistence via CLI resume/session IDs in `state.json` is acceptable — but don't claim an
active triad exists until all three lanes have actually produced outputs.
