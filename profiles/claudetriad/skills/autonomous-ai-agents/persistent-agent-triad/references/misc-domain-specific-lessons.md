# Misc Domain-Specific Lessons

Scope: three unrelated but real, narrow-domain lessons that don't fit any other consolidated reference file — opaque embedded-DSL debugging (Hero Lab), a wording/branding finalist-review procedure, and env-file grant-exposure security gates. Each section stands alone.

## Hero Lab / opaque embedded-script DSL debugging

Durable lesson: for external DSLs with opaque script bodies (Hero Lab `<eval><![CDATA[...]]></eval>` blocks, game-editor scripts, config-embedded mini-languages), **static XML/JSON/YAML well-formedness only proves container syntax** — it says nothing about whether the embedded script itself parses/compiles. Only the real external compiler/tool (or the user running it) is the actual validator.

### Debugging approach when you cannot run the target compiler yourself
1. Treat user screenshots/error dialogs as the authoritative failing-loop signal.
2. Transcribe the exact object/Thing id, eval-script number, and reported line number.
3. Extract the relevant `<eval>` body and re-number CDATA lines starting at 1 — the tool's reported line numbers refer to the script body, not the surrounding file.
4. Map reported lines to exact expressions before proposing a fix.
5. Compare the failing expression shape against complete local precedents for both the macro/function choice and the expression *shape*. Do not generalize from "a simple macro is supported" to "therefore a more complex nested-expression form of it is also supported."
6. Prefer boring, precedented script constructs over clever closed-form formulas when the external compiler is the only real validator.
7. After patching, re-run static (XML) checks but report them only as well-formedness checks, not compile proof — be explicit that real compile/reload success is still needed from the user/tool.

### Example root-cause pattern
An eval script used nested function/arithmetic composition (`bonus = minimum(5, 1 + round((lvl - 6) / 3, 0, -1))`) — local precedent supported simple macros and `round(x/3,0,-1)` alone, but not parenthesized arithmetic nested inside `round()` nested inside `minimum()`. The parser choked on the nested expression shape even though it was mathematically valid.

### Safe fix pattern — prefer explicit threshold ladders over clever closed-form scaling formulas
```
bonus = 0
if (lvl >= 18) then
  bonus = 5
elseif (lvl >= 15) then
  bonus = 4
elseif (lvl >= 12) then
  bonus = 3
elseif (lvl >= 9) then
  bonus = 2
elseif (lvl >= 6) then
  bonus = 1
  endif

doneif (bonus = 0)
#applybonus[tACDeflect, hero.child[ArmorClass], bonus]
```
For multi-part effects, avoid an early `doneif` after the first ladder if it would skip later independent effects — guard each effect separately:
```
if (sv <> 0) then
  #applybonus[svResist, hero.child[svAll], sv]
  endif

if (na <> 0) then
  #enhancementbonus[hero.child[mNatural], na]
  endif
```

### Confirmed Hero Lab runtime idioms
(PF1e Oath-Boon-style level-derived bonuses, proven by actual user compile/reload, not just static review.)
- `#applybonus[tACDeflect, hero.child[ArmorClass], bonus]` — typed deflection AC bonus.
- `#applybonus[svResist, hero.child[svAll], sv]` — typed resistance bonus to all saves.
- `#enhancementbonus[hero.child[mNatural], na]` — typed enhancement bonus to natural armor.
- `#applysr[11 + lvl]` — self-bootstraps/renders spell resistance (`xSplRs`) in this context.
- `PostAttr` / `10000` is an acceptable phase/priority for level-derived boon bonuses (total level is available; AC/saves/SR consume the values by then).
- Still test typed-bonus stacking at runtime (e.g. cloak of resistance, amulet of natural armor) — static review only verifies target buckets; only the real tool confirms character-sheet breakdown and non-stacking behavior.

When a user reports runtime success, immediately record BOTH the parser lesson and any newly proven engine idioms (macro behavior, phase/priority, stacking behavior) — not just "the error is fixed."

## Wording/branding finalist review procedure

### Mission/wording finalist review procedure

Trigger: a strategic/creative wording workstream (mission, vision, credo, deck spine, public positioning) is down to a small finalist set, but the user wants to reconsider against earlier research/team-preference context, especially when reviewer consensus rests heavily on one argument.

