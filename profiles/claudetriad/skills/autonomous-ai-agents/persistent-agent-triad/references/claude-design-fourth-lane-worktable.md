# Claude Design fourth-lane worktable loop

Use this reference when a UI, UX, deck, or visual artifact workstream needs Claude Design in addition to Claude Code + Gemini + Codex.

## Durable pattern

Claude Design is a **visual/product-design review lane**, not the compile/runtime/source authority.

Recommended loop:

1. Claude Code implements or captures real artifacts from the actual runtime/source of truth.
2. Hermes packages screenshots/previews, README, manifest, and a design-review prompt.
3. Hermes uploads or verifies the packet in the Claude Design project via DesignSync when available.
4. Lake or hosted Claude Design runs the design review and pastes the result back.
5. Hermes records the design verdict as a checkpoint and relays blocking/nonblocking findings back to Claude Code alongside Gemini/Codex review.
6. Claude Code resolves or implements; Gemini/Codex review source/runtime risk; Claude Design reviews visual quality again after new screenshots.

## What Claude Design should review

Ask for:

- hierarchy and scan order;
- density / breathing room;
- typography and legibility;
- accessibility and hit-target concerns;
- visual consistency across states;
- mobile/portrait fit;
- whether deferred polish should block merge;
- design-system / brand fit;
- whether the artifact feels intentional rather than merely clamped/fixed.

Do not ask Claude Design to determine Unity compile/runtime truth, PlayerPrefs cleanup, branch cleanliness, or CI correctness.

## Handoff packet shape

Local staging directory should contain:

- `README.md` — PR/task context, what has already been verified, known deferred items;
- `design-review-prompt.md` — required `TRIAD_DESIGN_REVIEW` schema;
- `manifest.json` — project ID, target prefix, file sizes/hashes;
- `screenshots/` or `previews/` — actual runtime captures or visible artifacts.

Use non-colliding prefixes such as:

```text
handoff/<workstream>-<checkpoint>-<date>/
previews/<workstream>-<checkpoint>-<date>/
```

## Design review schema

```text
TRIAD_DESIGN_REVIEW
reviewer: Claude Design
verdict: approve | approve_with_notes | changes_required | blocked
visual_blocking_issues:
  - ...
visual_non_blocking_issues:
  - ...
hierarchy_density_accessibility_notes:
  - ...
design_system_or_brand_fit:
  - ...
recommended_visual_verifications:
  - ...
questions_for_claude:
  - ...
END_TRIAD_DESIGN_REVIEW
```

## Worktable and dirty-worktree lesson

When a follow-up touches Unity UI with a running Unity MCP relay:

- Prefer the original Unity worktree if that is the path the editor/MCP relay is bound to; a clean sibling `git worktree` can break screenshot truth because Unity remains attached to the original path.
- If the original worktree is dirty, ask Claude Code for a read-only ownership/worktable checkpoint before writing.
- Split clean targets from dirty-owned targets. Example: a setup portrait grid fix in a clean `LedgeSetupPanel.cs` can proceed with scoped staging, while practice HUD overlap is blocked if its owner files are already dirty/untracked.
- Stage only explicit intended paths. Verify `git show --name-status` after commit so unrelated dirty files did not enter the branch.

## Merge and follow-up gating

A pasted Claude Design verdict like “approve to merge; follow-up X/Y” is enough to record the design lane as approved, but merge still requires explicit user approval. After merge, record:

- PR state and merge commit;
- local/remote branch status;
- whether unrelated dirty files remain;
- design-approved follow-up priorities.

For the next pass, create a fresh checkpoint packet that names Claude Design’s follow-up priorities and asks Claude Code to choose a safe workspace strategy before implementation.
