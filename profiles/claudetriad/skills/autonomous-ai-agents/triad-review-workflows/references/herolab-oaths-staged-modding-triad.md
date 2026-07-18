# Hero Lab PF1e staged modding triad pattern — USoP Oaths case

Use this reference when a Hero Lab Classic PF1e data-file mod is being planned or implemented through the Claude/Codex/Gemini triad and Hermes cannot run Hero Lab directly.

## Durable workflow lessons

- Treat Hero Lab as an external compile/test oracle. Hermes/Claude can inspect and edit XML-like `.user`/`.str`/`.1st` files, but the user must run Hero Lab compile/load checks. Every implementation slice should end in a small user-testable compile checkpoint.
- Keep Hermes as relay/control plane in the `claudetriad` profile. Claude is the sole normal writer; Codex/Gemini review; Hermes writes packets/state and verifies files, not repository/data-file implementation, unless explicitly asked.
- Avoid broad Windows searches. Use explicit Hero Lab data paths such as `C:/ProgramData/Hero Lab/data/pathfinder_test/` and explicit Hermes triad state paths. This prevents OneDrive/Dropbox/cloud hydration and keeps review packets source-bounded.
- Before inventing eval logic, inspect shipped Paizo/DDS/community data for the exact idiom. For Oaths, the useful local precedents were SoP drawback/boon resources/components, Configure-based selectable lists, source/house-rule definitions, and bootstrap `containerreq` timing.
- Store source extracts, local idiom notes, packets, reviews, user compile reports, and state under a workstream directory like `profiles/<profile>/triads/<slug>/` so context compaction does not lose the plan.
- When the user reports a Hero Lab compile screenshot, transcribe the exact thing id, bootstrap thing id, phase/priority, and earliest rule/script values. These values often give the precise one-line fix.

## Architecture lesson from the Oaths CP001 review

Initial hypothesis: a resource pair alone could model Oath points and Boon spending. Codex correctly blocked this: resources/panellinks are accounting/display, not a user-selection surface.

Revised safer pattern:

1. Use a bootstrapped `Configure` as the user-facing selection surface.
   - list 1 = Oaths
   - list 2 = Oath Boons
2. Use custom resources as the accounting ledger.
   - Oath picks grant points.
   - Boon picks spend points.
   - The 10-point cap is enforced in resource scripts, not by `cfgMax` selection counts.
3. Keep `Configure` count limits high or unbounded; do not use them as variable point budgets.
4. Start with a tiny vertical slice:
   - tag group / component skeleton
   - mechanic bootstrapping Configure + resources
   - one pilot Oath
   - one fixed-cost pilot Boon
   - no `.dat` UI edits, no chooser-driven boons, no full content dump
5. Ask the user to compile/load in Hero Lab before scaling to all Oaths and Boons.

## Component/compset pitfall

Do not infer that `component-as-compset` works just because a shipped thing says `compset="SoPDrawbk"` or `compset="SoPBoon"`. In the DDS pattern, the component and compset are both explicitly declared:

```xml
<component id="SoPDrawbk" ... autocompset="no" ...>...</component>
...
<compset id="SoPDrawbk">
  <compref component="SoPDrawbk"/>
  <compref component="Value"/>
  <compref component="Ability"/>
  <compref component="Tracker"/>
  <compref component="Domain"/>
  <compref component="Activated"/>
  <compref component="UserSelect"/>
  <compref component="SetName"/>
  <compref component="SpecialTab"/>
  <compref component="StatblName"/>
  <compref component="Custom"/>
</compset>
```

For Oaths, use explicit custom compsets with the same mix, e.g. `USoPOath` and `USoPOathBoon`, rather than relying on a generated compset or flipping to `autocompset="yes"`. Codex closure accepted the explicit compset fix and noted:

