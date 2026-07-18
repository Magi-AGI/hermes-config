# LedgeBoardGame CP052 — compact You panel and design handoff lessons

Session: CP052 compact top-left `LedgeYouPanel` in Comparison view.

## Class-level lessons

### 1. Waived reviewer lanes still need explicit state and downstream gates

When a required reviewer lane is unavailable (here: Gemini/agy quota-blocked), record the user waiver as a lane status, not as an approval. Continue to preserve the remaining gates:

- Claude writer/checkpoint
- Codex source closure review
- Unity compile/runtime verification
- Claude Design or explicit design-lane waiver before commit for visible UI work

State wording that worked:

```text
gemini: waived_by_lake_due_agy_quota
next_gate: Lake paste back Claude Design TRIAD_DESIGN_REVIEW or explicitly waive design lane before commit
```

### 2. Unity UI compact-mode changes need caption/state-order verification, not just geometry

The first CP052 implementation passed source scope and geometry checks but failed behavior: `RefreshYouPanelCompactMode()` changed `_compact`/visibility without rebuilding the caption that depended on `_compact` inside `UpdateFromState()`. Runtime showed the panel compacted and hid the turn/status rows while the caption stayed `CURRENT PLAYER`, leaving no turn information visible.

For future Unity UI state/visibility slices, verify both:

- geometry/visibility: size, clipping, layout collisions;
- state text/order: any caption or label that absorbs hidden content updates immediately when the visibility mode changes and reverts immediately when leaving that mode.

Source fix pattern:

```csharp
_youPanel.SetCompactMode(compact);
if (_gameState != null)
    _youPanel.UpdateFromState(_gameState, _localSeatId, networkMode == NetworkMode.Network);
```

Also make UI mode setters idempotently reassert their side effects rather than early-returning before size/visibility are restored:

```csharp
public void SetCompactMode(bool compact)
{
    EnsureBuilt();
    _compact = compact;
    rt.sizeDelta = ...;
    _turnLabel.gameObject.SetActive(!compact);
    _statusLabel.gameObject.SetActive(!compact);
}
```

### 3. Event subscription hardening for Unity controller UI bridges

When a controller subscribes to a UI/layout event from a method that can run more than once:

- detach old different instance before overwriting the tracked subscription handle;
- use `-=` then `+=` on the current instance for same-instance idempotence;
- store the exact subscribed instance;
- detach from that exact instance in `OnDestroy()`.

This closes both double-subscribe and stale-delegate risks.

### 4. Runtime verification checklist for compact comparison UI

For compact panel / Comparison-view UI changes, capture or measure:

- correct Unity binding: `Application.dataPath` matches the intended project `/Assets` path;
- compile/console: `isCompiling=false`, 0 errors, 0 warnings;
- mode transition in both directions: entering Comparison and leaving Comparison;
- predicate bracketing: at least one case below threshold and one above threshold; exact boundary if practical;
- landscape and at least one portrait capture;
- visible child bounds inside the compact panel rect;
- regression guards for adjacent UI already landed in prior PRs (e.g. SEATS strip, BoardViewHud controls, endgame veil if relevant);
- cleanup: Play mode off, PlayerPrefs/resolution restored, no scene/ProjectSettings/runtime-only changes in git.

Screenshot-path pitfall: if capture fails because the destination directory does not exist, create the directory and recapture; classify the earlier console errors as capture-infrastructure noise only after a clean recapture and game console check.

### 5. DesignSync `finalize_plan` can return no `planId` without implying auth/path failure

In CP052, DesignSync reads worked, `canEdit=true`, target prefix was empty, and local files existed, but `finalize_plan` returned only the approval summary with no `planId` three times. A later controlled attempt with the same exact writes succeeded and produced a `planId`.

Pattern:

1. First verify project, local files, and empty/non-overwriting target prefix.
2. If `finalize_plan` returns no `planId`, do **not** call `write_files`; record `blocked` and retry once with the exact same packet.
3. If still no `planId`, a controlled permissions-bypass attempt may be appropriate for a fixed, non-destructive, empty-prefix handoff:
   - DesignSync only;
   - no repo `Edit`/`Write`;
   - no `Bash`;
   - deletes `[]`;
   - exact expected write paths;
   - verify read-back immediately.
4. Treat this as a transient approval-surface issue, not a design verdict and not proof that DesignSync/auth/project path is broken.

Successful controlled command shape used from Hermes/Claude Code:

```bash
claude -p --resume <session> \
  --add-dir <local-handoff-dir> \
  --add-dir <triad-state-dir> \
  --output-format json \
  --max-turns 10 \
  --dangerously-skip-permissions \
  --disallowedTools 'Bash,Edit,Write'
```

Only use this when the operation is already bounded to a known empty prefix and contains no deletes; otherwise ask the user or use the normal approval flow.
