# Commercial documents: contract/SOW drafting and financial workbook modeling

Consolidated from the QCellect/Magi RAG contract-drafting workstream and financial-workbook
(`.xlsx`) modeling sessions. Use whenever a triad is producing a high-stakes commercial/legal draft
(contract, SOW, engagement letter) or a versioned financial model grounded in repo/wiki/source
material. Both share the same underlying discipline: source-grounded drafting, adversarial review
before delivery, and a final read-back verification pass rather than trusting self-reported edits.

## Contract / SOW drafting triad pattern

### Source discovery before drafting

Search only the explicit repo path — don't broad-scan user home directories. Read the newest
product/spec/plan/sign-off artifacts, but avoid importing their internal filenames into the final
contract if the user wants a standalone agreement. If the user says a prior contract exists but none
can be found in accessible repo/session/wiki sources, state that limitation plainly and draft a
standalone replacement/update rather than inventing prior terms.

### Drafter writes, reviewers are adversarial

Have the drafter write the contract file; give both reviewers the full draft plus a focused packet
asking for blocking issues, non-blocking issues, and exact redlines. Treat a concrete
`changes_required` from either reviewer as controlling — send a focused revision packet back rather
than summarizing around it — and re-run closure review on the **current** draft, not the old one.

### Commercial-instruction fidelity checks

Translate business phrases into contract mechanics and challenge ambiguities explicitly — e.g.
"paid on delivery" may mean a final-package invoice on delivery, not milestone invoices payable
only after acceptance. Check cap language is consistent across every clause that could touch money:
fees, pass-through costs, hosting, AI/model usage, change orders, termination, liability, and
post-engagement support. Check a term-cap against tolling/dependency clauses — if the user wants an
absolute cap, client-caused delays can toll review/payment or excuse dependent criteria, but should
not automatically extend the provider's work obligation past the cap. If milestones are meant to
structure scope rather than billing, call them "delivery/acceptance gates" or "scope checkpoints"
and use fee splits only as internal allocation math for early termination/change control.

### Promotional-use / IP clauses

Separate three surfaces explicitly: anonymized/non-confidential demos (freely usable); private
investor/fundraising/sales discussions that may identify the client if under confidentiality
obligations; and public use of the client's name/logo (may require prior written approval, not
unreasonably withheld/delayed). Protect the client's confidential corpus/data while preserving the
provider's right not to disclose its own source code, prompts, models, architecture, pipelines,
tooling, or general know-how. Clarify precisely what the client receives (deployment-specific
configuration/content/runbooks/outputs) vs. what the provider retains (background technology and
reusable improvements).

### Acceptance-criteria pitfalls

Avoid impossible gates — use "the lesser of N reviewed documents or all pilot documents" when pilot
size may be below the stated review count. Avoid "provisional" criteria inside an executable
agreement — make thresholds binding defaults at signing unless changed by signed change order, or
explicitly gate execution on confirming them before signing. For LLM/AI evaluation gates, avoid a
single-edge-case all-pass gate unless the business truly accepts that risk; consider a percentage
gate for edge cases like ghost/no-decision outputs instead.

### Verification before delivery

