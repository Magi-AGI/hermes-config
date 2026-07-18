# Deck read-aloud decision application: compact gates, no-verdict lanes, closure review

Use this reference for pitch/deck read-aloud convergence checkpoints where Lake approves a compact decision packet and the triad must convert it into draft/proposal artifacts without promoting canonical copy.

## Pattern

1. **Record Lake's decision as a scoped ratification, not a final text approval.**
   - Separate `accepted_for_dependent_drafting` from `canonical_promotion`.
   - Explicitly preserve: no wiki/PPTX/Design/source-of-truth edits; all wording remains pending Lake's verbatim narration pass + two-gate.

2. **Treat provisional baselines differently from closed rulings.**
   - If reviewers say “current baseline is late” or “provisional keep,” do not rewrite that as a final recommendation.
   - Phrase as: baseline/current working position, but Lake call remains open.
   - When a placement choice can move a slide in both spines, state that it is not a spine fork.

3. **After Lake ratifies the compact path, send Claude a read-only application packet.**
   Required packet shape:
   - accepted decisions and still-open gates;
   - hard guardrails;
   - request for P/S baseline candidate package;
   - request for separate O/I evaluator-readable skeleton;
   - request for Alison/team briefs;
   - explicit non-promotion language.

4. **Review corrected packages for silent structure drift.**
   In CP067, Codex caught two important blockers after Claude applied Lake's ratified path:
   - O/I skeleton omitted invariant slides S5 Fundamentals and S6 What's Running from the all-slide map.
   - GAIA/tooling was placed under S7 Content instead of S6 What's Running.

   The durable check is: an evaluator-readable proposal must map the whole deck, not just the forked slides. If the rule says “only S2/S3/S7 fork,” the packet should list every other slide as shared/invariant.

5. **Run blocker-clearance review after Claude fixes `changes_required`.**
   - Do not treat Claude's self-correction as closure.
   - Send a narrow closure packet containing the prior review and corrected resolution.
   - Ask the reviewer to clear only the named blockers unless the correction introduces new ones.

6. **Quota-blocked reviewer lanes remain no-verdicts.**
   - Save raw agy JSON and conversation_id.
   - Record `no_verdict`; do not count as approval.
   - If the user waives the lane, scope the waiver narrowly: e.g. “decision-packet momentum only,” not final copy or publication.

## Deck-specific review checklist

- Deck B / P-S remains primary until Lake explicitly changes the fork.
- O/I is a separate evaluator-readable proposal, not a hidden mutation of Deck B.
- Every slide is mapped; only named fork slides fork.
- All wording candidates are marked pending Lake verbatim pass.
- Provisional baselines remain open gates.
- External-send blockers are preserved.
- Register/leak lane items remain queued if agy has no verdict.
