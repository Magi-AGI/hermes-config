# Hero Lab PF1e staged modding and mechanics

Consolidated from the USoP Oaths staged-modding workstream (CP001-CP018). Use when a Hero Lab
Classic PF1e data-file mod (`.user`/`.str`/`.1st` XML-like files) is being planned or implemented
through a triad, especially since Hero Lab itself is an external compile/test oracle the control
room cannot run directly.

## Core workflow discipline

Hero Lab is an external compile/test oracle: the triad can inspect/edit data files, but the user
must run Hero Lab compile/load checks — every implementation slice should end in a small
user-testable compile checkpoint. Keep the control room as relay/verifier only; the drafter is the
sole normal writer, reviewers review, and the control room writes packets/state and verifies files
rather than implementing data-file content itself unless explicitly asked. Avoid broad Windows
filesystem searches — use explicit Hero Lab data paths (e.g.
`C:/ProgramData/Hero Lab/data/pathfinder_test/`) and explicit triad state paths, which also avoids
accidental OneDrive/Dropbox cloud-hydration side effects and keeps review packets source-bounded.
Before inventing any eval logic, inspect shipped Paizo/DDS/community data for the exact idiom —
don't guess syntax. Store source extracts, local idiom notes, packets, reviews, user compile
reports, and state under a workstream directory so context compaction doesn't lose the plan. When
the user reports a Hero Lab compile screenshot, transcribe the exact thing id, bootstrap thing id,
phase/priority, and earliest rule/script values verbatim — these often give the precise one-line
fix.

## Safe first mechanics slice

Prefer fixed-cost, non-repeatable, numeric defensive abilities before variable-cost or
chooser-heavy content — a good first slice is 2-3 abilities where the only behavior is a typed
scaling bonus or spell resistance. For each: read the source text and the current `.user` thing
block; find shipped precedent for every macro/field in the local data directory (including
authoring docs when available); add exactly one narrow `<eval>` to the target `thing` and update
only that thing's stale catalog note/summary; parse the whole file as XML and count evals so an
accidental broad edit is caught; leave accepted UI files and existing scaffolding unchanged.

Precedent-backed idioms confirmed against local shipped data during this workstream:

- Deflection AC: `#applybonus[tACDeflect, hero.child[ArmorClass], bonus]`
- Resistance bonus to all saves: `#applybonus[svResist, hero.child[svAll], bonus]` — prefer this
  over raw `svFort/svRef/svWill.field[Bonus]` for resistance-typed effects so a resistance item
  doesn't stack incorrectly.
- Enhancement bonus to natural armor: `#enhancementbonus[hero.child[mNatural], bonus]` — prefer
  this over raw `tACNatural` for enhancement-to-natural-armor effects.
- Spell resistance: `#applysr[11 + lvl]` / `#applysr[15 + lvl]` — existing shipped files used
  standalone `#applysr[...]` without an explicit bootstrap; only a real Hero Lab compile confirms
  auto-bootstrap behavior, so disclose that.
- Level math: `lvl = #totallevelcount[]` and
  `minimum(cap, 1 + round((lvl - start) / step, 0, -1))` with an explicit `doneif (lvl < start)`
  gate.

**Description honesty:** if an effect is approximated (e.g. `#applysr[11 + lvl]` models a base SR
and preserves a higher existing SR, but doesn't implement "increase existing SR by 6" or a
standard-action raise/lower toggle), say so in the ability's description — document approximations
as GM-adjudicated/deferred rather than implying complete automation.

**Static checks per checkpoint:** XML parse for every touched file class (Panels, Helper Things,
Components, Oaths, Boons); no stray `cfgMax=-1` fieldvals; a bootstrap thing not yet wired stays
unbootstrapped if the direct custom-tab route is the accepted surface; accepted layout invariants
(row order, compact label text, table titles) preserved; count `<eval>` blocks in the touched file
and assert only the target thing IDs changed; grep target blocks for the intended macros and the
absence of stale "not yet mechanically automated" notes.

**Reviewer-gate handling:** mechanics evals are higher-risk than catalog text or UI labels — a
missing verdict stays `no_verdict`, never approval. If reviewer lanes are unavailable, present
explicit options: compile now despite the missing reviewer, re-auth/retry, authorize a substitute/
fresh reviewer, or pause. For small isolated `.user` eval slices, a user-run compile is often the
most valuable signal on its own, but don't hide the missing review gate to get there faster.

