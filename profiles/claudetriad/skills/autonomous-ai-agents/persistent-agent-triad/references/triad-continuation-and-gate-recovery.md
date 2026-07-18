# Triad continuation and gate-recovery pattern

This reference captures lessons from the Desktop Session Backend Isolation implementation loop where Claude, Codex, and Gemini were maintained as continuous sessions across many packets.

## Preserve the same sessions

When the user asks for a triad, do not treat each packet as a disposable one-shot. Keep resuming the same Claude writer session and the same Codex/Gemini reviewer sessions. This lets each agent retain architectural context and prior critiques.

If the user corrects you with “each session should be continuous, not reopened,” update the active packet and state file with the concrete session IDs and explicitly say future packets will resume them.

## `error_max_turns` recovery

For long Claude writer passes:

1. If Claude exits with `error_max_turns`, do **not** finish the code in Hermes.
2. Send a continuation packet to the same Claude session with:
   - unchanged scope,
   - current acceptance criteria,
   - any partial signals Hermes observed,
   - the instruction to produce the required `TRIAD_CHECKPOINT`.
3. If repeated continuations still hit `error_max_turns`, run Hermes control-room verification on the current tree.
4. Then send a **no-tools checkpoint-only** packet to the same Claude session:
   - include verification results,
   - forbid file reads/edits/commands,
   - require `status: complete | blocked | needs_review`.
5. If Claude returns `needs_review`, route a narrow finish packet to Claude. Do not infer completion from passing baseline tests.

## Gate-open pattern

When reviewers approve with only a small substrate hardening note:

1. Ask Claude for a read-only gate resolution.
2. If Claude says the note is pre-gate, route a focused writer pass before opening the gate.
3. After implementation, run Hermes verification.
4. Route a lightweight confirmation to the persistent reviewers if the contract shape changed.
5. Only then record a gate-ready checkpoint with hard acceptance criteria copied forward verbatim.

## Acceptance criteria should travel forward

For milestone packets, copy hard-gate criteria forward, especially reviewer-demanded invariants. In the Desktop Session Backend Isolation loop these included:

- confirmed teardown for every restart/stop/recovery/reopen path;
- fail-closed reservation-before-spawn;
- no recordless survivors on conflict/write failure;
- session backends must not duplicate stdio MCP stacks;
- no full JSON-RPC param logging when params can contain broker tokens;
- no tokens in argv, registry, or sidecar metadata.
