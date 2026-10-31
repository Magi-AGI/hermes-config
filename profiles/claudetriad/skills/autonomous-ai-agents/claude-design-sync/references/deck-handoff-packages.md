# Deck handoff packages for Claude Design

What to put in a deck/narration package so a hosted Design session builds or reviews the right
thing, and how to correct a handoff that has gone stale. Upload mechanics are in
`upload-procedure.md`; manifest rules in `package-manifest-hygiene.md`. The deck strategy itself
(claims, voice, what is locked) belongs to `investor-strategy-decks`.

## Principles

- **Send the complete authoritative source, not a summary.** Current slide order and jobs, locked
  face copy, latest narration, the user's decisions, prior Design/reviewer blockers, do-not-regress
  constraints. A short README may index the bundle; the full files are authoritative.
- **Make the current file impossible to miss.** Name it `01-LATEST_<WHAT>_<checkpoint>_USE_THIS.md`
  and add a stale/confusion map when an older handoff exists.
- **Constraints file beside every deck preview.** A designer reviewing raw previews can innocently
  undo locked narrative decisions.
- **Design's visual judgment is welcome; it cannot reopen locked strategy, terminology, financing
  or claim decisions.** Face-copy changes route back through the triad.
- **Corrections go under a new prefix.** Keep the old prefix as history; overwriting or deleting it
  needs the user's yes.
- **Design sends structured blocks back.** Ask for a `TRIAD_DESIGN_REVIEW` (or
  `TRIAD_DESIGN_BUILD`) block; a pasted reply is an official design-lane review, recorded in the
  checkpoint, but not proof the remote artifact exists or matches.

## `design-constraints.md` (one page)

- Review posture: text locked, layout open; copy edits go back to the triad.
- Locked visual/content decisions: mantra treatment, special slide structures, forbidden diagrams,
  required cues, explicit "do not reintroduce" wording.
- Deliberate density: slides that are intentionally sparse or dense, so Design does not "fix" them.
- Known layout debts where design work is wanted (team grids, tranche bars, cover/close).
- Scaffolding to ignore rather than typeset: `[VERIFY]`, `[SELF-DESCRIBE]`, `PROPOSED` chips.
- Diligence vs design split: name unresolved content blockers so Design does not treat them as
  visual blockers unless they hurt credibility or clutter.
- Integrity captions/qualifiers that prevent overclaim are non-negotiable face requirements. If one
  cannot fit legibly, Design changes the visual form, not the caveat.

## Standard package shapes

**Review of a deck preview:** `design-review-prompt.md`, `design-constraints.md`, preview HTML(s),
source draft markdown, closure/context note if needed, `manifest.json`.

**Assembled deck ready to build:** `README.md`, `01-LATEST_*_USE_THIS.md` (assembled source with
status and noncanonical warning, spine table, per-slide job / face copy / speaker notes / design
intent / guardrails, one continuous read-through, open gates), `02-DESIGN_CONSTRAINTS.md`,
`03-DESIGN_REVIEW_PROMPT.md`, reviewer outputs, local scan, `manifest.json`.

**Narration-bearing package for Design's next fork:** `README.md` (non-authoritative index),
`01-LATEST_NARRATION_*_USE_THIS.md` (no stale remaining-gates text),
`02-DESIGN_BRIEF_AND_FIX_REQUEST.md` (layer fixes, open gates to mark not resolve, prohibitions),
`03-DECISION_LEDGER_AND_OPEN_GATES.md` (closed decisions, deliberate amendments, unresolved gates,
missing-reviewer/no-verdict status), `04-USER_MANUAL_REVIEW_CHECKLIST.md`, `05-SOURCE_MAP.md`,
`design-review-prompt.md`, `manifest.json`. Say plainly that the current visible fork is blocked
and this is source material for the next fork, not a replacement for root deck files.