- `cfgAllow1="component.USoPOath"` / `cfgAllow2="component.USoPOathBoon"` should resolve once the explicit compsets exist.
- Mechanics bootstrapping resources/configures is valid and mirrors `mechSoP`.
- `hero.findchild[Resource,"thingid.resOathPts"]`, `hero.findchild[Resource,"thingid.resOathBoons"]`, and `hero.child[resOathPts]` are consistent with shipped `resSPDrawb` / `resSPBoon` idioms.
- `minimum()` is the correct Hero Lab script function shape for `min`-style caps; use phase ordering so Oath point grants run before boon cap calculation.

Do not let the checkpoint claim “selection is prevented” unless live Hero Lab proves it. Resource overages may only display validation/errors rather than preventing Configure selection. User compile checkpoints should ask where the resources/configure actually render, because no `panellink` / `.dat` UI was added in Slice A.

### Visible ledger fallback without `.dat` edits

If custom `Resource` picks with `panellink` do not appear where expected on an existing DDS/Spheres tab, do not keep iterating on `panellink` alone. For a narrow no-`.dat` checkpoint, surface the ledger on the existing `Configure` pick the user can already see:

- keep `cfgMax*` as high pick-count ceilings only if the UI/validation behaviour has been live-tested; if Hero Lab shows misleading `(N left!)` add rows or `Underspent: 0 of N` validation warnings, prefer unbounded `cfgMax*=-1` when local precedent supports it, and let the resource ledger enforce point overage;
- add a late display eval on the Configure, after resource math has settled, that reads the resource fields and writes a dynamic readout into compact `field[cfgObject*].text` labels; avoid long runtime `field[livename].text` because Hero Lab uses the Configure livename in headers and validation messages;
- explicitly label enough point state to distinguish Configure counters from Oath points, but do not put diagnostic prose into runtime strings;
- if Configure labels still do not render, the next narrow fallback is a bootstrapped no-mechanics informational special/helper pick with dynamic `livename`, before considering broader tab `.dat` layout changes.

USoP Oaths CP009 proved the Configure-label pattern but was too verbose: long `livename` text overflowed the orange header and polluted Validation Details, while `cfgMax=20` produced `(20 left!)` and `Underspent: 0 of 20` noise. CP010 then live-proved that `cfgMax1/cfgMax2=-1` is unsafe in this Configure context: Hero Lab treated normal selections as false `Too many ... have been added` count overspends. CP011's safer narrow pattern was: static `cfgMax*` defaults of `0`; a `Final` eval sets `cfgMax1/2 = cfgSpent1/2 + 1` to keep one add slot open without false overspend; `Render` only sets compact `cfgAddTxt*` labels; `livename`/`shortname` remain plain `Oaths`; compact `cfgObject1/2` labels carry the OP ledger (`Oaths [10 OP]`, `Oath Boons [6/10 OP; 4 left]` / `[11/10 OP; 1 over]`). Codex closure approved; live Hero Lab still must confirm the one-slot add row at 0/1/multiple picks. CP011b also exposed a strict Hero Lab child-order pitfall: within a `thing`, keep `<usesource>` before `<tag>` elements; placing a new `<tag>` before an existing `<usesource>` made Hero Lab report `Encountered unknown element tag 'usesource'` even though generic XML parsing passed.

CP012 explored a top-of-tab ledger. Important boundary: a bootstrapped `Configure` with no custom `.dat` panel appears to be rendered by Hero Lab's built-in unplaced-Configure fallback; no confirmed local idiom exposed the generated panel id, so do not claim you can safely insert portals into that same Oaths tab without finding that id. The narrow compile checkpoint used a standalone `ZZZ_USoP - Oaths - Panels.dat` with a separate `Oath Ledger` panel/tab. For panel `<live>` expressions with multiple source tags, wrap in CDATA and require both sources, e.g. `<live><![CDATA[hero#source.pDDSSoP & hero#source.pSoPHROath]]></live>`; a literal `&` outside CDATA is not XML-well-formed, and checking only the Oaths toggle can show a panel when the DDS SoP source/resource bootstraps are absent. CP012b live compile caught a label-script error in a `Resource`-bound template (`Template 'tmUSoPLdgr'` / portal `poUSoPLdgr` / `Error in right-side expression of assignment`); the safer `.dat` pattern is a normal global `lblNormal` portal with `<labeltext>` using `hero.childfound[resOathPts]` and `hero.childfound[resOathBoons]`, matching shipped Spheres global portal/resource-header idioms. Present this as an interim standalone-tab fallback, not the literal requested in-place top section, until live Hero Lab confirms it and/or the Configure-generated tab id is discovered.