Read the final file back; search for stale contradictory phrases (monthly billing language, old
dollar amounts, "payable upon acceptance" if delivery invoicing was actually required, pass-through
above the cap, tolling past the term cap, pro-rated in-progress payments, external spec/
implementation-plan references that shouldn't leak into the contract body). Run `git diff --check`
or equivalent whitespace/syntax hygiene if working in a repo. Report the exact file path, reviewer
verdicts, and unresolved bracketed legal/business items.

### Follow-on review of a counterparty-redlined agreement

When the user brings a newer counterparty-redlined/current agreement and asks whether to proceed:

1. Treat the newest attached/live document as authoritative over prior repo drafts. If it requires
   sign-in to view live, say so and analyze the attached/exported copy instead of pretending live
   access succeeded.
2. Compare current vs. prior from the user's actual commercial posture (provider or client).
   Separate real blockers before signature/real-data processing from negotiable redline asks from
   ordinary execution blanks from implementation prerequisites.
3. For prototype/data-processing agreements specifically, scrutinize: payment timing/holdbacks vs.
   delivery-invoice language; term cap vs. deficiency tail; whether the corpus/data is represented
   as non-confidential/non-proprietary and whether that representation is factually true; provider
   governance/zero-retention/no-training gates if real confidential data may be processed; newly
   hard-gated deliverables added at the same price; handoff-package conflicts with background-
   technology exclusions; fallback query-set approval loops and subjective reviewer gates (define
   any subjective term like "coherent" precisely); promotional/reference asymmetry, especially
   private NDA-covered investor references.
4. Deliver a pragmatic go/no-go recommendation (e.g. "acceptable to proceed with mock-data
   scaffolding, but do not process real corpus until corpus authorization/signature prerequisites
   are complete").

### Aligning companion specs/plans after an agreement is approved

When an approved agreement supersedes earlier repo specs, implementation plans, one-pagers, or
acceptance docs: **do not renegotiate or rewrite the agreement** — treat it as source of truth and
align companion docs only, adding an explicit note that specs/plans are engineering companions and
the agreement controls commercial/legal/data/acceptance terms. Convert product framing to match (if
the agreement makes cited summaries primary, remove decision-record-only schemas and language;
model `supported_answer | no_supported_answer` and broad question categories first, keeping any
decision-card-style output optional/prototype-only for documented decision queries with explicit-
only and ghost-decision safeguards preserved). Clean commercial/governance drift (replace monthly/
pass-through/T&M framing with the approved cap/payment/holdback/usage-pause terms; replace old hard
zero-retention/no-training gates with the actual approved posture — identification/disclosure +
client authorization — keeping no-training/no-retention only as internal diligence, not an added
acceptance gate). De-name stale specifics (hard-coded corpus folders, pilot examples, specific cloud
vendors become M0-confirmed candidates or planned defaults unless the agreement makes them
binding). Preserve background-technology limits explicitly in handoff language (client-specific
configuration/settings/prompts/evaluation artifacts only, not reusable source/prompts/models/
architecture/pipelines/tooling/frameworks/know-how). Triage adjacent stale docs deliberately — don't
edit an unrelated old benchmark or contract-type draft just because stale terms appear elsewhere;
flag a stale contract-type doc under a "do not edit the contract" instruction as an explicit owner
decision (mark superseded, archive, or reconcile separately) rather than silently touching it.
Verify with stale-term searches and `git diff --check`, but interpret hits manually — phrases like
"no monthly," "not pass-through billed," or "AWS planned default" can be *aligned*, not stale.

### Reviewer prompts and stale-phrase search for this class

Ask reviewers whether the payment trigger matches the user's business instruction; whether cap/
term/payment/tolling clauses are internally consistent; whether deliverables and acceptance criteria
are fully in the contract body; whether promotional-use language gives practical investor/marketing
rights while protecting confidential data; whether a newer counterparty draft changed data/
confidentiality assumptions, provider gates, handoff/IP obligations, or hard acceptance surfaces;
and for exact clauses/lines needing redlines. A useful final search pattern:

```text
monthly|5,000|payable upon acceptance|pro-rated|accepted-milestone invoice|subject to Section 6 tolling|pass-through|exceed the Cap|specification|implementation plan|external specification
```

Interpret every hit manually — some are valid because they say the old term is superseded or no
longer required. If a reviewer lane's auth/quota fails before producing a verdict, record
`no_verdict` and report partial reviewer coverage rather than full triad consensus.

## Financial workbook / Excel model update lessons

### Class pattern

1. **Version, don't mutate.** Copy the latest workbook to the next semantic version and leave the
   source byte-identical; hash the source before and after.
2. **Read governing cards/handoffs first** for explicit tab requirements, source-of-truth
   assumptions, sanity targets, out-of-scope items, and any rationale that must survive as a
   workbook note.
3. **Add self-contained tabs when requested** — prefer one editable assumptions tab plus one output/
   model tab, with yellow/input cells clearly distinguished from gray/derived cells.
4. **Keep inputs adjustable** — financing values, pool sizes, dilution toggles, valuation anchors,
   and voting ratios should live in input cells/dropdowns, with formulas referencing those cells
   rather than hardcoding scenario numbers.
5. **Separate economics from control** — for cap-table work, show fully diluted economic ownership
   and voting power in separate columns for every round; preserve governance rationale as notes, but
   keep charter/license/legal mechanics out of the math unless explicitly in scope.
6. **Model approximation honestly** — if a source-card sanity percentage is rounded planning
   shorthand, add a visible reconciliation/explicit knob rather than burying an unexplained formula
   fudge.

### Excel implementation notes

Use Excel COM/`win32com.client` for workbook surgery when cached formula values matter — run
`CalculateFullRebuild()` and `SaveAs(..., FileFormat=51)`. `openpyxl` can inspect structure, ZIP
validity, formulas, and cached values, but does **not** calculate formulas and can strip caches on
save — use it read-only for checks unless deliberately rebuilding with Excel afterward. On Windows,
native processes launched from Git Bash can leave `.xlsx` files locked if a verification process
hangs; before rerunning a patch that overwrites the destination, check for and terminate stale
verification processes, then confirm with a rename round-trip on the workbook. Verify the final
workbook as an `.xlsx` ZIP (`ZipFile.testzip()`), inspect `xl/workbook.xml` sheet names when needed,
and hash both source and destination. Don't trust self-reported workbook edits — read back key cells
after Excel recalculation and preserve an audit JSON/Markdown summary beside the workbook.

### Useful final report contents

Output workbook path; added tabs and what each does; baseline recalc values for the source-card
sanity checks; source-workbook unchanged hash and destination-workbook hash; supporting script/audit
paths; any modeling caveat or explicit reconciliation knob added.
