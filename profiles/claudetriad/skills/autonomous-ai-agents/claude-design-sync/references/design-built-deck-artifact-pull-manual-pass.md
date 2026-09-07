# Design-built deck artifact pull, local runnability, and manual-pass routing

Use this when Claude Design returns a `built` / `built_with_notes` deck artifact and the control room needs to prove it is safe for Lake's manual review.

## Trigger

Claude Design pasteback includes a generated artifact path/title, slide count, and a build verdict. Treat that pasteback as an official design-lane result, but not as proof that the remote file can be opened, that it contains all expected slides/notes, or that the local copy will run.

## Read-only pull sequence

1. Record the pasted `TRIAD_DESIGN_REVIEW` verbatim as a checkpoint artifact.
2. Use Claude Code DesignSync read-only only: `get_project`, `list_files`, `get_file`. Require an action ledger stating no `finalize_plan`, no `write_files`, no `delete_files`, and no remote modification.
3. Pull the generated HTML by exact remote path and write it to a local checkpoint folder. Record byte count, SHA-256, title, line endings/encoding if practical, and whether `get_file` reported truncation.
4. Parse the HTML structurally, not by eyeballing the pasteback:
   - title exact;
   - `<section>` count;
   - slide labels/counters contiguous;
   - every section has `data-speaker-notes` when notes are expected;
   - required subtitle/mantra/locked lines present in the intended face or notes layer.
5. If the HTML is not standalone, pull exact sibling runtime assets next. Typical deck dependencies are `deck-stage.js`, background SVG/PNG assets, and favicon. Place them beside the HTML and record byte counts, content types, hashes, and `truncated` flags. Do not call the local copy runnable until these dependencies are present.
6. Open the local artifact in the Hermes preview pane when possible and read back the visible text/current URL. This proves the app can load the local file and that deck routing (`#1`, counters, etc.) is at least alive. Pixel-level layout still remains a human/manual gate.

## Static scan pattern

Run a face/notes-aware scan over the pulled HTML, not just raw regex over the whole file:

- prohibited/stale claims and numbers across raw HTML;
- layer-specific counts for face vs speaker notes;
- known allowed exceptions (for example a project name in notes only, or a negated risk phrase);
- required positive anchors (`AI Director`, bridge ask, subtitle, mantra, etc.);
- metadata vs deck-copy distinction.

Classify exceptions narrowly. Example from CP163: a single em dash in the `<title>` browser-tab string did not violate the no-em-dash deck-copy rule because face copy and speaker notes had zero em dashes. A notes-only `GAIA` mention was acceptable because face copy had zero `GAIA` hits and the sentence explicitly negated a shipped/autonomous claim.

## Markup false negatives

Literal string search can miss rendered text when the deck splits tokens across child elements. Example: `~90<span class="u">%</span>` renders as `~90%`, but a literal `~90%` scan over extracted text can report zero hits. When a scan result contradicts the design pasteback, inspect the HTML context or rendered preview before calling it a failure.

## Manual-pass handoff

A clean static scan is not final approval. Route the built artifact to Lake as `manual-review-ready`, not `canonical`, `locked`, or `investor-send`.

For deck builds, produce a short manual-pass checklist ordered by judgment risk, not slide number. CP163's useful order was:

1. newest/least-tested subtitle or headline line;
2. claim-strength badges and row qualifiers;
3. headline metric plus adjacent qualifier proximity;
4. critical terminology and claim qualifier chips;
5. dashed/ghost/future-state containers that must visually read as not shipped;
6. ask/ladder figures and unpriced future rungs;
7. overall visual lineage and slide-count fit.

## Export gate

If Lake ratifies the built artifact, request standalone HTML and PPTX only after that ratification. Audit those exports separately. A standalone bundle inlines/runtime-packs assets differently, and PPTX uses a different render path; neither inherits the original HTML's clean scan automatically.

If Lake asks for edits, collect them into one focused edit list for Claude Design. Re-engage Codex/agy only when an edit changes a claim, metric, qualifier, or strategy position; pure visual or typographic edits can stay in the Design lane.