## Selection-surface architecture: Configure + resources, not resources alone

Initial hypothesis (a resource pair alone modeling a point pool) was correctly blocked by review:
resources/panellinks are accounting/display, not a user-selection surface. Revised pattern:

1. Use a bootstrapped `Configure` as the user-facing selection surface (e.g. list 1 = category A
   picks, list 2 = category B picks).
2. Use custom resources purely as the accounting ledger — picks in list 1 grant points, picks in
   list 2 spend points; enforce the cap in resource scripts, not via `cfgMax` selection counts.
3. Keep `Configure` count limits high or unbounded — don't use them as a variable point budget.
4. Start with a tiny vertical slice: tag group/component skeleton, mechanic bootstrapping Configure
   + resources, one pilot item in each category, no `.dat` UI edits, no chooser-driven content, no
   full content dump. Ask the user to compile/load before scaling.

**Component/compset pitfall:** don't assume "component-as-compset" works just because a shipped
thing declares `compset="X"` — in the working pattern, both the component and the compset are
explicitly declared, with the compset listing every needed compref (`Value`, `Ability`, `Tracker`,
`Domain`, `Activated`, `UserSelect`, `SetName`, `SpecialTab`, `StatblName`, `Custom`, etc.). For new
content, define explicit custom compsets mirroring that same mix rather than relying on a generated
compset or flipping to `autocompset="yes"`.

**Bootstrap `containerreq` phase/priority pitfall:** Hero Lab requires a bootstrap condition to run
before the *earliest* rule/script on the thing it's bootstrapping. A priority copied from another
example (e.g. `First/500`) can compile in one context but fail in another — real reported errors:

```text
Thing 'mechX' - Condition phase/priority (First/500) for bootstrap thing 'resY' occurs after earliest rule/script (First/100)
Thing 'mechX' - Condition phase/priority (First/500) for bootstrap thing 'cfgY' occurs after earliest rule/script (First/497)
```

Fix by moving *all* related bootstrap gates to an earlier priority (e.g. `First/50`), including
sibling bootstraps that hadn't yet errored, so every source-toggle condition executes before target
scripts. When choosing a priority, use the exact error's earliest rule/script as the upper bound and
prefer a conservative earlier value — if Hero Lab reports a still-earlier conflict, lower it again.
The compile oracle is always the user's actual Hero Lab run.

**Source-toggle pattern** for making a subsystem optional in Configure Hero: model it as a
selectable `.1st` source under the existing house-rule parent, then gate the mechanic's bootstraps
(not every content pick) on that source:

```xml
<source id="pXHROption" name="Enable X system" selectable="yes" parent="pXHsRls" sortorder="20"
  description="Enables the optional X subsystem. Requires the base product also be selected.">
</source>
```

```xml
<bootstrap thing="resXPts">
  <containerreq phase="First" priority="50"><![CDATA[hero#source.pXHROption]]></containerreq>
</bootstrap>
```

Keep content `usesource` on the canonical publication source, not the new house-rule checkbox, so
the requirement chain (canonical product selected AND house-rule enabled) stays correct.

## Visible ledger without `.dat` UI edits

If custom resource picks with `panellink` don't appear where expected on an existing tab, don't
iterate on `panellink` alone. Fallback sequence actually proven across several compile rounds in
this workstream:

1. Keep `cfgMax*` as high pick-count ceilings only if the UI/validation behavior has been
   live-tested — unbounded (`cfgMax*=-1`) is **not always safe**: it was confirmed live-unsafe in
   one Configure context where normal selections triggered a false "too many added" overspend
   error. A safer narrow pattern: static `cfgMax*` defaults of `0`, with a `Final` eval setting
   `cfgMax = cfgSpent + 1` to keep exactly one add slot open without a false overspend.
2. Add a late display eval, after resource math has settled, writing a compact dynamic readout into
   `field[cfgObject*].text` labels — avoid a long runtime `field[livename].text`, since Hero Lab
   reuses the Configure's `livename` in headers and validation messages, and a verbose label
   overflows the header and pollutes Validation Details.
3. If a top-of-tab ledger is wanted and no generated Configure panel id can be targeted safely, use
   a standalone custom `.dat` panel/tab rather than guessing at the built-in unplaced-Configure
   fallback panel's id.