## Configure Hero source-toggle pattern

If the user wants a subsystem optional in Configure Hero, model it as a selectable `.1st` source under the existing house-rule parent rather than always enabling the mechanic.

For USoP Oaths, the durable pattern was:

```xml
<source
  id="pSoPHROath"
  name="Enable Oaths system"
  selectable="yes"
  parent="pSoPHsRls"
  sortorder="20"
  description="Enables the Ultimate Spheres of Power Oaths system (Oaths, Oath Points, and Oath Boons). Requires Ultimate Spheres of Power to also be selected.">
  </source>
```

Then gate the mechanic's bootstraps, not every content pick:

```xml
<bootstrap thing="resOathPts">
  <containerreq phase="First" priority="50"><![CDATA[hero#source.pSoPHROath]]></containerreq>
  </bootstrap>
```

Keep content `usesource` on the product/source such as `pDDSSoP` when the new checkbox is a house-rule toggle, not the canonical publication source. This preserves the requirement that Ultimate Spheres of Power be enabled while the checkbox controls whether the optional subsystem is live.

## Bootstrap `containerreq` phase/priority pitfall

Hero Lab requires bootstrap conditions to run before the earliest rule/script on the thing being bootstrapped. A condition copied from another example at `First/500` may compile in one context but fail for another target. Example user-reported errors from the Oaths slice:

```text
Thing 'mechUSoPOath' - Condition phase/priority (First/500) for bootstrap thing 'resOathPts' occurs after earliest rule/script (First/100)
Thing 'mechUSoPOath' - Condition phase/priority (First/500) for bootstrap thing 'cfgUSoPOath' occurs after earliest rule/script (First/497)
```

The fix was to move all related bootstrap `containerreq` gates to an earlier priority (`First/50`), including the sibling bootstrap that had not yet errored, so all source-toggle conditions execute before target scripts:

```xml
<containerreq phase="First" priority="50"><![CDATA[hero#source.pSoPHROath]]></containerreq>
```

When choosing a priority, use the exact error's earliest rule/script as the upper bound and prefer a conservative earlier value. If Hero Lab reports a still-earlier conflict, lower the priority again; the compile oracle is the user's Hero Lab run.

## Source/body text and pilot-slice choices

For a pilot slice, prefer simple fixed-cost content even if the initial plan named a different example. In the Oaths session, Claude correctly switched:

- from `Oath against Magic` (3 points) to `Oath against Artifice` (1 point), because the slice wanted a simple cost-1 Oath;
- from `Accelerated Recovery` (3 points and level-scaling) to `Shielded Form (Su)` (1 point), while leaving its AC bonus text-only until a total-character-level idiom is confirmed.

When an ability’s actual mechanical automation needs an unconfirmed field or macro, keep it text-only for the compile skeleton and explicitly report the deferral. For later Shielded Form automation, Codex suggested investigating `#totallevelcount[]` or `herofield[tHitDice].value`; do not guess `field[xTotalLev]` on a bare custom compset.

## Catalog-first expansion before mechanics

When the user wants to "expand the actual Oath/Boon catalog first" and defer mechanics, treat that as a substantive scaling step, not just a text dump:

1. Extract a machine-checkable source catalog before writing:
   - table of entry kind/name/source line/cost/source marker;
   - full body text for descriptions;
   - explicit exclusion list for nearby but out-of-scope sections such as Advanced Fate Talents and Oath Feats.
2. Split broad catalog work into compile-checkpoint slices. For the USoP Oaths case, the approved split was:
   - Oaths first: all 23 Oaths in `ZZZ_USoP - Oaths - Oaths.user`;
   - Boons second: all 32 Oath Boons in `ZZZ_USoP - Oaths - Boons.user`.
   Avoid one large 55-entry write because Hero Lab compile errors are otherwise hard to bisect.
