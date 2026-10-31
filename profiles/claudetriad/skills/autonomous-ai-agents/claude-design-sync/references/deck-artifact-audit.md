# Auditing a Design-built deck artifact

When Claude Design returns `built` / `built_with_notes` or a new hosted deck fork, the control room
must prove the artifact is what was asked for before the user's manual review. Design's paste-back is a
handle to verify, not proof.

## Read-only pull

1. Record the pasted `TRIAD_DESIGN_REVIEW` verbatim as a checkpoint artifact.
2. Pull through DesignSync read-only only (`get_project`, `list_files`, `get_file`), with an action
   ledger declaring no `finalize_plan`, `write_files` or `delete_files`. In triad mode ask Claude
   lead to run the pull.
3. **Extract raw HTML from the tool-result wrapper.** `get_file` output saved under
   `.claude/projects/.../tool-results/toolu_*.txt` is a JSON wrapper. Parse it and write `.content`
   to the local artifact path before hashing; hashing the wrapper is meaningless.
4. Record byte size, sha256, title, encoding, and whether `get_file` reported truncation.
5. If the HTML is not standalone, pull sibling runtime assets by exact path (`deck-stage.js`,
   background SVG/PNG, favicon) and place them beside it with sizes, content types, hashes and
   truncation flags. The local copy is not "runnable" until they are present.
6. Open the local copy in the Hermes preview pane and read back visible text and current URL; that
   proves it loads and deck routing (`#1`, counters) is alive. Pixel layout stays a manual gate.

## Structural and string checks

- Exact title; `<section>` count; contiguous slide labels/counters; `data-speaker-notes` present on
  every section where notes are expected; empty-note count.
- Required anchors (subtitle, mantra, locked lines, requested fixes) in the intended layer.
- Retired/banned strings across raw HTML and decoded text.
- **Include speaker notes explicitly.** Positive anchors often live in `data-speaker-notes`
  attributes; a strip-tags parser misses them and reports false absences. Parse every
  `<section ... data-speaker-notes="...">`, HTML-decode the values, count non-empty notes
  separately, run positive anchors over visible text plus decoded notes, and banned strings over
  both raw HTML and decoded text.
- **Markup can split tokens.** `~90<span class="u">%</span>` renders `~90%` but a literal search
  finds nothing. When a result contradicts Design's paste-back, inspect HTML context or the render
  before calling it a failure. Same for apparent title-casing defects.
