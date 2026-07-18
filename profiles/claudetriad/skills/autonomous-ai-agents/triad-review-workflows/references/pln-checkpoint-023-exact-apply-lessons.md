# PLN Checkpoint 023 Exact-Edit Apply Lessons

Use this as a compact pattern for Hyperon Wiki card follow-ups after Lake accepts reviewer recommendations and says to proceed.

## Trigger

A prior source/review checkpoint has converged, the user accepts the recommended decisions, and the next step is a small exact edit packet across existing wiki cards. In this session the cards were the PLN Primer plus Deep Dive Core and Status subcards.

## Durable workflow lessons

1. **Convert accepted decisions into an exact edit packet before writing.**
   - Route the user decision to Claude with the accepted Q/A defaults, the current raw target snippets, and reviewer constraints.
   - Require exact `old_string`/`new_string` pairs and a verification plan.
   - Keep Claude read-only; do not let it write the wiki.

2. **Run adversarial exact-edit review, not another broad source review.**
   - Codex focus: old-string uniqueness, math correctness, public wording safety, HTML escaping, and ready-to-apply status.
   - Gemini focus: omissions/coverage, public clarity, stale or harmful claims, and ordering.
   - Treat `approve_with_notes` as apply-ready only when notes are non-blocking; incorporate cheap safety fixes before writing.

3. **Always preflight exact old-string counts.**
   - Before any wiki write, fetch live raw card content and require each `old_string` to match exactly once in its target card.
   - Abort if any match count is not 1. This catches accented-name/mojibake mismatches and stale live content.
   - Apply edits to projected in-memory card bodies in packet order, then update one card at a time with backups.

4. **Apply reviewer notes as content-safe normalizations.**
   - Replace stale public wording like `current HEAD` with dated review phrasing such as `source reviewed 2026-07-06` when source links are implementation-specific.
   - Correct verification text to the actual card name (`PLN Primer+discussion`, not an old tutorial alias).
   - Normalize code-block indentation and HTML escaping (`&lt;ExampleFile&gt;`, `&amp;&amp;`) before writing.

5. **Keep public prose conservative.**
   - Do not cite Mattermost/RawData or internal checkpoint/log paths in public cards.
   - Do not say checked-in expected outputs were locally reproduced unless they actually were.
   - For playground/runtime notes, state observed facts only: e.g. PeTTa-authored examples do not run as-is in the current wiki playground and the import prologue returns an argument-form error. Do not overdiagnose the internal runtime/API/security cause.

6. **Post-write verification needs both raw and rendered checks.**
   - Raw MCP checks: required additions present, forbidden/stale phrases absent.
   - Rendered browser/DOM checks: headings, code blocks, discussion inclusions, link labels, and list entries display as intended.
   - Verify forbidden text explicitly: e.g. no `current HEAD`, no `STV strength is the mode`, no `independent observations`, no excluded example such as `Direct.metta`.

## Concrete checks from the PLN run

- Preflight confirmed all eight old strings matched exactly once.
- Updated three cards: Primer, Deep Dive Core Mechanisms, Deep Dive Status and Resources.
- Rendered Primer verification confirmed:
  - More examples section rendered.
  - PeTTa/playground note rendered with `argument-form error`.
  - `{{+discussion}}` resolved to the existing review-provenance child card.
  - Old `does not yet bundle` wording was gone.
- Rendered Deep Dive verification confirmed:
  - Formal STV/Beta intuition rendered in Core, not Primer.
  - Modus Ponens formula displayed as:
    - `strength:   Ps * PQs + 0.02 * (1 - Ps)`
    - `confidence: Ps * PQs * Pc * PQc`
  - Resource-bound defaults rendered in Status.
  - `RavenInduction` and `DeductionRevision` were present; `Direct.metta` was absent.

## Pitfalls to avoid

- Do not let exact edit packets proceed directly from Claude to wiki writes; reviewer old-string/math/publication review is still valuable even for small edits.
- Do not trust local apply reports alone; rendered Decko output can differ from raw stored HTML.
- Do not use public card prose to memorialize internal triad artifacts or RawData discovery paths.
- Do not treat a playground smoke-test failure as proof of a specific root cause unless the source/runtime path was actually inspected.