#### Procedure
1. Recover criteria before re-ranking — pull preserved best-practice criteria, original user preferences, meeting/team-preference notes, prior candidate board, latest reviewer objections. Treat a compressed handoff checklist as *criteria*, not as an exact source quote, unless the raw source excerpts are actually available.
2. Ask the lead model for a scorecard AUDIT, not just another ranking — require explicit rows for: verb-led, word count, concrete-noun-up-front/resonance-at-end, named beneficiary, outcome not activity, no buzzwords, real point of view, layer separation (vs adjacent mission/vision/credo text), the "so that" test, the "obituary test", sayability, non-jargony voice, team-fit risk, guardrail compliance.
3. Separate evidence from consensus — an earlier worksheet/meeting artifact can support that a theme *mattered*, but must not be promoted into "team consensus on this exact wording" unless the record actually shows ratification; keep unknown participants explicitly unknown.
4. Use variants as diagnostics only — tightened trims/grammar fixes/lane-specific cards drafted to test tradeoffs must be labeled provisional/diagnostic and not smuggled into the finalist set without an explicit user decision.
5. Route reviewers at the actual crux — ask them to contest specific scorecard rows and the specific disagreement (e.g. "does this phrase already carry an implied outcome?", "is a cross-layer echo harmless mantra reinforcement or costly duplication?", "does this trim preserve cadence?") rather than just stating a preference.
6. Discount text-only reviewer consensus on sayability — if all model reviewers agree against the option that actually wins read aloud, explicitly warn that text-only reviewers cannot hear cadence, and offer a read-aloud protocol instead of treating model consensus as final.
7. Return explicit user gates as plain text options (not just a UI picker) since the user may not see interactive choice widgets.

#### Pitfalls
Don't let one dominant argument crowd out mission-statement craft generally; don't treat every adjacent-layer echo (verbatim mantra reuse vs thematic vision echo vs credo/method collapse) as equally costly — they're different problems; don't mark a guardrail-failing prior option as a live contender (rank it by salvage/phrase-bank value instead); don't report a diagnostic variant as a new candidate or an architecture redesign; don't claim a team has "ratified" specific wording or a participant's position unless the source actually says so.

#### Output shape
Side-by-side reviewer rankings, a short explanation of what changed from the previous pass, the live crux in one sentence, a read-aloud test for cadence-sensitive options, explicit lettered/text decision options, and a final structured block with reviewer verdicts, open gates, guardrails, and the next decision queue.

### Purpose/mission/vision/slogan/credo taxonomy and slogan stress-test

Separate artifact "jobs" before scoring any wording candidate: **purpose** (why we exist), **mission/method** (who/what/how/action), **vision** (future state), **slogan/mantra** (repeatable voice), **credo** (internal convictions that bite when costly). Watch for off-by-one labeling between a team's internal naming and industry vocabulary — what a team calls "mission" may match industry "purpose" and vice versa; treat that as an external-labeling issue, not grounds to rename the internal architecture, unless asked. Short consumer-brand examples (6-9 word taglines) are cautionary, not decisive — such lists often mix taglines/purposes/missions and shouldn't become a hard word-count veto for a more complex internal purpose statement.

#### Slogan stress-test pattern
Use a memorable slogan-like example to test category boundaries. The Portal/Aperture line "We do what we must because we can" is excellent slogan craft (short, active, memorable, voice-rich) but a bad mission function: no stable beneficiary, no outcome, capability used as the moral warrant, and critically **it forbids nothing**. Two criteria worth adding to any wording scorecard:
1. **Constraint test** — what does this sentence actually rule out in a real product/strategy decision?
2. **Moral warrant / permission structure** — does the line justify action from capability ("because we can") or from a relationship/beneficiary/obligation/desired outcome? The lesson isn't "shorter wins" — it's that memorability can hide a failure to actually guide behavior.

#### Decision-closure procedure once a wording line is chosen
1. Record the exact relationship (primary / fallback / not-chosen runner-up) — don't keep all finalists "live" going forward.
2. Have the lead model author the decision memo and update local workstream state.
3. Preserve prior artifacts under a `history/<checkpoint-date>/` path before replacing top-level ones.
4. Update every dependent artifact: candidate list, discussion/ratification board, any external board/readme package, state file, stakeholder prep docs.
5. If old board data remains historical, create clearly separate current/ratification data files rather than leaving one package half-historical, half-current.
6. Keep diagnostic-only variants labeled as diagnostics, not new candidates or architecture changes.
7. Keep wiki/public-facing gates closed until actual team ratification has happened.

