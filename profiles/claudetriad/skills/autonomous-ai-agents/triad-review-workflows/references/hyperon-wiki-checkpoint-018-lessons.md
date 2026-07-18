# Hyperon Wiki Checkpoint 018 Lessons — Exact Edit Packet Review

Use this as a concrete pattern for public wiki card finalization when a card has prior discussion comments and brittle implementation-status claims.

## Situation

Checkpoint 018 continued the WS5 PLN Deep Dive / Primer family after the Primer update had been applied. The Deep Dive structure was largely sound, so the triad chose a light cleanup/validation packet rather than a major restructure.

Key target cards:

- Parent Draft: `Hyperon AI Algorithms+PLN (Probabilistic Logic Networks)+PLN Deep Dive`
- Child: `+Status and Resources`
- Child: `+Core Mechanisms and Inference`
- Child: `+Design History and Implementation`
- Child: `+discussion`

## Durable workflow lessons

1. **Separate content-side resolution from discussion-thread closure.**
   - A public card edit can resolve the content problem behind a `+discussion` comment while the original comment remains visible.
   - In Lake/user packets, say “content-side resolution” unless the user separately approves a public discussion reply.
   - Do not edit `+discussion` as part of the content fix unless exact reply text is approved.

2. **Remove brittle current-status specifics rather than moving them unverified.**
   - Codex correctly blocked moving `~14 rules` / `commit 7ffce05` into Status without fresh source verification.
   - Safe resolution: remove numeric/commit specifics from the parent and keep stable framing (`pln0.9 rule surface`) only if it is already the card’s named status surface.
   - Do not update `+last_verified` when merely deleting brittle text; update it only after a fresh implementation-status verification pass.

3. **Case-sensitive URL checks matter for GitHub examples.**
   - `toothbrush.metta` returned 404 while `Toothbrush.metta` returned 200.
   - Verify both blob and raw URLs when diagnosing tutorial/example links.
   - Patch the minimal href casing when link text is otherwise correct.

4. **HTTP 200 is not semantic sufficiency.**
   - A repo page returning 200 proves it exists, not that it explains the label’s promise.
   - If a comment says a link “does not lead to any page,” HTTP 200 may close the broken-link part; if the label promises an explanation, inspect the target description too.

5. **Reviewer notes can require local packet edits even when verdicts approve.**
   - Codex returned `approve_with_notes`, but the Lake packet still needed wording fixes to avoid overclaiming.
   - Route the notes back to Claude for `TRIAD_RESOLUTION`, then patch the local review packet before presenting it.

## Exact-edit quality gates

Before presenting to Lake/user:

- Use `find_in_card` or equivalent to confirm each `old_string` matches exactly once in the current raw card.
- Verify URLs immediately before authoring the packet.
- Confirm proposed public `new_string` contains no RawData, Magi Archive, local file paths, checkpoint IDs, session IDs, or triad process language.
- Make reviewer focus explicit: old-string uniqueness, semantic minimality, whether rejected optional edits are acceptable, and whether `+last_verified` should remain unchanged.

## Packet language patterns

Preferred:

- “Content-side resolution of all three comments; a discussion-thread reply, if wanted, is a separate Lake decision.”
- “Do not update `+last_verified`; this is wording/link cleanup, not implementation re-verification.”
- “Inspected for this checkpoint’s brittle-claim scope; full audit deferred.”

Avoid:

- “Comment resolved” when the public discussion thread still contains the original comment.
- “No rule count or commit hash appears in the card family” if the `+discussion` comment itself still quotes that text.
- Treating a successful HTTP request as proof that a repo/example is pedagogically adequate.
