# Deck design handoff constraints pattern

Use when uploading an investor/strategy deck preview into Claude Design after a long triad review loop.

## Why this exists

A visual designer reviewing raw HTML previews can unknowingly undo locked narrative decisions. Add a one-page `design-constraints.md` beside the deck preview and review prompt before upload.

## Include in `design-constraints.md`

- **Review posture:** text is locked, layout is open; face-copy edits route back through the triad.
- **Locked visual/content decisions:** mantra treatment, special slide structures, forbidden diagrams, required cues, and any explicit “do not reintroduce” wording.
- **Deliberate density choices:** mark slides that are intentionally sparse or intentionally dense so the designer does not “fix” them in the wrong direction.
- **Known layout debts:** name the slides where design work is wanted most; examples include team grids, tranche bars, or cover/close treatment.
- **Workflow scaffolding:** tell Design to ignore `[VERIFY]`, `[SELF-DESCRIBE]`, and similar draft chips rather than typesetting them.
- **Diligence-vs-design split:** name unresolved content/diligence blockers so Design does not treat them as visual blockers unless they affect slide credibility or clutter.

## Upload package checklist

- `design-review-prompt.md`
- `design-constraints.md`
- visible preview HTML(s)
- source draft markdown(s)
- closure/context note if needed
- `manifest.json` with paths, sizes, and hashes

Before upload, scan design-facing files for stale unsafe strings. Historical closure notes may retain stale strings as context; previews/drafts/prompts/constraints should not.

## Paste prompt pattern

```text
Please review the uploaded prefix:

handoff/<topic-version>/

Start with design-review-prompt.md, and treat design-constraints.md as mandatory constraints.

Return a TRIAD_DESIGN_REVIEW block using the schema in design-review-prompt.md. Focus on visual hierarchy, density, pacing, slide-specific layout issues, and whether production deck design should start now. Do not rewrite locked face copy or invent new claims/metrics.
```