#### Partial-writer recovery
If the lead model hits a max-turns or permission error partway through writing artifacts, inspect and verify the partial artifacts directly rather than blindly retrying the whole packet; update any stale state fields yourself from the verified partial content if needed; send a narrow follow-up packet only for the missing artifact class; require/verify a fresh checkpoint after the narrow pass. The durable lesson to keep is the recovery pattern itself (verify partials → narrow continuation → keep historical/current artifacts separated), not the specific transient failure.

## Env-file grant-exposure security gates

Use this pattern when a live/server gate exposes behavior by editing an env-file grant or feature flag and restarting a process. Distilled from a Hyperon Wiki AtomSpace Gate 8 read-grants review, but the pattern is class-level: any exact packet that writes an env value later sourced by shells/process managers has the same hazards.

### Guard the approval boundary
- Treat read exposure / grant exposure as a separate approval boundary even if prerequisite gates are green.
- The exact approval should name all operator-supplied decisions, the proof mode, and the exact reviewed script hash.
- Do not let broad phrases like "continue" or earlier multi-gate intent collapse the exact packet/review/approval boundary.

### Shell-safety for env-file values
If the script writes an unquoted env line such as:
```bash
ATOMSPACE_READ_GRANTS=$PRINCIPAL
```
then the value must be safe to source unquoted. Either:
1. use a narrow allowlist before any mutation and before any env sourcing, e.g. `[A-Za-z0-9:_@.+-]` plus any domain-specific required delimiter; or
2. halt and author a quoting-safe revision that writes/parses the value correctly.

Do not approve an unquoted rev for a real principal/sub/value that needs spaces, quotes, commas, semicolons, dollars, backticks, parentheses, shell glob metacharacters, or other shell syntax.

### Never source unchecked grant expressions
Before `. "$ENV_FILE"`, perform a **non-evaluating** text inspection of the relevant line(s):
- Main exposure scripts that expect zero existing grants should refuse to source if a nonempty grant already exists.
- Postverify scripts should inspect exactly one grant line, validate it, and compare sha256/length to the approved value before sourcing.
- Duplicate grant lines should block.
- The literal should not be printed; use sha256, length, booleans, and counts.

### Process env after restart is authoritative
After editing the env file and restarting the process:
- Read the live process `/proc/<pid>/environ` with a fail-closed statement-form helper.
- Extract the grant from the actual restarted process env, not the caller shell and not just the env file.
- Re-validate shell safety and compare only hash/length to the approved value.
- Check sibling processes that should remain ungranted (for example worker/drain) still have zero grants.

### Service command shape
Exact packets should be noninteractive:
```bash
sudo -n systemctl restart "$UNIT"
```
Avoid promptable `sudo systemctl ...` in reviewed automation. Count service mutations explicitly in the packet/audit: exactly one intended restart if that is the boundary; zero non-restart service mutations; zero postverify service mutations.

### Proof-mode honesty
A `state_only` or composition proof can be legitimate under a no-token-minting constraint, but must not be overclaimed. It can prove things like:
- the granted value composes to the expected scope in source-level grant logic;
- a non-granted value composes to no scope;
- unauthenticated HTTP is rejected.

It does **not** prove full authorized-200 or wrong-scope-403 behavior with real minted tokens. Label the proof mode in the approval text and in final reports.

### Backup and cleanup boundary
If the env edit creates a same-permission backup of a secrets-bearing env file, assume that backup may contain secrets. Keeping it may be appropriate for rollback, but rollback/cleanup is a separate reviewed and approved boundary. Do not auto-clean or auto-rollback from within a narrow exposure gate unless that exact behavior was reviewed.

### Static audit pitfalls
- Run `bash -n` on the exact extracted files.
- Compare source pins against a fresh read-only live refresh if source identity matters.
- Use comment-stripped executable-line counts for dangerous action tokens so safety prose does not false-fail.
- Distinguish raw literal echoes from hash/length echoes; variables like `*_SHA` and `*_LEN` are not the secret literal.
- Count fixed temp paths, service mutations, sidecar/drift/reconcile/bootstrap terms, payload/token terms, and green/blocked sentinels separately.
- If Hermes makes a checkpoint-only mechanical staging correction after Claude authoring, document it in the reviewer packet and route the corrected exact artifact back to Codex/reviewers before asking for approval.
