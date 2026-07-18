# Magi pitch/deck voice calibration triad pattern

Use this as a reference for investor/pitch-deck work where the user is refining founder voice through a Claude-led triad with Gemini/Codex reviewers.

## What happened

The initial deck framing drifted into investor buzzwords: `franchise engine`, `multi-modal`, `unified game grammar`, `adaptive runtime`, `host function`, and TAM-by-adjacency language. The user corrected toward a more casual, earnest founder voice and wanted the triad to preserve that voice while still giving investors/publishers a credible scale story.

## Durable pattern

1. **Treat user voice corrections as governing source material.** Include the user’s exact latest correction in the next Claude packet and make it the primary source, above prior triad consensus.
2. **Run the loop after major voice/strategy corrections.** Claude lead synthesizes; Gemini/Codex adversarially review; Claude resolves reviewer objections into a revised consensus.
3. **Separate slide face copy from presenter talk track.** Reviewers may approve a narrative that works aloud but is too long for a slide. Always ask the triad to split:
   - concise slide text
   - longer founder talk track
   - speaker-note/supporting proof
4. **Keep human problem slides human.** Do not interrupt the emotional/problem slide with market stats, GM supply proof, or franchise comps. Move those to later proof/market slides.
5. **Soften absolute category claims.** Replace `digital games have not built this` with `most digital games still cannot hold this well` when existing MMOs/sandboxes/emergent multiplayer approximate part of the behavior.
6. **Close problem slides on the missing capability, not only supply scarcity.** GM scarcity can bridge to the solution, but the main problem is the missing digital capability.

## Magi deck language translations

Prefer concrete player-language first; introduce investor shorthand only after the image lands.

- `multi-modal` → `different ways to play`, or concrete examples: combat, mystery, character drama, romance, hanging out.
- `unified game grammar` → `common design language`; explain as: the games share enough rules/world/canon that what happens in one can matter in the others.
- `adaptive runtime` → `the game listens and changes` / `the part of the game that reads the room`.
- `franchise engine` → `how the world grows` / `why each game makes the others more worth playing`.
- `persistent social world` → `a world people keep coming back to`.
- `host function` → `the person running the game` / `a Game Master reading the room`.

## Final Slide 2 consensus from this session

**Title:** More Games Than Ever. Why Do Friends Still Schedule Tabletop Nights?

**Founder/live alternative:** More Games Than Ever. Why Do Friends Still Plan Pen-and-Paper Nights?

**One-line:** Because a great tabletop session holds everyone’s version of fun at once — combat, mystery, character drama, just hanging out — all inside the same shared story. Most digital games still can’t.

**Slide face copy:**

> Players have more games than ever: endless libraries, mobile apps, live-service worlds, thousands of new titles every year.
>
> And yet friends still fight their calendars to sit around a table and roll dice.
>
> That’s not nostalgia. A great tabletop session lets different players enjoy different kinds of play at the same time — one in a fight, another chasing a mystery, someone building a relationship or just enjoying the room. Nobody has to agree on one mood for the night.
>
> A good Game Master makes that possible. They track what each player cares about, keep the threads alive, and fold them into one shared story.
>
> Most digital games still can’t hold that.

## Sequencing lesson

- Slide 2: human paradox and parallel play only.
- Slide 3: GM supply proof (Roll20 / StartPlaying) and Why Now.
- Slide 4: market/franchise ceiling comps, not summed horizontal TAM.
- Slide 10: honest current-tech disclosure: current GM assistant is LLM-based/internal; AtomSpace-grounded player modeling is build horizon.
- Slide 11: future-state scenario showing parallel play in the Ledge/Gods Game world; label as design thesis unless prototype evidence exists.

## Narration-layer restoration rule

For Magi deck narration/script recovery after the v5-to-v0.4 drift: do **not** inflate compressed review beats back into prose. Use the original v5 narration or the user's latest verbatim spoken text as the base whenever an ancestor exists, then apply only the finite guardrail patch list surgically at word/phrase level. The triad may flag claim violations, tense-split problems, or unsupported proof points, but the fix is a minimal patch to the script — not a rewrite, not a summary, and not a new "spine" extraction.

Operational rule: the narration layer is **verbatim-only**. No summarization, no compression, and no replacing performance text with audit minutes. Slide face copy can remain sparse and reviewed; talk tracks are tested by the user reading them aloud. Once the user edits a restored script aloud, that edited script becomes canonical for the slide's notes until a later explicit word-level patch.

For the shortened investor read, use a two-tier narration architecture rather than proportional compression: each slide gets a ~60-second spoken core (~130–150 words, making 15 slides roughly 12–15 minutes) plus a marked pocket of Q&A/interrupt beats. Cut whole beats from the core or move defenses to the pocket; do not thin every sentence into committee-English.

Known patch classes from the Magi deck loop include: RSI/recursive-improvement phrasing → practical reasoning surface for GAIA Phase 1; AIRIS/frontier-model claims → scoped symbolic-agent-baseline language; AGI dependency → general understanding of play; current GM wrapper `listens to the table` → tracks/advises the table; behavioral enumerations like seeks/avoids/returns/abandons/shares → what a group loves to play and comes back for; `capable of anything` / `finally deliver` → destination/fantasy-tense language; `~2%` decade-tail → qualitative decade-tail; acquisition payback-under-both-scenarios → tested/scaled only against observed LTV/CPI evidence; Wright-brothers/first-AGI close removed; and all live-vs-build tense splits preserved.

## Generalizable checks for future deck triads

Ask reviewers to challenge:

- Does this sound like founder voice or deck jargon wearing casual clothes?
- Is the copy slide-readable, or only good as a talk track?
- Are we leading with player behavior before naming the abstraction?
- Did a market proof sneak into a human problem slide?
- Are we overclaiming what is live versus build horizon?
- Is a talk track being rewritten from compressed review beats instead of minimally patched from the user's/v5 performance text?
