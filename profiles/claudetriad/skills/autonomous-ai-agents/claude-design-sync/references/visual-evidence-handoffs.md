# Visual-evidence handoffs (UI polish, Unity screenshots)

For a UI or visual-polish slice that has passed code-review mechanics but needs Claude Design pixel
review before commit/PR, or for Unity Play Mode evidence. Upload mechanics are in
`upload-procedure.md`; manifest rules in `package-manifest-hygiene.md`.

## Bundle contents

Stage locally first:

- `README.md`: UI surface, task goal, scope, changed files, reviewers, caveats, proposed prefix.
- `design-review-prompt.md`: asks for exactly one `TRIAD_DESIGN_REVIEW` block and names the exact
  prefix and files.
- Primary contact sheet (optional `index.html` to order screenshots) plus raw PNG frames; for motion
  or overlays include before / entry / mid / steady / clear states.
- Runtime facts proving what screenshots cannot show: layer order, sprite reuse, active flags,
  alpha/scale reset, console summary, Play Mode state.
- Reviewer closure files (Codex/Gemini) and any earlier Design verdict that governs the pass.
- `git status` / diff for the changed files only.
- `manifest.json` + `manifest.sha256.txt`, high-confidence credential scan.
- Optional zip for manual relay if the upload cannot happen.

## Evidence honesty

- Prefer real Play Mode captures over mocks. If a state was injected rather than reached, say so in
  the README, prompt and filename. Filenames describe what the image actually proves.
- Isolated visual harnesses are valid for pixel review if labelled; do not overclaim gameplay trigger
  coverage.
- Metrics-only handoff (no fresh screenshots available): state the limitation, include source diff,
  runtime metrics that confirm each visual constant, source-review verdicts and the exact capture
  failure, and ask Design whether pixels are required. Never upload stale screenshots of the wrong
  state.
- Code reviewers closing source mechanics means "ready for Design evidence", not "ready to commit".
- If Design could not read local Hermes paths before, do not repeat it: upload or attach accessible
  artifacts.

## Clean crops

Full runtime frames are authoritative; crops are derived review aids.

1. Regenerate crops from raw full frames, never from annotated crops or contact sheets.
2. Keep labels outside the crop; no crosshair or marker overlays inside review crops unless asked.
3. Check each crop programmatically against a direct crop of its source frame (PIL
   `ImageChops.difference(a, b).getbbox() is None`).
4. Inspect the contact sheet visually after the programmatic check.
5. Two crops with identical hashes: confirm it is intentional labelling, not a wrong source/box.

## Ready when

Staged directory complete; contact sheet and key images inspected; console/Play Mode state recorded
after capture; manifest and credential scan present; project and prefix named; project identity
proved (right project name, a prior prefix from the same workstream present with its count). After
upload, report project, prefix, exact count and paths, no deletes/overwrites, verification source,
and the paste prompt for Design.
