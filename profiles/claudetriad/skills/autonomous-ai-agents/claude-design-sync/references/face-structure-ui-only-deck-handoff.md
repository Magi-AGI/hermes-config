# Face / structure / UI-only deck handoff before narration ratification

Use this pattern when the user wants Claude Design to get the whole deck UI/layout in front of them before they ratify slide wording or narration.

## Trigger

- User explicitly defers nitty-gritty narration or slide-text review until the full slide UI is visible.
- A deck/source-of-truth package has stable structure or slide jobs, but clean final narration is not ready.
- A visually complex element (for example a graph) may need design iterations before copy locks.

## Pattern

1. Treat the handoff as **face / structure / UI-only**. Say plainly that it is not a narration handoff and not final copy.
2. Stage a new non-overwriting prefix such as `handoff/<deck>-cpNN-face-structure-ui-only/`.
3. Include a `00-READ_FIRST.md` that explains:
   - what the package is authorized to do;
   - what is explicitly not authorized;
   - source hierarchy;
   - ratification status by slide;
   - hard forbidden strings / claim guardrails;
   - consensus caveats.
4. Include a slide-map file that marks every slide as `STABLE`, `DRAFT`, or `PROVISIONAL`.
5. Include a dedicated brief for visually tricky slides. Put hard visual integrity requirements in the brief, not only in the prompt.
6. Include an open-gates / do-not-finalize file. Preserve pending markers and do not let Design treat provisional forks as settled.
7. Include a pasteable Design prompt that asks for visual layout/review only and requests a structured `TRIAD_DESIGN_REVIEW`.
8. Generate a manifest with local sizes/hashes and target paths.
9. Upload through DesignSync under the new prefix, verify exact expected paths, no extras, no deletes, and report that verification is path-presence-only unless contents were read back.

## Wording discipline

Use language like:

> This is face / structure / UI drafting and review only. Do not rewrite, finalize, tidy, or improve narration. Do not overwrite or regenerate speaker notes. Treat supplied face text as placeholder-with-meaning for layout, not copy to lock.

When a slide has an integrity caption or caveat that prevents overclaim, make it a non-negotiable face requirement, not a note. If it cannot fit legibly, instruct Design to change the visual form rather than drop the qualifier.

## Ratification discipline

Do not ratify slide text from a summary. If the user or a parallel reviewer says a triad summary is encouraging but the actual text must be reviewed side-by-side first, record that as a process gate:

- draft may go to Design for UI;
- source-of-truth export waits for actual text review and user ratification;
- clean narration package waits until variants/pending markers are closed.

## Speaker-notes stale-fork trap

Visual-only deck forks often inherit speaker notes from the parent deck. If the parent predates the latest narration/source-of-truth decision, a face/structure/UI pass can look correct while the notes layer silently reverts removed wording.

For deck workflows where the user expects the next visible deck version to include the latest changed narration, **do not strip or suppress narration as the default fix**. Instead:

1. Treat changed narration as part of the next deck-version contract: if a line was changed/removed in the latest authoritative source, the next deck shown to the user must contain that changed version in the speaker-notes layer unless the user explicitly chooses a notes-hidden review artifact. Frozen/untouched notes are not a user-ready state.
2. Before telling the user an artifact is ready for visual review, run the **Lake-readiness audit** across every layer: notes diff vs latest ratified/provisional source, face diff vs the rulings ledger, hidden metadata/attributes, banned strings, register, number provenance, and open gates. Do not rely on remembered banned-line checklists.
3. Audit both **presence and absence**: verify the replacement/current text is present and every retired line it supersedes is absent. A half-applied fix where the new line appears but the old line remains is still blocking.
4. If narration is still open/provisional, preserve it with explicit `OPEN` / `PENDING LAKE` markers in the notes rather than reverting to an older parent-deck note.
5. Open forks must be both visibly chipped and enumerated in the handoff note as open. Do not let a chip stand in for a ruling. If an artifact embodies one option of an open fork, state that explicitly.
6. If multiple adjacent notes are stale together (for example S1-S6 all still inherit a parent deck's pre-ratification notes), classify it as a **fork-inheritance leak**, not independent per-slide mistakes. Fix order: rebase the affected notes range from the live source of truth first, then audit slide-specific face bugs/ruling propagation. Do not spend review energy hand-patching one stale note while the deck is still inheriting an obsolete notes layer.
6. In HTML/Design decks that store notes in attributes such as `data-speaker-notes`, treat stale notes as stale metadata too; fixing the note text should update the visible notes and hidden attribute together.
7. In every checkpoint that sends the user to an artifact, state explicitly which layers were verified and unchecked: slide order, face copy, speaker notes, alt text/aria/metadata, forbidden strings, retired-string absence, register, number provenance, and open gates.
8. Treat `speaker notes left untouched` as a **deferred-risk condition**, not a clean result, whenever the user can see those notes in the hosted/design UI.

### Magi S11 lesson

If the team slide fork is open, do not render the nameless capability layout as settled. The current Lake ruling closes S11 as **named team, minimal-bio format**: names plus one-line capability fits, Alex as CTO plain, capability-fit framing inside the named form, no resumes.
6. For recurring reversion symptoms, compare against previous deck versions too, not only the latest text source; face-copy regressions such as removed team-member rows can be introduced by design/layout forks even when narration is untouched.

## DesignSync permission pitfall

If print-mode `finalize_plan` is blocked after read-only preflight proves the exact prefix is empty, and the user has explicitly authorized the exact external write scope, resume the **same Claude Code DesignSync session** with `--permission-mode bypassPermissions` and the exact same file map. Re-list the prefix first; if any target exists, stop as conflict. Then write and run a fresh read-only verification session.
