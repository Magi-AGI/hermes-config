# Corrected narration DesignSync handoff pattern

Use when Claude Design or another hosted design surface is confused because an earlier handoff omitted, obscured, or was superseded by a newer narration/script file.

## Trigger

- User says the design lane is using an old narration, old slide order, or stale slide jobs.
- User says a file was claimed to exist/upload but the handoff did not clearly name where it is.
- A specific slide has been misidentified because the design surface is reading an older deck structure.

## Pattern

Stage a small **correction package** under a fresh, non-overwriting prefix whose purpose is obvious from the path, e.g.:

```text
handoff/<deck>-cpNNN-latest-corrected-narration/
```

Do not make the user infer which file is current. Use unmistakable file names:

```text
00-READ_FIRST.md
01-LATEST_NARRATION_<checkpoint>_USE_THIS.md
02-slide-map-and-confusion-fix.md
03-design-review-prompt.md
manifest.json
```

Optional files:

```text
04-OPTIONAL_<decision-context>.md
05-latest-narration-preview.html
```

## Required contents

`00-READ_FIRST.md` should state:

- this package supersedes older handoffs for narration/slide order;
- the exact file Design should use;
- the exact remote prefix;
- the concrete correction in plain language;
- which optional context is **not** final copy.

`02-slide-map-and-confusion-fix.md` should include the current slide map and the known misread, for example:

```text
Slide 8  = Ledge ladder / Relationship-First proof path
Slide 11 = Team & Founder-Market Fit / reduced narration
Slide 12 = under re-evaluation; optional financeability context is not final
```

`03-design-review-prompt.md` should ask Design to re-evaluate against the named latest narration file first, then report slide-order/content conflicts. Require a structured review block such as `TRIAD_DESIGN_REVIEW`.

## Upload discipline

- Use a new prefix; do not overwrite or delete older handoffs.
- Before upload, read/validate the latest narration locally: slide count, key corrected headings, and absence of raw transcript/source leakage.
- Upload only the correction package, not the whole historical handoff directory.
- After upload, run a fresh read-only DesignSync verification of the exact prefix and expected count.
- In the user-facing result, name both the remote prefix and the exact latest narration file path.

## Permission-gate quirk

If normal Claude Code DesignSync `finalize_plan` returns the plan prompt as an error with no `planId`, record it as blocked/ambiguous and verify no files were written. If the user already approved the exact scope and the same session performed the read-only preflight, retry in that **same Claude Code session** with the scoped permission-bypass pattern, then run fresh read-only verification. The lesson is the same-session retry pattern, not that DesignSync is broken.

## User-facing relay

Always provide a copy/paste prompt after verification, e.g.:

```text
Please ignore older handoff slide ordering if it conflicts with the CP071 package.
Use this uploaded file as the current narration source:

handoff/.../01-LATEST_NARRATION_CP070_USE_THIS.md

Important correction: Slide 8 is the Ledge ladder / Relationship-First slide. Slide 11 is Team & Founder-Market Fit with reduced narration.
Please re-evaluate the current design against this narration and return the requested TRIAD_DESIGN_REVIEW.
```
