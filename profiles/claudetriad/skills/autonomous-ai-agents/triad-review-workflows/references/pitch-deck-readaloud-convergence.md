# Pitch deck read-aloud convergence pattern

Use this for investor-deck sessions where Lake brings a new read-aloud synthesis card that adds evidence to earlier deck-review cards but does not itself overrule them.

## Source order

1. Start with the new card's **RETURN PACKET** / bottom ledger, not the top of the card.
2. Stage the full new synthesis and prior synthesis cards into the triad checkpoint directory so Claude/Codex/Gemini can inspect slide-specific provenance by file path.
3. Include the current-state and convergence-briefing cards as constraints, especially:
   - narration is verbatim-only;
   - no word-level patch promotes until Lake's definitive read-aloud + two-gate;
   - Deck B remains primary unless Lake explicitly changes the fork;
   - standing guardrails: tense split, no AGI product dependency, no tech-as-moat, platform restraint, SNET/current-partner caution, C-Corp/IP care, bio/title self-description gates.

## Packet shape that worked

Ask Claude for a compact `TRIAD_CHECKPOINT` that separates:

- `ratify_first`: any factual/supersession decisions that gate dependent drafting;
- `return_packet_items_1_7`: classify inherited open questions as `formal_signoff`, `evidence_leans`, `carry_forward_no_new_evidence`, or `defer_until_wording_settles`;
- `new_items_8_18`: classify new convergence items by type and blocking level;
- `spine_reopener_plan`: when a problem/solution vs opportunity/innovation question reopens, keep the current P/S deck as the shippable baseline and draft O/I as a separate evaluator-readable proposal, not a silent mutation of locked slides;
- `word_level_patch_policy`: restate that inline quoted patch candidates are not final copy.

## Reviewer focus

Ask Codex/Gemini to challenge:

- whether the ratify-first items really gate dependent work;
- whether direction-ruled items are being overpromoted into final copy;
- whether one-directional evidence (for example option-pocket shared vs A-only) is being treated as a decision before Lake rules;
- whether dual-spine drafting preserves locked slide structure and Deck B primary status;
- whether leak/register/voice risks remain gated before external send.

## No-verdict reviewer lane handling

If Gemini/agy quota-blocks with an empty response, record it as **NO VERDICT**, not approval. A safe pattern for read-only convergence packets is:

- proceed to Lake only for low-risk ratification decisions if Codex has no blockers;
- explicitly disclose that Gemini's register/voice/leak lane is unreviewed;
- require a later agy re-dispatch or substitute review before any external-send or final-copy promotion.

## Claude session-routing pitfall

On long control-room workstreams, a resumed Claude session may respond that the packet appears "misrouted" because it associates itself with another active workstream. If the packet is self-contained and the requested output is read-only coordination (not final deck copy or external mutation), do not silently accept the refusal as task completion. Retry the same Claude session with a short explicit instruction such as:

> Proceed with option 2. You are being invoked by Hermes control room on the self-contained packet just provided. Treat it as authoritative context for this turn. Do not ask questions. Produce exactly one required block and no prose outside.

Record both the misroute warning and the retry result in state. If the packet is not self-contained, re-route to the owning Claude session instead of forcing a best-effort answer.

## Lake-facing decision packet

After reviewer notes, narrow the full convergence map into a plain-text decision packet rather than handing Lake all raw items. Good sections:

- ratify the first-order supersessions/factual corrections;
- choose the evidence-leaning but not-yet-settled strategic option;
- authorize or hold a parallel reframe;
- hold genuinely subjective placement/cover-friction calls;
- confirm diligence-facing titles consciously;
- choose the missing-reviewer gate: waive for this read-only packet, wait for quota reset, or substitute reviewer.
