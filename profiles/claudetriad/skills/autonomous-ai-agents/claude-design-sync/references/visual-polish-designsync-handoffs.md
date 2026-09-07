# Visual-polish DesignSync handoff bundles

Use when a UI/visual-polish slice has passed code-review mechanics but still needs Claude Design pixel review before commit/PR.

## Bundle contents

Stage a local, non-uploaded directory first. Include:

- `README.md` summarizing scope, changed files, reviewers, caveats, and proposed Claude Design prefix.
- `design-review-prompt.md` asking for a single `TRIAD_DESIGN_REVIEW` block and naming the exact uploaded prefix/files.
- primary contact sheet plus raw PNG frames, especially before/entry/mid/steady/clear states for motion or overlay work.
- runtime facts files proving the visual mechanics the screenshots cannot show (layer order, sprite reuse, active flags, alpha/scale reset, console summary, Play Mode state).
- reviewer closure files from Codex/Gemini and any prior Design verdict that governs the pass.
- current git status/diff for the changed files only.
- `manifest.json` with paths, byte sizes, and sha256 hashes, plus `manifest.sha256.txt`.
- a **high-confidence** credential scan. Do not naively flag domain words such as game “token”; look for API-key/password/authorization-secret patterns.
- optional zip bundle for manual relay if DesignSync upload is not approved or fails.

## Upload discipline

1. Use a new non-colliding prefix such as `handoff/<topic>-<checkpoint>-<date>/`.
2. Probe the prefix read-only before writing.
3. Ask the user for explicit upload approval in chat text. Do not rely only on UI picker choices.
4. Upload exact staged paths only, with `deletes: []` and no overwrites unless explicitly approved.
5. Verify by fresh read-only listing/hash/path checks before telling the user to relay to Claude Design.
6. If upload is not approved, give the user the zip/contact-sheet path and the local `design-review-prompt.md` for manual relay.

## Review wording

Be precise about gates:

- Code reviewers closing source mechanics means “ready for Design evidence,” not “ready to commit.”
- Isolated visual harnesses are valid for pixel review if labeled honestly, but do not overclaim full gameplay trigger coverage.
- If Design could not previously read local Hermes paths, do not repeat the same failure: upload or attach accessible artifacts.

## Completion criteria

The handoff is ready when:

- local staged directory exists and contains all intended files;
- contact sheet and key images have been visually inspected;
- console/Play Mode state are recorded after capture;
- manifest and credential scan are present;
- the proposed prefix/project are named;
- no external upload has happened without explicit approval.