4. If the ledger's real home is felt to be inline at the top of the existing tab (not a separate
   tab), and no generated panel id is discoverable, the stronger pattern is to **replace** the
   generated Configure tab with a custom `.dat` panel of the same name: top ledger portal(s), direct
   `table_dynamic` lists for the custom compsets, and local pick/chooser templates modeled on
   shipped equivalents. Remove only the Configure *bootstrap* from the mechanic (not the underlying
   thing definition, which stays inert for rollback/reference) so Hero Lab doesn't render both the
   generated and custom tabs simultaneously. Have a reviewer check the panel and bootstrap-removal
   plan before applying; after applying, verify XML parse, no `cfgMax=-1`, the old standalone panel
   id absent, the new custom panel id unique, both resource bootstraps intact, and the Configure
   bootstrap absent.

**Label-script pitfalls found via live compile, not source review:** a `Resource`-bound template
and a global portal both hit `Error in right-side expression of assignment` from resource-arithmetic/
`childfound`/focus calls inside a `.dat` label script — the safer fallback is a `Configure`-bound
template (`compset="Configure"`) whose labeltext only reads existing Configure fields (e.g.
`@text = "Ledger: " & field[cfgObject1].text & " | " & field[cfgObject2].text`), reusing evals Hero
Lab already accepted rather than doing arithmetic in the label script itself. `left` is a reserved
script word in label scripts — don't use it as a variable name; rename to something like
`remaining` (legitimate layout properties like `portal[name].left` are unaffected). For panel
`<live>` expressions requiring multiple source tags, wrap in CDATA and require both:
`<live><![CDATA[hero#source.pA & hero#source.pB]]></live>` — a literal `&` outside CDATA is not
XML-well-formed, and checking only one toggle can show a panel when a required companion
source/resource bootstrap is actually absent. Within a `thing`, keep `<usesource>` before `<tag>`
elements — placing a new `<tag>` before an existing `<usesource>` produced
`Encountered unknown element tag 'usesource'` even though generic XML parsing passed.

## Catalog-first expansion before mechanics

When the user wants to expand the actual content catalog first and defer mechanics, treat that as a
substantive scaling step, not a text dump:

1. Extract a machine-checkable source catalog before writing: entry kind/name/source line/cost/
   source marker table; full body text for descriptions; an explicit exclusion list for nearby
   out-of-scope sections.
2. Split broad catalog work into compile-checkpoint slices by content family (e.g. all of category
   A first, all of category B second) rather than one large combined write — Hero Lab compile
   errors are otherwise hard to bisect.
3. Keep each slice catalog-only: one `thing` per named entry; full source text in description/
   summary; fixed point-ledger values where safe; defer AC/SR/DR/bonus-feat choosers/drawbacks/
   prereqs/activations/tag consumption to a later mechanics slice.
4. For a true "see text"/fully-variable cost, use field value `0` plus an explicit description note
   that the cost is not yet ledger-accounted — safer than guessing a cheapest tier and silently
   making the ledger wrong. Don't blindly trust an extractor that classifies "N points, see text" as
   null — if the heading has a real base cost plus optional extra spend, use the base cost now and
   defer only the optional extra.
5. Repeatability needs source-specific policy, not a blanket default: omit the "once per character"
   uniqueness flag only for genuinely uncapped repeatables after confirming the local idiom; for a
   source-stated bounded repeat ("may be taken a second time"), keep the uniqueness flag plus a
   deferred-repeat note rather than accidentally allowing unlimited copies.
6. Keep source markers (edition/book tags) out of the `name` field — put them in `summary`/
   description so names stay exact and sorting/search remain clean.
7. State explicitly whether a slice is append-only or also edits existing pilot entries.
8. Promote reviewer recommendations into writer-packet *requirements* that prevent bulk-generation
   drift: draft a small sample first, then require XML parse, id-collision grep, entry-count checks,
   fixed/null cost audits, and a check for no new undefined tag references, after each slice.
9. Restore or explicitly waive missing reviewer lanes before scaling a catalog — a skeleton-only
   waiver does not automatically cover a much larger catalog expansion; present a visible gate
   (wait for reset, extend a narrow catalog-only waiver, substitute reviewer, or pause).