3. Keep the slice catalog-only:
   - one Hero Lab `thing` per named wiki entry;
   - full source text in description/summary where appropriate;
   - fixed Oath/Boon point ledger values where safe;
   - defer AC, SR, DR, bonus feat/talent choosers, drawbacks, prereqs, defiance penalties, atonement automation, activations, and feat/tag consumption.
4. For true `see text` / fully variable costs, use field value `0` plus an explicit description note that the cost is not yet ledger-accounted and mechanics are deferred. This is safer than guessing a cheapest tier and silently making the ledger wrong.
5. Do **not** blindly trust an extractor that classifies `N Oath points, see text` as null. If the heading has a real base cost plus optional extra spend, use the base cost now and defer only the optional extra spend. In the USoP Oath Boon catalog:
   - `Enhanced Armaments (Su)` uses base `BoonPtCost=2`, with extra spend deferred.
   - `Enhanced Defenses (Su)` uses base `BoonPtCost=1`, with second-application support deferred.
6. Repeatability needs source-specific policy:
   - omit `uniqueness="useronce"` only for genuinely uncapped repeatables after confirming local Hero Lab idiom;
   - if a source allows a bounded repeat such as "may be taken a second time," do **not** omit uniqueness and accidentally allow unlimited copies. Use `useronce` plus a deferred-repeat note until a max-2 idiom is reviewed, or split into explicit variants in a later mechanics slice.
7. Keep source markers (`[DbH]`, `[SM—]`, `[Alienist HB]`, `[Gravecaller's HB]`, `[3PP]`) out of the Hero Lab `name` field. Put them in `summary` and/or description so names remain exact user-facing entry names and sorting/search stay clean.
8. If normalizing existing pilot descriptions while adding new entries, say so explicitly: "append N new things plus targeted pilot description/summary edit." Do not call the slice append-only if it edits existing pilot entries.
9. Promote reviewer recommendations into writer packet requirements when they prevent bulk-generation drift: draft a 3-entry sample first, then require XML parse, id-collision grep, entry-count checks, fixed/null cost audits, and no new undefined tag references after each slice.
10. Restore or explicitly waive missing reviewer lanes before catalog scaling. A skeleton-only waiver does not automatically cover a 55-entry catalog expansion; present a visible gate such as wait for Gemini/agy reset, extend a narrow Codex-only waiver for catalog-only entries, use a substitute reviewer, or pause.

### Catalog slice verification lessons from CP006/CP007

When scaling from pilot entries to the full catalog, make the writer packet machine-checkable and then independently verify the actual file before user compile:

- Generate per-slice JSON extracts with final `target_id`, implemented cost, source marker, repeatability, and cost-policy fields. Give Claude those IDs/costs verbatim; do not ask the writer to re-derive abbreviations during the write.
- For Oaths, verify exactly 23 `oathUSoP*` things, one `OathPtVal` per thing, `pDDSSoP` source on every thing, no duplicate ids, no bracket source markers in `name`, and no new `SwornOath` tags except pre-existing consumed tags. Variable Oaths such as Forbidden Knowledge can be `OathPtVal=0` only with an explicit deferred-choice note.
- For Oath Boons, verify exactly 32 `boonUSoP*` things, one `BoonPtCost` per thing, `pDDSSoP` source on every thing, no duplicate ids, no bracket source markers in `name`, and a cost audit against the implemented-cost table. In the USoP catalog: Enhanced Armaments = 2, Enhanced Defenses = 1, On Pain of Death = 0, true see-text variable boons = 0 with deferred-spend notes.
- Repeatability audit for Boons must be exact: omit `uniqueness="useronce"` only for Advanced Ability, Enhanced Armaments, Imbued Spell, Integral Oath, Maneuver Expert, Momentary Spell, and Secret Tongue. Keep Enhanced Defenses `useronce` with a deferred-second-take note until a max-2 idiom is reviewed.
- Quarantine `Drawback (Su)` structurally, not just narratively: no child elements/tags/eval scripts should reference `resSPDrawb`, `resSPBoon`, `SoPDrawbk`, `sopDb*`, or shipped SoP drawback accounting. If those identifiers appear, they should appear only inside explanatory description text.
- After Claude reports structural grep checks, Hermes should still run a real XML parse with Python `xml.etree.ElementTree` when possible. Then route the actual full file plus source JSON to Codex before asking the user to run Hero Lab.
- User compile checkpoints should include runtime spot checks for representative fixed-cost, zero-cost, variable/deferred, repeatable, and cap-overage cases rather than only asking whether the file compiled.

