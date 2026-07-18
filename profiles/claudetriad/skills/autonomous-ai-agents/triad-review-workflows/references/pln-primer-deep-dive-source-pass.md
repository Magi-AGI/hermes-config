# PLN Primer / Deep Dive Source-Pass Case Study

Use this reference when a wiki card family includes both a beginner on-ramp (`Primer`, `Tutorial`) and an expert `Deep Dive`, especially for technical topics like PLN where existing expert/tutorial material may already exist.

## Trigger pattern

A user asks to organize a Deep Dive and Primer in parallel, or notes that the Primer should not only reflect current agent/editorial intuition but also existing on-ramp materials: tutorials, examples, expert explanations, publication introductions, transcripts, or repo examples.

## Key lesson

Do **not** settle a Primer outline solely from a good-sounding agent synthesis. Treat the Primer as a source-grounded editorial artifact. First run a documented on-ramp source pass, then decide what belongs in Primer vs Deep Dive vs Status/Resources vs publication cards.

## Recommended workflow

1. **Read current card state**
   - Primer / Tutorial card if it exists.
   - Deep Dive parent and child/subcards.
   - Index card and discussion cards; comments may predate the current Primer/Deep Dive split.

2. **Preserve user and reviewer notes verbatim in the next packet**
   - If the user says to search broader sources before settling the outline, quote that directive in the packet.
   - If a human reviewer asked for a high-level explanation or flagged broken example links, include those comments explicitly.

3. **Run a source-discovery pass before final outline**
   Search/read, in order:
   - Public repo examples and tutorial directories.
   - Existing RawData cards with tutorial/example/on-ramp terms.
   - Publication introductions and abstracts.
   - Study group / transcript / Mattermost expert explanations.
   - Legacy wiki/tutorial surfaces, checking imported RawData first; live-fetch only if in scope.
   - Local archive findings from prior ingestion or pilot passes.

4. **Map source to destination**
   For every useful source snippet/example, classify:
   - `Primer`: intuitive, newcomer-friendly, can be followed without formal notation.
   - `Deep Dive`: rules, formulas, MeTTa syntax, implementation behavior, technical caveats.
   - `Status/Resources`: commit SHAs, rule counts, repo state, current implementation status.
   - `Publication card`: claims that depend on the context of a specific paper.

5. **Reviewer loop**
   - Send Claude's proposal to Codex/Gemini.
   - Treat any `changes_required` as controlling.
   - Verify load-bearing reviewer claims directly when possible (paths, HTTP status, card existence, anchor targets).
   - Send a resolution packet back to Claude before presenting consensus.

6. **Gate writes**
   - No card writes until Lake approves exact snippets or a precise edit packet.
   - If reviewers surface policy choices, present compact choices rather than choosing silently.

## PLN-specific lessons from Checkpoints 014–015A

- The current PLN Primer draft was readable, but triad consensus was that it must remain provisional until the broader source pass is done.
- Anna's comments were on `PLN Deep Dive+discussion`, not on the Index. The first comment asked for a high-level PLN explanation; the later Primer draft may already satisfy that. The second comment flagged Toothbrush/pln-experimental broken-link problems, so do not route Toothbrush into Primer just because it is pedagogical.
- Do not treat an Index card as a blocker when it is only a transclusion/navigation scaffold. Fetch it and its discussion path, but if the discussion card does not exist and the substantive comment is on a child card, resolve against the child card and keep Index edits off-limits except approved link-only fixes.
- Keep the routing vocabulary aligned with the user's approved buckets. In 015A, reviewers correctly rejected an invented `Tutorial` bucket; examples had to be mapped to Primer / Deep Dive / History / Status-Resources / Publication-card / exclude / deferred.
- Broken example links can hide recoverable source material. The Toothbrush example was recoverable at `trueagi-io/PLN/examples/Toothbrush.metta`; the old/PLN3-style public URL returned 404. Treat recovered examples as routing decisions, not automatic Primer inclusions.
- If reviewers return `changes_required`, run the missing reads/HTTP/card checks yourself before asking Claude for a corrected resolution. In 015A this meant reading `Direct.metta`, `DeductionRevision.metta`, `Smokes.metta`, and `RavenInduction.metta`, locating Anna's actual comment, and verifying the public AITP PDF.
- Public presentation sources discovered through RawData need two-step verification: cite the public/original URL, and downgrade any slide/figure claims that text extraction or visual inspection did not actually verify. In 015A, the AITP-25 PDF was public and citable, but no local `.tex`/figure source was verified, so claims about exact diagrams had to be softened.
- Keep brittle details such as commit SHAs, rule counts, and current repo status out of Primer and out of the Deep Dive introduction. Put them in Status/Resources with last-verified framing, or omit them.

## Example reviewer focus questions

- Which existing examples are beginner-readable enough for Primer?
- Which examples require MeTTa syntax or rule mechanics and therefore belong in Deep Dive?
- Does the index card need a short orientation paragraph too?
- Are private RawData/transcript sources allowed only for paraphrase, or should public sources be preferred for Primer prose?
- Are legacy wiki tutorial pages already imported as RawData, or should a live fetch be authorized?

## Output shape for the next checkpoint

Produce a source-pass checkpoint with:

- Per-source findings: candidate Primer content, candidate Deep Dive content, exact example/source URL, and source/publicness notes.
- Best existing expert "what is X" sentence(s).
- Resolved Primer outline with source mapping for each section.
- Deep Dive restructure spec with anchor/TOC audit.
- Any index-card orientation recommendation.
- Remaining Lake decisions before writes.