**Catalog-slice verification** should independently check, not just trust the writer's report:
exact entry counts per family; exactly one cost field per thing; the correct base source on every
thing; no duplicate ids; no bracket source markers leaking into `name`; no unexpected new tags
except pre-existing consumed ones; and repeatability-flag correctness against an explicit per-entry
audit list (which entries should be repeatable vs. capped). Quarantine any entry that mimics an
existing shipped subsystem (e.g. a "drawback" that resembles a shipped casting-tradition drawback)
structurally, not just narratively — assert no child elements/tags/evals reference the shipped
subsystem's real accounting identifiers; those identifiers should appear only in explanatory
description text, if at all. After the writer reports structural grep checks, still independently
run a real XML parse (e.g. Python `xml.etree.ElementTree`), then route the actual full file plus
source JSON to review before asking the user to compile.

## Chooser-based mechanics

When a catalog-only entry is mechanically chooser-driven, don't avoid the slice just because a new
picker is required — classify it into an automatable model plus a product decision first:

- For a "for every N points, choose one X" pattern where every choice costs the same, prefer a
  repeatable fixed-cost-per-choice model over inventing a new variable-cost ledger — it preserves
  player intent and existing per-pick accounting; make the modeling choice visible in the
  description.
- Reuse existing chooser fields already on the compset rather than inventing new ones (e.g. a
  `UserSelect`-family field plus a `ChooseSrc` tag), guarded with `doneif
  (field[usrChosen1].ischosen = 0)` so an unchosen instance doesn't dereference a null pick.
- For typed competence-style bonuses, prefer an existing non-stacking macro pattern
  (`#applybonus[BonComp, field[usrChosen1].chosen, amt]`) over raw typed-field accumulation — don't
  claim non-stacking semantics from a raw `+=` on a typed field unless Hero Lab runtime actually
  proves it; reviewers should challenge raw accumulation claims.
- If duplicate choices across repeatable instances can't be safely prevented, disclose the
  limitation in the actual Hero-Lab-visible description/summary, not only in a checkpoint note.
- Keep eval arithmetic parser-safe — an explicit threshold ladder is acceptable and avoids nested
  `round()`/`minimum()` parser failures seen earlier in this workstream.
- Audit Hero Lab inline markup (e.g. `{i}`/`{/i}`) in visible descriptions after text edits — XML
  parsing won't catch unbalanced inline tags; count them explicitly before asking for a compile.
- Closure review for a chooser slice should confirm: the chooser renders on the intended table; the
  unchosen guard is safe; the typed bonus doesn't stack; duplicate-choice handling is disclosed;
  each repeatable pick spends the intended points; and prior fixed-entry/ledger invariants remain
  intact.

## Tag-based prereqs and adjacent-subsystem integration risk

Putting a tag family only on the initiating pick is enough for a first slice if nothing yet consumes
those tags. Before adding anything that would consume them (e.g. a feat prereq), choose and review
one explicit pattern (push the tag to the hero from the component, after confirming the exact local
syntax, vs. write prereqs against direct pick-presence checks) — don't assume a pick-local tag is
automatically visible to hero-level prereqs. For a first implementation pass, defer expanding a new
tag group entirely unless the current slice actually consumes it; every new tag is compile risk
without benefit until something reads it.

If a new entry resembles an existing shipped subsystem closely enough to tempt direct integration
(e.g. reusing a shipped casting-tradition's drawback accounting), treat that as a distinct,
higher-risk slice requiring its own dedicated review pass — direct integration can mutate real
accounting for an unrelated existing subsystem. Quarantine as text-only/deferred, or build a
separate parallel counter, until that dedicated review happens.

## User compile checkpoint template

Present a compact checklist with exact IDs after closure review — exact IDs are more valuable than
paraphrased symptoms when the user reports back:

1. Reload the target data source in Hero Lab and confirm no errors from the new files.
2. Enable the base product/source on a test hero.
3. Confirm the intended picker(s) appear with the intended entries.
4. Select the pilot entries and confirm the ledger/point values update as expected.
5. If a source toggle was added, confirm the checkbox appears under the intended house-rule parent
   and test both off/on states.
6. If a second list/picker is unexpectedly hidden, report that specifically — a related
   "AllowN"-style visibility helper is a likely narrow next fix to review.

Ask the user to report exact Hero Lab error text and referenced thing ids rather than paraphrased
symptoms.