## Sworn Oath tags and future feat prereqs

Putting `SwornOath.*` only on the Oath pick is enough for Slice A if nothing consumes those tags. Before adding Oath feats, choose and review one of these patterns:

- push Oath tags to the hero from the Oath component (`hero.pushtags[SwornOath.?]` or equivalent, after confirming syntax in local data), or
- write feat prereqs against direct pick presence / `HasAbility`-style checks.

Do not assume pick-local tags are visible to hero-level prereqs. For catalog-only expansion, defer `SwornOath` tag-group expansion entirely unless a current slice consumes the tags; otherwise every new tag becomes compile risk without benefit.

## SoP Drawback/Boon integration pitfall

USoP Oath Boon `Drawback (Su)` looks similar to Spheres casting drawbacks, but direct integration is risky. The shipped SoP drawback component mutates real casting-tradition accounting (`resSPDrawb`, `resSPBoon`, `SphOfPow.DrawbkGen`, bonus talent behavior, incompatible drawbacks, etc.). For a first Oaths implementation, quarantine this boon as text-only/deferred or use a separate Oath-only counter. Do not forward into real SoP drawback accounting without a dedicated review pass.

## Reviewer quota / missing-lane gate

If a reviewer lane is transport-blocked (for example Antigravity/Gemini quota returns no `TRIAD_REVIEW`), record it as **no verdict**, not approval. Route the available blocking review back to Claude for a `TRIAD_RESOLUTION`, then ask the user whether to:

- waive the missing reviewer for a narrow low-risk slice,
- wait for quota reset,
- use a substitute reviewer, or
- pause.

For skeleton-only Hero Lab slices, a reasonable recommendation is a narrow waiver for Slice A/B with Gemini restored before scaling into substantive content, but this must be a visible user decision. Record the waiver scope in state, and restore Gemini/agy review before scaling beyond pilot content.

## User compile checkpoint template

After Codex closure, present a compact checklist with exact IDs. For the Oaths Slice A skeleton, the useful checklist was:

1. Reload `pathfinder_test` in Hero Lab and confirm no errors from the new `ZZZ_USoP - Oaths ...` files.
2. Enable `Ultimate Spheres of Power` / `pDDSSoP` on a test hero.
3. Confirm the Oaths Configure picker appears.
4. Confirm list 1 shows the pilot Oath and list 2 shows the pilot Boon.
5. Select the pilot Oath and confirm Oath Points reaches 1.
6. Select the pilot Boon and confirm Oath Boon Points max/spent reaches 1 if visible.
7. If adding a source toggle, confirm the checkbox appears under the intended House Rules parent and test both off/on states.
8. If the second Configure list is hidden, report that specifically; `Helper.Allow2Abil` is a likely narrow next fix to review.

Ask the user to report exact Hero Lab error text and referenced ids. For this class of work, exact ids are more valuable than paraphrased symptoms.

## Packet contents that helped

- Full source extraction and a short heading/index file rather than relying on the live web page during every agent call.
- A local idiom note with exact file paths and line anchors for shipped data examples.
- Reviewer packet focused on compile risk, UI selection surface, resource accounting, source/tag collision, source-toggle semantics, bootstrap timing, and whether integration with existing SoP systems could corrupt accounting.
- Resolution packet that forced Claude to address every `changes_required` item before any file writes.
- User-facing compile checkpoints that name exact ids to report (`mechUSoPOath`, `cfgUSoPOath`, `resOathPts`, `resOathBoons`, etc.) so screenshot/error reports route directly to the failing XML.
