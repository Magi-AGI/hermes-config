# Deck visual self-inspection handoffs

Use this reference when staging a Claude Design handoff for a deck cleanup or visual-polish pass.

## Core lesson

Do not make Claude Design merely execute a Hermes/Claude fix list. For decks, especially investor decks, the Design lane should inspect the rendered artifact itself before changing it.

A good handoff asks Design to:

1. open or inspect the current source deck;
2. review a contact sheet for the whole deck;
3. review individual slide PNGs for dense or high-risk slides;
4. compare against the preferred visual reference;
5. identify legibility, hierarchy, density, diagram, and placeholder-looking issues;
6. implement the scoped cleanup while preserving locked strategy and claim decisions;
7. report what it found and what it changed.

## Package contents

For deck cleanup, stage these files under a non-colliding `handoff/<topic>/` prefix:

- `source/<deck>.pptx` or the exact editable source artifact;
- `visuals/contact_sheet.jpg`;
- `visuals/slide_01.png` through the final slide;
- `visual_references/<preferred_style>.jpg` clearly marked as the primary chrome/style reference;
- other prior contact sheets only if clearly labeled as comparison material;
- `design_constraints.md` for locked decisions and do-not-regress terms;
- `cleanup_brief.md` for slide-by-slide cleanup items;
- `handoff_prompt.md` for the paste-ready Design instruction;
- `manifest.json` with file hashes and local staged status.

## Prompt requirement

Include a section like:

```text
First step: do your own visual inspection.
Before implementing the cleanup list, inspect the supplied contact sheet and individual slide PNGs yourself. Identify legibility problems, crowded slides, weak hierarchy, diagram confusion, placeholder-looking visual elements, visual-lineage drift, and any slide that needs more design attention. Then implement the scoped cleanup while preserving locked content decisions.
```

## Pasteback schema

Ask Design to return a block with at least:

```text
TRIAD_DESIGN_BUILD
artifact_path: ...
artifact_title: ...
slide_count: ...
chrome: ...
visual_inspection_findings:
  - ...
changes_applied:
  - ...
deviations:
  - ...
notes_not_honored:
  - ...
remaining_visual_issues:
  - ...
END_TRIAD_DESIGN_BUILD
```

## Guardrails

- A visual self-inspection can find layout and legibility fixes, but it cannot reopen locked strategy, terminology, financing, or claim-safety decisions.
- Preferred visual references must be named as preferred. Otherwise Design may average the references or drift back to the most recent/loudest artifact.
- Comparison decks should be labeled as comparison-only when they contain stale visuals or claims.
- Do not upload after staging unless the user explicitly approves the external write scope.