- **Classify exceptions narrowly by layer.** A browser-tab `<title>` is metadata, not deck copy (one
  em dash there does not break a no-em-dash rule for face and notes). A notes-only codename can be
  fine when face copy has zero hits and the sentence negates a shipped claim. Negated phrases ("not
  a shipped autonomous system") are safe.
- **Presence and absence both.** Verify the new line is present and every retired line it replaces
  is gone, in every layer. A half-applied fix still blocks. A zero banned-string count can coexist
  with a half-executed ruling (item removed from one slide, its reintroduction on a later slide
  deferred); record that as deferred, not satisfied.
- **Character-level diffs for mechanical rebases.** Anchor sweeps miss one-label drift. For a closed
  range whose notes were rebased "verbatim", compare each slide's decoded notes to its source
  section character by character; classify intentional label fixes separately, but a "verbatim"
  claim fails on any differing character.
- Markup presence is not legibility: chart honesty captions and rosters still need rendered/manual
  inspection.

## Main deck vs standalone bundle

Design may create `<deck> (standalone).html` even when its paste-back says it did not. Always list
the root.

- Audit each artifact family separately; never infer the standalone is clean from the main HTML.
- `get_file` truncates at 256 KiB. A standalone bundle keeps compressed/base64 assets first and the
  real deck inside a later `__bundler/template` script, so a truncated fetch holds only the wrapper
  and a banned-string sweep returns false zeroes. Record that as not run, not PASS
  (`standalone_unverified_due_transport_cap`).
- Fragment red flags: payload exactly 262,144 bytes, no `</html>`, no `__bundler/template`, zero
  `<section>`, zero `data-speaker-notes`, a `__bundler/manifest` line ending mid-base64.
- Quarantine an undeclared or unaudited standalone from any use or sharing. Prefer regenerating it
  after the next round of fixes over certifying an old bundle.
- Reporting: "Main `<deck>.html` is ready for the user's internal manual review. Standalone
  `<deck> (standalone).html` is quarantined/unverified. No claim that the whole version family is
  audited."

## Source-sync and layer parity

- **Fork-inheritance leak.** Visual-only forks inherit the parent deck's speaker notes. If a
  contiguous range (S1-S6) all carries old notes, classify it as one inheritance leak: rebase the
  whole range from the live source of truth first, then chase per-slide face bugs.
- **Do not strip notes as the fix.** If the user expects the next visible version to carry the latest
  narration, the notes layer must contain it (or explicit `OPEN` / `PENDING <OWNER>` markers (`<OWNER>` is the owner's name as the documents spell it; recognize and keep that spelling, never rewrite it)), unless they
  chose a notes-hidden artifact. "Notes left untouched" is a deferred risk whenever notes are
  visible in the hosted UI. Update visible notes and the `data-speaker-notes` attribute together.
- **Rulings apply to every layer at once:** face, notes, alt text, hidden metadata, handoff files,
  design prompts. One-layer rulings recreate the half-fixed failure.
- **Log deliberate amendments** so later reviewers do not read them as drift.
- **Hold judgment-bearing notes for side-by-side review.** Paste the actual draft block (not a
  summary), prefaced by a warning if it is a historical block whose gates have since closed. A closed
  live-source range can rebase while a held slide waits; mark the held slide so the mechanical
  rebase does not smuggle in unreviewed copy.
- **Compare against earlier deck versions too** for recurring reversions: layout forks can drop
  face elements (a team row) even when narration is untouched.
- Keep verified-good face elements when fixing notes problems.
- Open forks are both chipped on the artifact and listed in the handoff note; if the artifact
  embodies one option of an open fork, say so.

Gate wording when an option needs the user's choice:

```text
Gate: <slide/topic>
A) <option and consequence>
B) <option and consequence>
Recommendation: <A/B> because <one sentence>
Honest cost: <one sentence>
Layer scope: <face/notes/alt/metadata>
Ledger note: <deliberate amendment / regression fix / open fork>
```

## Readiness checklist before the user sees it

Live-source timestamp/card used; notes diff vs source; face diff vs the rulings ledger;
presence/absence scan; layer-parity declaration (which layers were checked and which were not:
slide order, face, notes, alt/aria/metadata, forbidden strings, retired-string absence, register,
number provenance, open gates); open forks listed; deliberate amendments vs regressions; reviewer
status including no-verdict or waived lanes.

## Routing and readiness language

- Route the audit to Codex to adjudicate known deltas (not to re-run the same checks), then back to
  Claude lead, who writes the user-facing verdict: `ready_for_user_manual_review`,
  `needs_design_fix_before_user`, or `needs_user_decision` (older packages use the owner's name
  in place of `user`; same statuses). Hermes does not author that prose in
  triad mode.
- `ready_for_user_manual_review` is not canonical, final, locked or investor-send. Keep the previous
  blocked fork blocked until the user's review says otherwise; surface nonblocking notes so they know what
  to watch.
- If source and deck diverge intentionally (a deck-safe label), record that one side must move
  before canonical promotion.
- Give the user a short manual-pass checklist ordered by judgment risk, not slide number: newest or
  least-tested headline/subtitle; claim-strength badges and qualifiers; headline metric and
  qualifier proximity; critical terminology chips; dashed/future containers that must read as not
  shipped; ask/ladder figures and unpriced future rungs; overall visual lineage and slide-count fit.

## Exports and edits

Request standalone HTML and PPTX exports only after the user ratifies the built artifact, and audit each
separately: a standalone packs assets differently and PPTX renders differently, so neither inherits
the HTML's clean scan. If the user gives edits, collect one focused edit list for Design; bring
Codex/agy back only when an edit changes a claim, metric, qualifier or strategy position.
