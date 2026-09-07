# Hyperon Wiki PLN/MORK card review case studies

Consolidated from the PLN Primer/Deep Dive (checkpoints 014-023) and MORK exact-edit workstreams.
Use this as a concrete pattern for public wiki card-family finalization: source-grounded review,
exact-edit packets, and write-phase verification. For general packet templates and the read-only-
first/write-gate split that apply beyond Hyperon/PLN, see
`references/wiki-editorial-packet-templates-and-write-gates.md`. For the Magi Archive workshop-
readiness program these sometimes fed into, see
`references/magi-archive-workshop-readiness-program-coordination.md`.

## Card-by-card review loop shape

Work one card family at a time; don't move to the next family until the current one has completed
source discovery → triad review → user feedback → final approved edit packet → write → read-back
verification. Prioritize substantive public `Draft`/`Published` cards and their children (Deep
Dive, Primer, Tutorial, Applications, Implementation Family, Ecosystem, Publication Map); index/
navigation cards can receive cosmetic link fixes but not substantive rewrites once their human
authorship has been verified.

Each card family's review packet should be self-contained: target card name/type/ID, current raw/
rendered content, child/subcard list; existing proposal/sidecar cards (`+AI`, `+proposal`, `+base`,
`+provenance`, `+last_verified`); related public source cards and local repo files needed to check
claims; prior editorial logs/checkpoint notes; exact reviewer questions (broken links, dead anchors,
unsupported claims, status maturity, public/private boundary); and an explicit "read-only until the
user approves exact snippets" mode. Save every packet/review under the workstream checkpoint
directory so the loop survives context compaction.

**Source-veracity discipline:** don't just soften disputed claims — investigate them against both
wiki RawData/source cards and local repositories. Treat model reviews as analyst reports, not
evidence; verify load-bearing claims directly with MCP/file/git tools before presenting a final
packet. Use explicit evidence-grade buckets rather than vague hedging: running implementation/
verified code surface; adjacent component/lineage evidence; design note/proposal; historical
aspiration; planning discussion without a finalized plan; not found in checked sources. Avoid
"under development" unless there's current, concrete evidence — a design note or chat question is
not enough.

**Public-prose rules:** keep `RawData` links and internal editorial-pipeline terms out of public
Draft/Published prose; link to a public publication/source card when one exists, otherwise name the
source in plain prose rather than linking RawData. Replace internal workflow phrases (`RawData`,
`raw-source archive`, `synthesis cards`, `reader-facing publication cards`) with public wording
(`source materials`, `working drafts`, `recent related literature`, `publication-card synthesis
pending`). Don't broaden cleanup beyond approved scope — if broad sanitization is explicitly out of
scope, record it as deferred rather than touching every provenance phrase you find.

**Link/status checks:** Primer/Tutorial/on-ramp links must target real, non-virtual cards — link
the in-family Primer, not a missing sibling or a virtual top-level primer. Manual TOCs need anchor
verification: every `href="#fragment"` needs a matching raw/rendered `id="fragment"`. Recheck stale
"wiki gap" claims — if a source card now exists, replace the gap claim with the specific remaining
gap (implementation source not located, synthesis pending). For implementation maturity, use
explicit buckets: Operational/verified, Adjacent/partially verified, Design-stage/proposal,
Historical, Paused, Unverified.

## Source-pass discipline: don't settle an outline from vibes alone

When a card family pairs a beginner on-ramp (Primer/Tutorial) with an expert Deep Dive, don't settle
the Primer outline from agent synthesis alone, even a good-sounding one — treat it as a
source-grounded editorial artifact. If the user says a prior pass still feels like "the same
material" and asks for a genuine reread, that's a signal to **pause writes** and run a new source
pass, not a cleanup pass.

1. Read current card state first: Primer/Tutorial, Deep Dive parent + children, Index card, and
   discussion cards (comments may predate the current Primer/Deep Dive split — check which child
   card a comment actually lives on before routing a fix).
2. Preserve user/reviewer notes verbatim in the next packet.
3. Source-discovery order: public repo examples/tutorial directories → existing RawData cards with
   tutorial/example/on-ramp terms → publication introductions/abstracts → study-group/transcript/
   Mattermost expert explanations → legacy wiki/tutorial surfaces (check imported RawData first,
   live-fetch only if in scope) → local archive findings from prior ingestion passes.
