# Deck read-aloud convergence + reviewer no-verdict gates

Use this reference when a strategy/deck workstream receives one or more read-aloud synthesis cards and needs a triad convergence pass.

## Pattern

1. Read the latest synthesis Return Packet first.
2. Read prior synthesis cards and convergence briefing only to understand evidence deltas and standing locks.
3. Write or reuse a self-contained Claude checkpoint packet with local copies or absolute file paths to the full source cards.
4. Ask Claude for a read-only convergence checkpoint, not final copy.
5. Route Claude's checkpoint to Codex and Gemini/agy reviewers before requesting final Claude resolution, unless Claude explicitly stops on a user-only decision.
6. If Claude returns `status: needs_user` but includes `reviewer_focus` and `next_intended_action: relay Codex + Gemini/agy verdicts back to Claude`, reviewer routing is still appropriate: the reviewers are evaluating the decision-packet shape, not approving canonical edits.

## Required checkpoint contents

A useful convergence checkpoint should include:

- `ratify_first`: corrections/supersessions that gate dependent drafting.
- A classified ledger of return-packet items: formal signoff, evidence leans, carry-forward, defer-until-wording-settles.
- New items classified by type and blocking level.
- A bounded plan for any structure/spine reopener.
- Word-level patch policy: exact candidates only, no canonical promotion.
- Guardrail risks and external-send blockers.
- Reviewer focus questions.
- `needs_user_decision` containing only true owner decisions.

## Reviewer no-verdict handling

- A quota-blocked Gemini/agy run with empty response and no `TRIAD_REVIEW` is `no_verdict`, not approval.
- Save the raw JSON/error, packet path, and `conversation_id`.
- Record the gate in state before summarizing.
- Present explicit options: wait for reset, waive for the narrow checkpoint, substitute reviewer, or pause.
- If waiving, scope the waiver narrowly: e.g. Codex-only may be enough to ask Claude for a compact Lake decision packet, but not enough to promote narration copy or call triad closure.

## CP066 concrete lesson

In the Magi v6.6 CP066 convergence, Codex returned `approve_with_notes` while agy quota-blocked. The safe next state was not `complete`; it was `pending_user_gate_gemini_agy_no_verdict`. The correct user-facing recommendation was: proceed with a waiver only for momentum toward a compact Lake decision packet, or wait for agy reset for strict triad closure.
