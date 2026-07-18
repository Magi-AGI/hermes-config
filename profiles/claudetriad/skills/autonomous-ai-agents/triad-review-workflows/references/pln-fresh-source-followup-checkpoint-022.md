# PLN Fresh Source Follow-up — Checkpoint 022 Lessons

Use this as a case study for public wiki card review when the user says the prior pass still feels like the same material and asks for a genuine reread of RawData, existing wiki cards, examples, and local reference repos.

## Trigger pattern

User signals:
- “It doesn't feel like we've really done another pass…”
- asks to read RawData and local reference repos before more card edits;
- notices public UX/tooling issues that belong in future engineering backlog, not immediate card prose.

Response pattern:
1. **Pause writes.** Treat further wiki edits as blocked until a fresh source-grounded checkpoint is complete.
2. **Run a new source pass, not a cleanup pass.** Re-read RawData, current wiki card bodies, public example files, README/run instructions, and relevant local reference repos.
3. **Separate public content from engineering backlog.** Source findings that are useful but not stable public claims become backlog items, not Primer/Deep Dive prose.
4. **Route through Claude → Codex/Gemini → Claude resolution → final reviewer accept.** A `changes_required` from one reviewer controls even if the other approves.

## Source-pass details that mattered

For PLN, the useful rereads were:
- `RawData+mattermost+PLN Development` for expert explanations, curriculum hints, and future-demo ideas;
- `RawData+mattermost+LLM+PLN+chunk-2` for LLM+PLN directional use cases and type-error caveats;
- `PLN/README.md` and `PeTTa/README.md` for exact run instructions and dependencies;
- `PLN/lib_pln.metta` and public `trueagi-io/PLN/main/lib_pln.metta` for formulas/config defaults;
- `PLN/examples/*.metta` for example taxonomy and checked-in expected results;
- `pln-experimental` only as experimental corroboration, not as sole public authority for Primer theory.

Durable technique: when local execution is blocked by setup state, do not turn that into a negative rule. Use checked-in expected results as source facts and say they were **not locally reproduced**.

## Reviewer catches to encode next time

Codex blockers from this checkpoint are reusable:
- Formula paraphrases must match the formula exactly. In PLN Modus Ponens, confidence is `Ps * PQs * Pc * PQc`, not merely “both premise confidences.”
- Avoid brittle formal claims in beginner cards. “STV strength is the mode of a Beta distribution” was softened to: “STVs can be interpreted through a Beta distribution over event frequencies; strength summarizes the estimated frequency, while confidence tracks evidential weight and concentration.”
- Do not over-diagnose playground/runtime failures. A smoke test proving an import prologue returns an error does not prove the full engine/API/security root cause. Public prose should state observed behavior and the verified local run path.
- Verify exact README commands before publishing them. For PLN examples, the verified command is from the PeTTa root: `sh ./run.sh ./repos/PLN/examples/<ExampleFile>.metta`.
- Do not inject statistical assumptions into paraphrases. Replace “independent observations” with “evidential support” or “effective observation-count backing” unless independence is explicitly established.

Gemini catches from this checkpoint are also reusable:
- RawData can surface good backlog candidates such as Tower of Hanoi demos or proof-search heuristics. Keep them as future-engineering/history items unless public repo evidence supports current capability.
- Formal theory additions may be too much for a Primer; consider moving them to Deep Dive Core or an optional note.

## Public card decisions that emerged

For Primer/Deep Dive splits:
- Keep the Deep Dive Status section as the durable resource inventory.
- Add a short Primer digest only if it helps readers choose a tutorial/example path.
- Do not move all examples out of Status just because they feel tutorial-like; mirror a concise on-ramp when useful.

For playground/run-it-now claims:
- Test the exact endpoint/command.
- If playground support fails, public prose should say examples are authored for the verified local runner and do not run as-is in the current playground.
- Move playground enablement to an engineering backlog item with expected-result baselines from checked-in example files.

For discussion/provenance subcards:
- If a `+discussion` child exists but is not included in the parent, adding `{{+discussion}}` is a safe exact edit once raw body and rendered inclusion are verified.

## Backlog classification pattern

Record these outside public prose unless explicitly approved:
- sign-in redirect preserving tooltip query params after auth;
- playground runtime/library support for examples;
- demo candidates from RawData (e.g., Tower of Hanoi);
- performance heuristics mentioned in chat (e.g., most-specific-premise ordering) until public/stable.

## State and review hygiene

- Save Claude, Codex, Gemini, resolution, and final-review outputs as separate logs.
- If `state.json` schema differs from expectation (list vs dict), append in the actual schema instead of forcing a rewrite.
- Mark todos complete only after both final reviewers say `ready_for_lake: true` or after unresolved decisions are explicitly gated to the user.