4. Map every useful snippet to a destination bucket: **Primer** (intuitive, newcomer-friendly, no
   formal notation needed), **Deep Dive** (rules, formulas, syntax, implementation caveats),
   **Status/Resources** (commit SHAs, rule counts, repo state — brittle specifics belong here with
   last-verified framing, or should be omitted, never in Primer/Deep-Dive-intro prose), or
   **Publication card** (claims that depend on a specific paper's context). Don't invent an
   unapproved bucket (e.g. reviewers correctly rejected an invented `Tutorial` bucket when the
   approved buckets were Primer/Deep Dive/History/Status-Resources/Publication-card/exclude/
   deferred).
5. Separate public content from engineering backlog: source findings that are interesting but not
   stable public claims (a sign-in redirect UX bug, playground runtime/library gaps, demo candidates
   like "Tower of Hanoi," performance heuristics mentioned only in chat) become backlog items, not
   Primer/Deep Dive prose.
6. Route Claude's proposal → Codex/Gemini → resolution → final accept. A concrete `changes_required`
   from either reviewer controls even if the other approves.

### Reusable PLN-specific reviewer catches (generalize the pattern, not just the fact)

- **Formula paraphrases must match the formula exactly.** PLN Modus Ponens confidence is
  `Ps * PQs * Pc * PQc`, not "both premise confidences." When a formula is reduced to prose, verify
  the prose still implies the exact same arithmetic.
- **Avoid brittle formal claims in beginner-facing cards.** "STV strength is the mode of a Beta
  distribution" was softened to "STVs can be interpreted through a Beta distribution over event
  frequencies; strength summarizes the estimated frequency, while confidence tracks evidential
  weight and concentration." Similarly, don't inject statistical assumptions into paraphrases —
  replace "independent observations" with "evidential support" or "effective observation-count
  backing" unless independence is actually established.
- **Don't over-diagnose a playground/runtime failure.** A smoke test proving an import prologue
  returns an error proves the import path fails; it does not prove the full engine/API/security
  root cause. State only the observed behavior and the verified local run path.
- **Verify exact commands before publishing them** — the actually-verified PLN example command was
  `sh ./run.sh ./repos/PLN/examples/<ExampleFile>.metta` run from the PeTTa root, not an equivalent-
  looking command.
- **Case-sensitive URL checks matter for GitHub example links.** `toothbrush.metta` returned 404
  while `Toothbrush.metta` returned 200 — verify both blob and raw URLs when diagnosing a broken
  tutorial link, and patch only the minimal href casing when the link text is otherwise correct.
- **HTTP 200 is not semantic sufficiency.** It proves a page exists, not that it explains what the
  label promised — if a human comment says a link "does not lead to any page," 200 closes the
  broken-link half of the complaint; if the label promises an explanation, read the target content
  too before closing the comment.
- **Separate content-side resolution from discussion-thread closure.** A card edit can resolve the
  substance behind a `+discussion` comment while the visible comment thread itself remains
  unchanged. Say "content-side resolution" in packets/reports, not "comment resolved," unless the
  user separately approves a public discussion reply — and don't edit `+discussion` as part of a
  content fix unless the exact reply text is approved.
- **Remove brittle current-status specifics rather than moving them unverified.** Codex correctly
  blocked moving `~14 rules`/`commit 7ffce05` into a Status section without fresh source
  verification; the safe resolution was to drop the numeric/commit specifics entirely rather than
  relocate them. Don't update `+last_verified` just because you deleted brittle text — only update
  it after an actual fresh status-verification pass.

## Playground/runtime "run it now" claims

Separate **source validity** from **runtime validity**: a checked-in example with expected outputs
justifies explanatory prose, but not "run this command" or "try this in the playground" prose by
itself.

1. Smoke-test the actual reader path: the playground's health endpoint plus a trivial expression
   first, then the exact import prologue, then the exact candidate example; run any proposed local
   CLI instruction exactly as written, not an equivalent command.
2. Preserve artifacts (generated snippets, smoke-test JSON/Markdown, projected post-patch card HTML)
   under the workstream checkpoint and point reviewer packets at them.
3. Ask reviewers to verify code snippets, expected outputs, run instructions, and playground claims
   as four *separately* true things — treat any broken run instruction as `changes_required` even
   when the conceptual example itself is sound.
4. If runtime support fails, split the work: the public card states only what's verified (e.g. "Full
   source is public; the values shown are the repository's checked-in expected results. The current
   wiki playground does not yet bundle the library/import support needed to run this example as-
   is."); a separate infrastructure task describes how to bundle/cache the library with acceptance
   tests.

Concrete PLN example: the live playground ran plain MeTTa (`!(+ 1 2)` → `[3]`) but the checked-in
PLN import prologue failed under standalone/playground Hyperon 0.2.10 with `import! expects a
destination &space and a module name argument`; `git-import!` was syntactically accepted but the
no-network sandbox couldn't resolve `PLN/lib_pln`; inlining `lib_pln.metta` plus stripped
`PLN.Query` examples timed out under the 5s playground cap; a direct local `metta
examples/FlyingRaven.metta` command also failed. The final Primer kept `FlyingRaven` as a
source-backed *explanatory* example while deferring playground runtime enablement to a separate
task, using the wording template above. A deferred-runtime task should record the exact blocker,
enablement paths (bundle/cache the library in the runtime image, preload a module, or add a curated
server-side preset), and acceptance tests (trivial smoke still works, the example returns expected
values within limits, sandbox stays network-disabled).

## Exact-edit packet mechanics

Once triad review has converged and the user accepts a decision set, convert it into an **exact
edit packet** before any write:

1. Route the accepted decisions to the drafter with the current raw target snippets and reviewer
   constraints; require exact `old_string`/`new_string` pairs plus a verification plan; keep the
   drafter read-only — it never writes the wiki directly.
2. Run adversarial exact-edit review, not another broad source review: ask one reviewer to focus on
   old-string uniqueness, math correctness, public wording safety, HTML escaping, and ready-to-apply
   status; ask the other to focus on omissions/coverage, public clarity, stale/harmful claims, and
   ordering. Treat `approve_with_notes` as apply-ready only when the notes are non-blocking;
   incorporate cheap safety fixes before writing.
3. **Always preflight exact old-string counts before any write.** Fetch live raw card content and
   require each `old_string` to match exactly once in its target card; abort if any count isn't 1
   (this catches accented-name/mojibake mismatches and stale live content). Apply edits to a
   projected in-memory card body in packet order, then update one card at a time with backups.
4. Apply reviewer notes as content-safe normalizations: replace stale public wording (e.g. "current
   HEAD") with dated review phrasing ("source reviewed 2026-07-06") when source links are
   implementation-specific; correct verification text to the actual card name if it drifted; escape
   HTML properly (`&lt;ExampleFile&gt;`, `&amp;&amp;`).
5. Keep public prose conservative: no Mattermost/RawData citations, no internal checkpoint/log
   paths, no claim that checked-in outputs were "locally reproduced" unless they actually were.
6. Post-write verification needs **both** raw and rendered checks: raw MCP reads confirm required
   additions present / forbidden phrases absent; rendered browser/DOM checks confirm headings, code
   blocks, discussion inclusions, and link labels actually display as intended — rendered Decko
   output can differ from a raw apply-script's self-report.

### Write-phase pitfalls that survived rendering (PLN Deep Dive apply, checkpoint 021)

- **Decko can strip authored attributes on write/readback.** An approved packet used in-page
  `<h2 id="...">` anchors for an "On this page" list; Decko stripped the `id` attributes on save, so
  the anchors couldn't survive storage. The fallback (not an abandonment of the restructuring) was
  to switch the ToC to durable subcard links, since the sections were real child cards. Prefer
  subcard links for major included sections generally — use heading anchors only after a post-write
  readback proves the exact IDs persist.
- **Backslash-heavy math needs a literal-safe write path.** A Ruby double-quoted heredoc
  (`<<~HTML`) consumed/interpolated LaTeX-style backslashes in a formula, producing mangled raw
  content (`[llbracket ... mathbf{for} ...]`, `where (X)`). Use a single-quoted heredoc
  (`<<~'HTML'`) or another literal-safe write path for math-heavy HTML, and after writing, search
  for representative commands (`\\llbracket`, `\\mathbf`, `\\(`) and for likely mangled forms
  (`[llbracket`, `where (X)`) before closing.
- **Direct MCP client writes can bridge a read-only exposed toolset.** If chat tools expose only
  read-side Hyperon MCP tools but the installed MCP server/library includes authenticated
  `Tools#create_card`/`Tools#update_card`, a local script can load the profile's MCP server config,
  instantiate the tools class, back up each card, apply one write at a time, and read back each card
  for exact verification — keep credentials in-process/env, never printed; log only card names,
  IDs, `updated_at`, backup paths, and verification summaries.
- **Write scripts must tolerate interruption idempotently.** A first apply run wrote the main card
  then failed verification (Decko stripped IDs); a second run failed only while formatting the local
  result because the API's `type` field was sometimes a string, sometimes a hash. Normalize response
  shapes before starting writes so a rerun continues cleanly from live card state.
- **Isolate post-write regressions into their own small fix script** (e.g. a formula repair) rather
  than rerunning a large multi-card apply script after discovering one localized formatting issue —
  back up the target card, do a bounded replacement, verify both positive and negative markers.
- Before writing: re-read live raw target cards (don't trust only the read-only packet), back up
  every card immediately before mutation, and never promote `human_reviewed`/`human_approved`/
  Published status unless the user explicitly says to.

## MORK exact-edit readiness pattern

For a card family that has already had first-pass triad review and the next step is exact-edit
preparation (not immediate publication), especially when target cards mix `Published` roots,
included `RichText` subcards, and description/default subcards with ambiguous routing:

Package a **read-only readiness checklist** before asking for old_string/new_string pairs: raw
target bodies for every card likely to change; rendered checks for raw-HTML artifacts that may or
may not survive to the public view (nested anchors, stripped IDs, Decko inclusions); a family-wide
stale-string inventory for key claims and renamed cards; current source checks for load-bearing
implementation facts (claim only exactly what was checked); a routing map by card type; and explicit
user-decision defaults for routing, citation inclusion, and optional/deferred edits.

MORK's readiness pass caught: stale `8-member`/`8-crate` workspace claims after a new crate changed
the count to 9; a stale evergreen HEAD SHA that should be **removed**, not replaced with another
brittle SHA; stale cross-links after a live path moved (`MORK Full+Status and Resources` →
`MORK Deep Dive+Status and Resources`); malformed triple-nested file-line anchors
(`MorkDB.cc:268`, `morkspaces.pl:7`); unverified "compiles on nightly" wording softened to a
toolchain requirement; and description-card overclaims (promotional speedup ranges, sector-
deployment examples, active WASM/sinking implementation claims not evidenced in code).

Reviewer loop for the exact packet itself: drafter writes old_string/new_string; one reviewer checks
blocking wording/source/old_string safety; the other checks broad inventory completeness and
whether user decisions are sufficient; a `changes_required` from either routes back for resolution
before presenting to the user; if the resolution changes only one sensitive edit, a narrow
single-edit reviewer follow-up is enough — don't reopen the whole packet. Concrete MORK example:
Codex blocked three issues in the first exact packet — claiming "per project README" when the
README hadn't actually been read; using absolute-absence wording ("not yet evidenced in committed
code") instead of source-scoped wording ("not found as integrated runtime features in this
review"); and replacing stale WASM prose with present-tense "supports/can delegate" claims without
current implementation evidence. All three were revised and closed on a light follow-up.

Don't dump the whole exact packet into chat for user approval — save it locally and present a
compact plain-text decision gate for each ambiguous routing question, in the format `Q6=A/B,
Q7=A/B, Q8=A/B` with a recommendation attached to each (picker-only choices may be invisible to some
clients, so always render visible plain-text options too).

Exact-edit preflight before any write: count every old_string against the current raw card
(require exactly one match); verify entity forms (UTF-8 arrows, em dashes, smart quotes, `&ldquo;`/
`&rsquo;`, Decko inclusion syntax); project replacements locally and scan for forbidden/stale
phrases; for `Published` roots, create/apply an approved `+proposal` route rather than directly
mutating the card unless the user explicitly approved direct canonical edits; don't update
`+last_verified` for copy/link/status-wording cleanup unless a fresh status verification was
actually performed.

## Session/CLI transport notes for this workstream

Historical Gemini CLI note: a stored session UUID could be invalid for the current project/workdir
(`gemini --resume <old-id>` failing while `gemini --list-sessions` from the triad state directory
revealed the relevant reviewer session). The **current** claudetriad Gemini lane is Antigravity
`agy`: resume with `--conversation <conversation_id>` when known; there is no verified
list-sessions equivalent, so a lost/rejected conversation ID requires a fresh, fully self-embedded
review packet plus an explicit continuity-loss note — don't silently claim persistent reviewer
context survived. For Python extraction scripts run from Git Bash, use native Windows paths
(`C:/Users/...` with `pathlib`), not MSYS `/c/...` paths, which Windows Python can misinterpret as
UNC-like. For very large agy packets, use explicit packet-file paths rather than stdin (stdin timed
out in verification); if one dispatch path terminates empty, run a tiny session smoke test before
retrying the full packet by path.
