# LedgeBoardGame CP051 WIP re-triage and reviewer quota gate

Use this as a concrete pattern for post-merge Unity WIP re-triage after several narrow PRs have already landed from an older dirty branch.

## Situation

After CP050, `main` was current and clean except intentionally untouched `kit-import/` and `kit-import-v6/`. Two old local branches remained:

- `wip/ledge-current-hud-state-cp035`
- `feat/ledge-practice-hud-overlap-cp036`

The old feature branch contained a cherry-picked HUD-overlap fix that had already landed as PR #5, plus the stale WIP base. A plain `git diff main...branch` still made the branch look large because the merge-base predated many already-merged PRs.

## Key triage technique: residual tree diff, not only merge-base diff

When old WIP branches survive after several PRs, run both:

```bash
git diff --stat main...old-branch
git diff --name-status main...old-branch
```

and the more important current-tree residual comparison:

```bash
git diff --stat main old-branch
git diff --name-status main old-branch
git diff --summary main old-branch
```

The residual tree diff shows what the old branch would actually change relative to current `main`. This prevents resurrecting obsolete code that was already replaced by later PRs.

## CP051 classification pattern

Ask Claude for a read-only `TRIAD_CHECKPOINT` that classifies every residual into:

- `obsolete_or_landed` — already merged or superseded by newer PRs;
- `residual_candidates` — still potentially valuable and reachable;
- `stale_or_reject` — would regress current main or introduces unrelated drift;
- `recommended_next_slice` — one narrow next branch from current `main`.

For the LedgeBoardGame CP051 case, Claude found:

- old `BoardThumbStrip`, `BoardViewHud`, and `LedgeEndOfGamePanel` hunks were stale and would regress PRs #5–#9;
- package/project-settings drift was unrelated and should not ride a UI slice;
- `LedgeTakebackPrompt` had definitions only and no call sites, so it was unreachable UI and should be deferred until server-side consent propagation exists;
- the best next slice was compacting `LedgeYouPanel` in Comparison view, re-derived on current `main`.

## Reviewer refinement pattern

Codex approved the triage with notes that became CP052 guardrails:

- do not import WIP files wholesale;
- keep current wedge-dot identity behavior unless the user explicitly widens scope;
- explicitly exclude `_wedgeDot` → `_skinChip`, `MakeWedgeDot` → `MakeSkinChip`, `GetCircleSprite` removal, `LedgePalette` removal, and skin-chip outline/accent behavior;
- add `LayoutChanged` unsubscribe lifecycle protection rather than copying WIP's no-unsubscribe pattern;
- recompute compact mode after game-state updates, not only after layout events.

When reviewers add implementation guardrails to a triage plan, route them back to Claude for a `TRIAD_RESOLUTION` before asking the user to proceed.

## Reviewer lane quota/capacity gate

In CP051, the agy Gemini lane returned a quota error with an empty response:

```text
Individual quota reached ... resets in ~157h
```

Treat this as a reviewer-dispatch failure, not a review verdict. Do not silently proceed on Claude+Codex alone. Have Claude produce a gated recommendation with visible plain-text options, for example:

- waive Gemini for this small slice and proceed;
- wait for quota reset;
- substitute a third adversarial reviewer;
- pause the workstream.

Record the failed `conversation_id`, error text, and that no Gemini verdict exists in state/checkpoint artifacts.