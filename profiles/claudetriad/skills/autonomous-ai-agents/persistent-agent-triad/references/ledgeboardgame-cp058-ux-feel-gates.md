# LedgeBoardGame CP058 — UX-feel gates for tiny Unity interaction slices

Use this reference when a Ledge/Unity slice is technically small but primarily changes interaction feel rather than correctness.

## Pattern from CP058

Context: `MultiBoardPanZoom.cs` had a one-file WIP alternative where mouse wheel zoom always affects the whole board container. Current main zoomed the hovered board when the pointer happened to be over a board, and only zoomed the whole container from margin space. Claude and Codex agreed the WIP delta was small and separable, but both noted that the decisive evidence was hands-on feel.

## Durable workflow lesson

1. **Separate source correctness from interaction feel.**
   - Source review can prove separability, private-field safety, unchanged gates, and compile risk.
   - It cannot prove whether the new gesture feels better.

2. **Package the exact behavior delta for reviewers.**
   - Include `main:` vs `WIP:` behavior labels, not just a raw diff.
   - State whether the change removes a capability, even when it fixes annoyance.
   - Ask reviewers to check hidden coupling: private methods/fields, call sites, comments, locked-mode gates, platform input branches, serialized fields, and stale WIP assumptions.

3. **For feel-first changes, prefer a user gate shaped like this:**
   - Wait for missing reviewer if process purity matters.
   - Waive the missing reviewer for a tiny slice and proceed with Claude+Codex.
   - Keep current behavior and close with no edit.
   - Or implement a local throwaway experiment first, no commit, purely for Lake to playtest.

4. **When Gemini/agy is quota-blocked, record it as `no_verdict`, not approval.**
   - Present an explicit user gate before repo edits.
   - For tiny UX-feel slices, it is reasonable to recommend a waiver or local experiment because the missing reviewer cannot substitute for Lake's hands-on test anyway.

5. **Implementation packet should include reviewer cleanup notes.**
   - If removing a branch makes a private method parameter unused, update the private signature and single call site within the same allowed file.
   - If comments mention the removed behavior, clean them in the same slice; stale comments are low-risk but easy to fix while touching the file.

## Verification checklist

For `MultiBoardPanZoom`-style interaction changes:
- `git diff --name-only` shows only the allowed file.
- `git diff --check` is clean.
- Unity console has 0 errors and no new warnings.
- Non-Comparison/Bird's-eye runtime verifies the new gesture semantics.
- Regression-check the untouched gesture: e.g. per-board middle/right drag still pans only that board.
- Regression-check locked modes: e.g. Comparison mode still suppresses wheel zoom through the existing gate.
- Lake does a hands-on feel test before commit/merge when the decision is about subjective interaction quality.
