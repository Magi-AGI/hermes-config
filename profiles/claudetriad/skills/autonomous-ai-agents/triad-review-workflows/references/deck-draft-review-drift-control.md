# Deck Draft Review Drift Control

Use this when a triad loop is drafting or revising an investor/strategy deck.

## Lesson

Reviewer fixes can create structural drift. A revision that resolves line-level issues is not acceptable if it changes locked slide titles, slide jobs, slide count, or A/B constant/fork boundaries.

In the Magi checkpoint 049 deck-tail pass, Claude v2 fixed several reviewer comments but re-architected the locked tail:

- Market became Why Now.
- Capital Ladder became Capital Efficiency.
- Ask & Use of Funds became a non-numeric ask.
- Some fork-slide titles drifted from the requested I/II/III structure.

Hermes correctly rejected v2, wrote a strict v3 correction packet, inlined the v1 draft so Claude did not need file tools, and asked for only the targeted fixes. v3 then passed Codex/Gemini closure.

## Pattern

1. Before routing a revision, list the locked headings/order and the allowed changes.
2. Tell Claude explicitly: start from the last structurally valid draft and apply reviewer fixes only.
3. After a revision, machine-check:
   - slide counts;
   - exact headings/order;
   - shared-tail purity / A-B constant boundaries;
   - required replacement phrases;
   - absence of forbidden face-level claims.
4. Treat exact forbidden-phrase hits in guardrail/change-log notes differently from hits in face copy or talk track.
5. If a child session tries to use tools in a one-turn/no-tools drafting call, rerun with the source draft inlined instead of raising max turns blindly.
6. Send a narrow closure-review packet after any blocking reviewer issue is resolved. Do not mark user-ready until the reviewer that blocked either approves or has no blockers.

## Packet language that worked

Use direct language such as:

> v2 is void. It re-architected locked slides. Start from v1 and apply the reviewer fixes below ONLY. Do not re-architect the deck.

Then enumerate exact headings and exact substitutions.