**First load of a new draft into a project:** `README.md`, `preview.html` (rough structure only),
`deck-draft.md` (canonical copy, talk track, design notes, risk notes),
`claude-design-handoff-prompt.md` (long spec), `claude-design-load-handoff.md` (short first
instruction: project and folder, files to load, goal is a new editable artifact not an overwrite
of the baseline, which file is canonical, preserve constraints and unresolved placeholders, ask
before deleting or overwriting project files).

**Paste-ready prompt when DesignSync is unavailable:** slide count and title, visual posture, face
copy as on-slide text and talk track as speaker notes, a hard rule against inventing metrics,
partner claims, screenshots, logos or proof points, preserve `[VERIFY]` placeholders, exact
handling for locked slides and diagrams. Markdown is not a visible slide until rendered or handed
to Design. On Windows, `clip.exe` can put the prompt on the clipboard.

## Situational packages

### Corrected narration / slide order

When Design is using an old narration or slide order, upload only a small correction package under
a prefix whose purpose is obvious (`handoff/<deck>-cpNNN-latest-corrected-narration/`):

```text
00-READ_FIRST.md                          supersedes older handoffs; exact file to use; exact
                                          remote prefix; the correction in plain words; which
                                          optional context is not final copy
01-LATEST_NARRATION_<cp>_USE_THIS.md
02-slide-map-and-confusion-fix.md         current slide map plus the known misread
03-design-review-prompt.md                re-evaluate against 01 first; return TRIAD_DESIGN_REVIEW
manifest.json
```

Validate the narration locally first (slide count, corrected headings, no raw transcript/source
leakage). The relay prompt names both the prefix and the exact latest file.

### Transcript-driven update

A read-aloud transcript that changes the story or slide jobs makes the previous clean handoff
stale, but the raw transcript is private and noisy. Stage a new package: `README.md`,
`transcript-updated-narration.md` (sanitized, labelled not canonical while gates are open),
`design-constraints.md`, `visual-brief.md` (the actual visual problem, including static-vs-live
reveal needs), `design-review-prompt.md` (forbid raw transcript exposure and invented proof),
`preview.html`, `manifest.json`. Scan design-facing files for transcript filenames, local paths,
segment metadata (`segments`, `word_segments`) and process markers. Record open gates separately.
Example of a useful distilled map: Ledge demo = Bridge grammar proof; GAIA Phase 1 = Bridge
architecture proof; Inkling = Seed reach proof path; Gods Game = long-term flagship, not shipped;
Design makes these read as one thesis so the ask feels inevitable.

### Face / structure / UI only

When the user wants to see the whole deck laid out before ratifying wording: prefix
`handoff/<deck>-cpNN-face-structure-ui-only/`, a `00-READ_FIRST.md` (what the package may and may
not do, source hierarchy, ratification status per slide, forbidden strings, consensus caveats), a
slide map marking each slide `STABLE` / `DRAFT` / `PROVISIONAL`, a brief for visually tricky slides
with hard integrity requirements, an open-gates/do-not-finalize file, and a prompt saying:

> This is face / structure / UI drafting and review only. Do not rewrite, finalize, tidy, or
> improve narration. Do not overwrite or regenerate speaker notes. Treat supplied face text as
> placeholder-with-meaning for layout, not copy to lock.

Do not ratify slide text from a summary: a draft may go to Design for UI while the source-of-truth
export waits for side-by-side review. Visual-only forks inherit the parent deck's speaker notes; see
`deck-artifact-audit.md` for the stale-notes trap.

### Visual cleanup with self-inspection

Do not make Design merely execute a fix list. Stage `source/<deck>.pptx` (or the editable source),
`visuals/contact_sheet.jpg`, `visuals/slide_NN.png`, `visual_references/<preferred>.jpg` marked as
the primary chrome reference, comparison sheets labelled comparison-only, `design_constraints.md`,
`cleanup_brief.md`, `handoff_prompt.md`, `manifest.json`. Name the preferred reference or Design
averages references or drifts to the loudest one. Prompt:

```text
First step: do your own visual inspection. Before implementing the cleanup list, inspect the
contact sheet and individual slide PNGs yourself. Identify legibility problems, crowded slides,
weak hierarchy, diagram confusion, placeholder-looking elements, visual-lineage drift, and any
slide needing more design attention. Then implement the scoped cleanup while preserving locked
content decisions.
```

Build block: `TRIAD_DESIGN_BUILD` with `artifact_path`, `artifact_title`, `slide_count`, `chrome`,
`visual_inspection_findings`, `changes_applied`, `deviations`, `notes_not_honored`,
`remaining_visual_issues`.

### Addendum instead of re-upload

When a verified prefix already holds the full assembled source and the user's correction is an
instruction layer (audience, chrome lineage, terminology, subtitle, slide-count stance, build gate),
a pasteable addendum can reference the prefix; no re-upload. Save the user's exact wording in a
checkpoint first; in triad mode Claude lead authors the addendum. Name what changed and what did
not. Use the user's exact wording verbatim when they ask and tell Design not to smooth it. If they waive
the pre-build voice pass, tell Design to build a provisional artifact for manual review, not
investor-send copy.

```text
Build addendum for <deck>. The assembled source is at <prefix>. Generate the deck now as a
provisional artifact for the user's manual review, not final investor-send copy.
Governing framing: <audience/emphasis>. <what is proof only>.
1) Subtitle, verbatim: "<exact line>". Do not substitute or smooth it.
2) Mantra / chrome / terminology decisions ...
3) Preserve prior structural notes and hard gates ...
4) Slide-count stance ...
Return TRIAD_DESIGN_REVIEW: reviewer, verdict (built | built_with_notes | blocked), artifact_path,
artifact_title, slide_count, subtitle_rendered, deviations_or_additions, notes_not_honored,
recommended_next_action.
```

## Pre-upload scans

- **Open-decision markers.** `NEEDS <OWNER> PICK` (`<OWNER>` is the owner's name as the documents spell it; recognize and keep that spelling, never rewrite it), `<OWNER>'s call`, `two open items`, `explicitly open`,
  `not previously ratified`, and consensus overclaims (`full triad consensus` when a lane was waived
  or no-verdict). A Claude-authored bundle can be coherent and still carry these; if it presents
  ratified choices as open, record the latest decision in a checkpoint and route a focused revision
  back to Claude lead rather than improvising prose.
- **Stale or retired text, classified by context.** Packages legitimately mention banned strings in
  prohibition/checklist/removal sections. Active face or narration hits block; guardrail-only hits
  are expected; a line intentionally moved to another slide is a stated exception. Historical
  closure notes may keep old strings as context; previews, drafts, prompts and constraints may not.
- **Manifest and status fields**, per `package-manifest-hygiene.md`.

## When Claude Code will not write the files

Ask Claude for a no-tool, no-write complete bundle (for example JSON mapping filenames to content),
materialize the files mechanically in the handoff directory, generate and re-verify the manifest,
and record that Hermes did transport only; Claude remains author. A read-only prefix probe run
while materialization is in progress may report the local directory as empty; supersede that note
with a later local glob and manifest audit; the remote-collision facts from the probe still stand.

## Relay prompt

```text
Please review the uploaded prefix: handoff/<topic-version>/
Start with design-review-prompt.md and treat design-constraints.md as mandatory.
Return a TRIAD_DESIGN_REVIEW block per the schema in design-review-prompt.md. Focus on visual
hierarchy, density, pacing, slide-specific layout, and whether production design should start now.
Do not rewrite locked face copy or invent new claims or metrics.
```

For corrections, add: "Ignore older handoff slide ordering if it conflicts with this package. Use
<prefix>/01-LATEST_..._USE_THIS.md as the current source." When Design returns `approve_with_notes`,
separate true visual blockers from carry-forward polish; do not expand a scoped branch late for
nonblocking notes unless the user asks.
