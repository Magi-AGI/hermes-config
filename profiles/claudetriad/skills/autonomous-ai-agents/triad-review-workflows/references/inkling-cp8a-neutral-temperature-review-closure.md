# Inkling CP8a neutral-temperature review closure lessons

Use this reference for Unity simulation triad checkpoints where source changes span the game repo plus local Unity package dependencies.

## Durable lessons

- Treat temperature baseline work as a multi-layer invariant, not a single knob change. If `neutralTemperature` becomes the relaxation/clear target, keep a separate `minTemperature` clamp floor so sub-neutral/cold states remain reachable.
- Review heat pipelines by writer, not by feature label. In CP8a, the thermal interaction kernel clamped `_MinTemperature`, but transport kernels (`AdvectHeat`, `DiffuseHeat`, `AddHeatSources`) in the local InkTools package could still write out-of-range values when thermal interactions were disabled.
- When reviewers find a blocker in a package dependency, route the closure packet to Claude with explicit `--add-dir` permissions for every touched repo and require `git status`/`diff --check` in each repo. Do not let the main repo's green status hide package edits.
- Unity relay `Unity_RunCommand` is an editor command, not the real PlayMode Test Runner. Manually advancing `[UnityTest]` enumerators can expose edit-mode lifecycle errors. If the relay has no test-runner tool, record the limitation, keep focused smoke tests small, and require zero console errors for cleanup paths you exercise.
- Edit-mode disposal of shared GPU helpers should use the Unity object-destruction API valid for context: `Destroy` in play mode, `DestroyImmediate` outside play mode, plus nulling references to prevent double-destroy. Prefer fixing the shared package when edit-mode callers are legitimate instead of per-test workarounds.
- Before calling a post-review closure green, rerun both source/CPU tests and GPU/transport smokes after dependency-package fixes. Protect dirty live scenes with scene/asset/material status and/or hashes before/after.
- Treat reviewer `approve_with_notes` as actionable before commit when the note is cheap and local (for example stale comments that contradict the new multi-repo wiring). Patch the note first, then run the final commit gate, so the committed tree is the reviewed tree plus the resolved note rather than knowingly committing documentation drift.
- If a reviewer recommends optional broader testing after focused CP-specific smokes are green, classify it explicitly: run it if safe and cheap; otherwise record “focused batches green, full Test Runner not run” as a remaining note rather than expanding scope late or implying full-suite coverage.
- Antigravity/Gemini quota failures are a reviewer-lane transport result, not approval. Record the exact quota block and ask/record a waiver or retry later; do not silently substitute the old standalone Gemini CLI.
- Multi-repo Unity package checkpoints can leave package repos on different branches than the game repo. Final reports and state updates should list each repo’s commit SHA, branch, clean/ahead status, and whether a shared package commit has wider blast radius.

## Minimal CP8a closure checklist

1. `git diff --check` in Inkling, InkTools, and MagiUnityTools if any are touched.
2. `git status --short --branch --untracked-files=all` for all touched repos.
3. Protected scene/asset/material status or hashes before/after Unity relay verification.
4. CPU/baker tests for neutral layout and inverse-pair cycle invariant.
5. GPU/kernel smokes proving:
   - below-min clamps to `minTemperature`, not neutral;
   - above-max clamps to max;
   - valid sub-neutral values survive transport;
   - clear/reset initializes both heat ping-pong sides to neutral;
   - disposal produces zero Unity console errors.
6. Codex closure review after fixes to any `changes_required` verdict. Gemini/Antigravity closure only when quota/transport allows or user explicitly waives it.
