# Contracts, workbooks, and contract-to-implementation (RAG) review

Read this when the triad is reviewing a commercial/legal draft (contract, SOW, engagement letter,
counterparty redline, companion spec), a versioned financial workbook, or implementation work that
a signed agreement drives (the QCellect RAG build, its data-provenance/PHI gates, AWS cutover).
Drafting craft lives in `business-contract-drafting`; workbook mechanics live in
`financial-workbook-modeling`. This file holds the reviewer challenges and triad-specific gates.

## Contract / SOW review loop

- Claude drafts and writes the file. Both reviewers get the full current draft plus a focused
  packet asking for blocking issues, non-blocking issues, and exact redlines. Put the user's business
  instructions in the packet as hard constraints and ask reviewers whether the clause mechanics
  actually implement them.
- A concrete `changes_required` from either reviewer controls: send a narrow revision packet to
  Claude, then run closure review on the **current** draft, never the pre-revision one.
- Source grounding, self-contained deliverables, IP buckets, and promotional-use drafting: load
  `business-contract-drafting`. If a prior contract is referenced but cannot be found in accessible
  sources, say so and draft a standalone replacement; never invent prior terms.
- Report: file path, each verdict (`no_verdict` = missing coverage), unresolved bracketed items.

### Reviewer challenge list (put these in the packet)

- **Payment trigger vs business instruction.** "Paid on delivery" may mean one final-package
  invoice on delivery, not milestone invoices payable after acceptance. If milestones structure scope
  rather than billing, they should read as delivery/acceptance gates or scope checkpoints, with fee
  splits only as internal allocation for early termination/change control.
- **Cap leakage.** Is the cap consistent in every clause that can touch money: fees, pass-through
  costs, hosting, AI/model usage, change orders, termination, liability, post-engagement support?
- **Tolling vs term cap.** With an absolute term cap, client-caused delay may toll review/payment or
  excuse dependent criteria, but must not silently extend the provider's work obligation past the cap.
- **Acceptance criteria.** Flag impossible gates (use "the lesser of N reviewed documents or all
  pilot documents" when pilot size may be below N); "provisional" thresholds inside an executable
  agreement (make them binding defaults changeable only by signed change order, or gate signature on
  confirming them); a single-edge-case all-pass gate on LLM evaluation (consider a percentage gate for
  ghost/no-decision outputs unless the business truly accepts all-pass risk); subjective terms such
  as "coherent" left undefined; are all deliverables and criteria in the contract body?
- **Promotional use / IP.** Three separate surfaces: anonymized/non-confidential demos; private
  investor/sales references under confidentiality (may identify the client); public name/logo use
  (prior written approval, not unreasonably withheld). Confidential client data protected, while the
  provider keeps the right not to disclose its source, prompts, models, architecture, pipelines,
  tooling, and know-how. What the client receives (deployment-specific config/content/runbooks/
  outputs) vs what the provider retains (background technology, reusable improvements) is explicit.
- **External-doc leakage.** Specs, implementation plans, and internal filenames used as source
  context must not become controlling references in the contract body.
- Ask for exact clauses/lines needing redlines, not general impressions.

### Stale-phrase search before reporting done

Read the final file back and search for contradictory leftovers, then interpret every hit by hand
(some hits correctly say the old term is superseded). A pattern that worked:

```text
monthly|5,000|payable upon acceptance|pro-rated|accepted-milestone invoice|subject to Section 6 tolling|pass-through|exceed the Cap|specification|implementation plan|external specification
```

Run `git diff --check` when the draft lives in a repo.

## Counterparty-redlined agreement ("should we proceed?")

1. The newest attached/live document is authoritative over prior repo drafts. If the live copy needs
   sign-in, say so and analyze the attached/exported copy; never imply live access succeeded.
2. Compare current vs prior from the user's actual posture (provider or client) and sort findings
   into: blockers before signature or real-data processing; negotiable redline asks; ordinary
   execution blanks; implementation prerequisites.
3. For prototype/data-processing agreements, have reviewers scrutinize: payment timing/holdbacks vs
   delivery-invoice language; term cap vs deficiency tail; whether the corpus is represented as
   non-confidential/non-proprietary and whether that is factually true; provider governance/
   zero-retention/no-training gates if real confidential data may be processed; newly hard-gated
   deliverables added at the same price; handoff-package conflicts with background-technology
   exclusions; fallback query-set approval loops and subjective reviewer gates; promotional/
   reference asymmetry, especially NDA-covered investor references.
4. Deliver a pragmatic go/no-go, e.g. "acceptable to proceed with mock-data scaffolding; do not
   process the real corpus until corpus authorization/signature prerequisites are complete".

## Companion specs after an agreement is approved

- The approved agreement controls: don't renegotiate or rewrite it; align companion docs only, noting
  they are engineering companions. The alignment checklist is in `business-contract-drafting`.
- Reviewer focus: did any companion doc reintroduce a contract term the agreement dropped (monthly/
  pass-through/T&M, hard zero-retention gate as an acceptance condition), or narrow the product
  framing the agreement broadened?
- Triage adjacent stale docs deliberately: don't edit an unrelated old benchmark because it shares
  terms. A stale contract-type draft under a "do not edit the contract" instruction is an owner
  decision (mark superseded, archive, or reconcile separately); list it, don't touch it.
- Read stale-term hits by hand: "no monthly" or "AWS planned default" can be aligned wording.

## Financial workbook review

Mechanics (version-don't-mutate with source hash before/after, Excel COM `CalculateFullRebuild()` +
`SaveAs(..., FileFormat=51)`, openpyxl read-only only, input vs derived cell styling, reconciliation
knobs, audit JSON beside the workbook): load `financial-workbook-modeling`. Treat workbook edits as
repo writes even though the artifact is "just Excel".

Reviewer challenge list:

- Source workbook byte-identical (hash before and after) and a new versioned destination exists.
- Governing cards/handoffs read first: exact inputs, sanity targets, out-of-scope items, and rationale
  preserved as notes.
- No scenario numbers (raise size, valuation, pool size, dilution, voting ratio, scenario choice)
  hardcoded inside formulas.
- Cap tables separate fully diluted economic ownership from voting power per round; governance/legal
  mechanics stay as notes unless in scope.
- A rounded source-card sanity figure is met by a visible reconciliation knob, not a buried fudge.
- Cached values were produced by real recalculation and read back after it; self-reported edits are
  not evidence.
- New front-summary/allocation tabs tie to legacy cash-flow/tranche tabs, not only internally.

Number classification before deck-facing use: classify every candidate number (gross burn, ask
stack, revenue offset, net burn, bridge/founder-cash ask, loaded burn, capital efficiency,
materialized scenario cell, derived endpoint, historical text) before calling two numbers a
contradiction; unlike concepts are not conflicts. Retention charts: daily D30/D60 cohort retention
does not share an axis with monthly state-transition probability, and a rounded workbook proxy and a
precise source may be the same measurement. Deck-side gates are in
`references/deck-creative-and-gm-review.md`.

- **Recalculation on a copy needs no approval**: recalc a copy and read back any scenario endpoint
  that is only inferred from a formula. The boundary is external/public use of the numbers.
- If the workbook genuinely contradicts proposed slide wording, that is a real tradeoff: stop at
  `needs_user_decision` with one plain question and a recommendation before reviewer closure or
  Design, rather than picking a number silently.
- Windows lock gotcha: a hung verification process (Python/openpyxl/Excel launched from Git Bash)
  can hold the `.xlsx`; kill only the task-specific stale process tree and confirm release with a
  rename round-trip before rerunning a patch that overwrites the destination.
- Final report contents: see `financial-workbook-modeling`.

## Contract-to-implementation (QCellect-style RAG build)

Use when an approved agreement must drive both doc alignment and code in a repo (e.g. the
agreement's answer contract becomes the service's response schema).

### Workflow gates

- **Docs baseline first.** Once aligned docs are approved, commit exactly those docs locally before
  code. If a reviewer finds a blocker in that unpushed docs commit, fix and `git commit --amend
  --no-edit` so code starts from one clean baseline; re-run the reviewer on the amended blocker.
  Pushing is a separate step that needs its own go-ahead.
- **Follow the task's commit instruction.** If it says keep work uncommitted across slices, do so
  and report dirty tracked/untracked sets at each checkpoint; don't make ad-hoc commits to tidy state.
- **Narrow vertical slices with TDD evidence**: failing test first (capture RED), implement, full
  suite, `git diff --check`.
- **Schema migration**: when moving an old API schema to the contract schema, update stale tests/UI
  assertions rather than keeping old fields for backward compatibility, unless the spec requires them.
- `changes_required` blocks even with green tests: narrow fix packet, re-verify, closure re-review.
- **Stop exactly at a pre-declared architecture boundary** (e.g. local API work continues; wiki-hosted
  integration pauses for the fork/reuse decision).
- Deferred contract-type/milestone docs are listed explicitly as untouched; their stale terms do not
  block implementation.
- Windows Python gotcha: tests launched from Hermes can inherit its `PYTHONPATH` and import from the
  wrong venv. Run `env -u PYTHONPATH ./.venv/Scripts/python.exe -m pytest -q` (same for the smoke
  eval). This is an invocation pattern, not a project defect.
- Writer's verification bundle: RED output, full suite, smoke-eval metrics, `git diff --check`,
  `git status --short --branch`, `git diff --stat`, files changed, deferred cleanup.

### Implementation sequence that worked

1. Align docs to the agreement; commit docs locally.
2. Build the answer contract on mock/synthetic data before any retrieval tuning: `answer_status`,
   `question_type`, `summary`, `evidence` (quote/source/hash), `sources`, `confidence`,
   `unsupported_or_unknown_items`; a decision-card output only for documented-decision queries.
3. Make grounding deterministic in service code, not prompts: no-evidence and irrelevant-evidence
   paths return `no_supported_answer`; evidence quotes copied verbatim from retrieved passages;
   decision cards need explicit textual decision markers plus ghost-decision safeguards; model
   summaries pass a conservative grounding gate before being labeled supported.
4. Offline smoke harness as a gate **before** hybrid retrieval: 10+ synthetic queries, explicit
   no-supported cases, 3+ documented-decision cases, a ghost-decision negative, fabricated-quote
   count, status/type correctness, per-query source counts. It reports metrics (incl. decision
   cards, multi-source shortfalls, retrieval misses), not just pass/fail.
5. Hybrid retrieval: BM25-style lexical + dense + RRF (not raw score mixing), dedupe by chunk id,
   adjacent same-document expansion as supporting context; drive smoke retrieval misses to zero.
6. Local artifacts (manifest, chunk-review surface, citation-backed per-document summary cards),
   then local Markdown/UI export; pause before wiki-hosted integration.

### Implementation pitfalls reviewers should catch

- BM25/all-record caches must invalidate on successful upsert, not on collection-count change (same
  IDs/count can mean changed text); ask for a same-process regression test even when tests are green.
- Define `top_k` in a hybrid pipeline: fused hits selected before parent-document expansion may be
  fewer than the chunks returned.
- Retrieval misses are never silently counted as success; a temporary budget is reported and driven
  to zero.
- A CLI/plain-file fallback must not read as an alternate acceptance path when the agreement requires
  wiki summary cards/search/snapshot records; label it internal sequencing.
- Search the agreement before calling a tech choice (e.g. vector store) "contractual"; if only
  engineering docs name it, it is doc alignment, not a change order. Keep it behind the same
  factory/interface as the embedding/LLM clients (embedded Chroma for a small pilot; Qdrant at
  full-corpus scale or for service-level backups).

### Reconciling acceptance scoring and held-out evaluation

1. Read the actual agreement version and extract each acceptance measure with its unit, denominator, threshold, dataset and approving party. Compare earlier specifications and drafts separately; changed wording does not establish an approved amendment, and typed names or a draft banner alone do not settle execution status.
2. Trace the runtime check through its consuming call path and endpoints. Record tokenization, aggregation, threshold and status-changing behavior. Distinguish lexical safeguards from retrieval precision/recall and human correctness judgments; separate measures still interact when the safeguard changes a status scored by acceptance.
3. Inspect scoped git history and decision records before explaining why a threshold was chosen or changed. Separate code-comment intent, measured calibration, assistant proposals and owner approval; missing rationale stays unknown. Distinguish hand-written diagnostic answers from captured model outputs and single-passage scores from full-evidence scores.
4. Map client questions to observed source documents rather than assuming one question per folder. Verify original highlighting and feedback; a request to assess later answers is not validation. Separate file-level withholding from subject overlap through minutes or presentations, because omitted folders do not prove the evidence is unavailable elsewhere.
5. Preserve the pre-exposure manifest, original questions and source hashes before an authorized evaluation release. Keep held-out material out of development tuning; release only the named folder and record authorization, staging, indexing and evaluation separately. A conditional offer is not a release, and one folder's release does not release another.
6. Continue authorized offline preparation when live access is unavailable: inventory known local archives, stage permitted text inputs separately from development, preserve provenance and prepare blank judgment worksheets. Leave unsupported gold labels empty and log pending live calls; unavailable MCP does not block local file work, while evaluation release does not itself change a production index.

### Reporting guardrails

- For client milestone/status emails on contract-driven prototypes, separate informal feedback requests from formal delivery/acceptance notices. If the goal is feedback or dependency collection, say plainly that it is a progress check-in and that formal delivery comes later; then ask for the specific client-owned blockers (held-out test set and date, ground-truth owner, acceptance-review time, scope/exclusion rulings) in a numbered list. Keep the first paragraph from blaming the client as the bottleneck; state what remains active on your side while waiting. Disclose known limitations in practical terms before inviting general impressions so visible gaps read as expected scope, not hidden defects.
- While waiting on client-held acceptance inputs, do local evidence preparation instead of broad polishing: reconcile contract milestone names against old engineering benchmarks, make acceptance criteria executable, prepare reviewer worksheets with blank verdict cells, generate snapshot/hash evidence, automate existing regression sets, add source-text smoke specs for wiki/UI access rules, and add a read-only deploy-drift guard. Do not hand-author generated wiki/report cards; seed only durable help/glossary/sign-in content idempotently so live wiki edits survive reruns.
- Legacy Office conversion is an evidence-generator dependency, not evidence itself: if real client `.doc` conversion times out or yields zero ingestible documents, report that limitation and keep the synthetic/offline generator results separate; never treat a 0-boundary worksheet as M1 review evidence.
- Before indexing a converted batch, reconcile each eligible source to a unique output path and verified source/output hashes, then compare the manifest with files actually on disk. Preserve the original extension in the artifact identity (or use a collision-resistant relative-path identifier): same-stem `.doc` and `.docx` files otherwise overwrite one another while the converter still reports both as successful. Count successful conversions, low-fidelity outputs, policy skips and failures separately; genuine duplicate content at distinct source paths is not an output-path collision.
- A synthetic smoke eval is a local dev gate, not contractual milestone acceptance on real material
  or providers; quote metrics literally.
- One `ghost_ok=1` does not satisfy a gate requiring several ghost-decision negatives.
- `retrieval_misses=0/0` means the miss case was not exercised, not that misses were handled.
- Lexical grounding/relevance checks are not entailment; don't call them fabrication proof for a
  real provider.
- Local exports with absolute paths, hashes, or verbatim previews are acceptable only for local/
  private review until an access/redaction decision exists.
- Small hardening findings (an endpoint trusting an unbounded parameter) become their own slice.

## Document-claim and ontology-projection demo review

1. Separate mechanical integrity, semantic review and human approval in the review packet and report. Hashes, deterministic reruns and guard-mutation tests establish only the exercised invariants; have independent reviewers judge the actual source-to-target meaning before calling a mapping defensible. Reuse persistent reviewer sessions and disclose prior exposure rather than resetting them to manufacture blindness.
2. Trace each declared rule precondition to its actual field checks and a discriminating negative test. Validate both mapping endpoints and their entity kinds, not just the external accession: a valid ontology identifier can still be attached to the wrong internal subject. Make the local class's scope explicit before judging exact versus broader/narrower alignment.
3. Inspect the source record's actual schema and coverage before alleging missing citations or absent text. Resolve the real evidence field rather than assuming a similarly named key; limit negative findings to the supplied excerpt or preview when the full source was not read. Carry truncation/coverage limits into emitted warnings, not only a source-contract footnote, because downstream readers may never see that contract.
4. Audit epistemic corrections across claims, relations and their rendered explanations. A conditional recomputation is not evidence of a recorded decision; an overlay that downgrades only the edge can leave the originating claim falsely asserted. Preserve the original capture and apply a coherent, versioned correction without inventing missing evidence.
5. Review qualified graph records and their intended consumers separately. Check whether triple exports or pattern queries retain proposed/inferred status, premise dependencies and human-pending labels; approval of richly annotated JSON does not establish that a bare triple is safe. Record consumer-specific disagreements instead of treating them as interchangeable verdicts.
6. Reconstruct retrieval claims from the raw ranked hits and answer output before describing a failure. Distinguish retrieval of a decision passage, retrieval of its supporting result, and refusal to synthesize an answer; these are different observations. Treat full-corpus retrieval versus a selected subgraph as a scoped case study, not a benchmark or evidence of general superiority.

## Data provenance, PHI, and M0 gates

- **PHI is not the whole M0 gate.** Client confirmation that real data is non-patient/non-PHI removes
  the hardest blocker but does not complete M0 when the agreement also needs written confirmation that
  the corpus is non-proprietary, non-confidential, authorized for processing, free of third-party/
  employer/customer-confidential/export-controlled material, and that provider categories and the
  shared-access scope are acceptable. It is a confirmation record, not a renegotiation; drafting
  details are in `business-contract-drafting`. Say "no HIPAA blocker indicated", not "data risk gone".
- **Read-only provenance audit before any push/PR/cloud/wiki/provider action**, without exposing raw
  content by default:

  ```bash
  git status --short --branch --untracked-files=all
  git ls-files -- data
  git log --diff-filter=A --date=short --format=... --name-only -- data
  git diff --name-only <baseline>..HEAD -- data
  ```

  Report file count/bytes, extensions, path risk-hit counts (hashes, not raw names), synthetic-marker
  counts, binary/unreadable count, introducing commits, whether the range touched the tree. A negative content scan over mostly binary
  files is not safety: "no terms detectable by this method; N/M files binary/unreadable".
- **Classification.** Corpus-like files with client/lab-looking paths and no synthetic markers are
  "unproven; treat as real legacy lab material until confirmed". That blocks push, PR, branch
  publication, remote sync, cloud/S3 upload, hosted wiki serving/indexing, provider/API processing
  (parsers, LLMs, embeddings), and any shared export that could carry the files or their paths. It
  does not block local-only code work with no network/provider calls, and does not invalidate a
  commit range that never touched the tree.
- Disposition is the user's/the client's decision (information only they have, plus irreversible options):
  is the data real, historical synthetic, or unknown; if real/unknown, permanently no-push, untrack
  going forward (history still holds it), or purge history (rewrites the graph)? Ask once, plainly.
- Mock-corpus commits: scan the **staged blobs** (not just the worktree) to prove every fixture
  carries a synthetic/not-real-data header and the README says the corpus is synthetic; hash the
  files; any doubt about real data blocks staging and goes to the user. Stage exact paths.

## Local vs hosted boundary

- Local prototype endpoints may expose absolute paths, raw previews, and verbatim quotes when the
  corpus is synthetic and the app is single-operator. Don't carry that into hosted/wiki integration.
- Before wiki-hosted integration, one decision covering: fork/reuse of existing wiki/MCP work; what is
  shared background technology vs project-specific; hosted auth/shared-access boundary; redaction/
  export policy for paths, previews, and quotes; whether local JSON/Markdown artifacts become cards,
  attachments, or generated pages.
- Exports: every content-revealing export carries prototype/non-audit labeling; use mixed-safe wording
  ("contains synthetic/mock documents") unless all documents are known synthetic; emit per-document or
  per-chunk `data_classification`; keep full `source_hash`/`parsed_text_hash` in fidelity/export
  artifacts (abbreviated display only alongside full values); summary cards stay extractive until
  provider grounding is exercised, with missing aim/status going to `unsupported_or_unknown_items`,
  never inferred prose.
- Moving project docs to the shared archive wiki: reuse an existing header/child tree if one exists
  (Technical Documentation, Design, SOWs, table of contents). For client-named cards, confirm the
  access level is private enough (new-audience exposure: ask once). Claude-authored cards stay
  draft/`ai_generated` until owner approval; small first batch, then raw/rendered/history readback.

## AWS direct-deploy and cutover

- Separate three risks when the user wants to go straight to AWS: **data/provenance** (real corpus
  upload/provider processing waits for written M0); **repo history** (never clone/build from history
  that holds sensitive corpus; deploy from a history-free export such as `git archive` or a built
  artifact); **engineering sequence** (skipping a polished local Windows Rails/Decko bring-up can be
  fine because a Linux instance is often the easier path for native gems, but keep a minimal
  reproducible smoke and synthetic-first hosted verification).
- Recommendation shape: build cloud-targeted artifacts and the AWS plan first; creating resources
  spends money, so ask the user one plain yes once account/MFA custody, region, cost ceiling, access,
  and the no-history deploy method are settled (pre-create checklist in `business-contract-drafting`).
  Stand up with synthetic data; real corpus only after written M0.
- AWS hosting is operations progress, not milestone completion: converter, parser, chunk-review UI,
  wiki cards, ingestion trigger, and reviewer gates remain separate deliverables.
- "When does the wiki stand up on AWS?" gets a gated cutover, not a date: tracked-data disposition
  resolved; written M0; M1 met locally (Decko + Postgres, converter, parent-child chunker, chunk-review
  UI, per-document summary cards, keyword search, snapshot records, reviewer-confirmed chunk quality);
  fork/deployment architecture decided; access/redaction policy for paths/hashes/quotes/previews/
  attachments/exports; security plan (private repo posture, IAM, secrets, backups, ingress, outbound
  integrations, rollback).
- If the RAG code is M2-shaped while local wiki infra is M1-unverified, name the milestone inversion,
  do a read-only M1 gap assessment before estimating any date, and keep local-only hardening going.

## Local wiki/MCP fork foundation (Ruby)

- **Base selection:** verify ancestry explicitly; take the first-parent commit just before the first
  unwanted integration merge (e.g. AtomSpace) as the base and replay later clean diffs selectively.
  Say "intentionally skipped", never "replayed", for branches left out.
- **Push disabled** on new local remotes; re-check `git remote -v` before any publication-adjacent step.
- **Grep functional paths first** (`mod`, `lib`, `spec`) for forbidden concepts; whole-repo hits in
  docs/archive are a redaction blocker before external publication, not a functional blocker. If the user
  decides the repo stays private, that closes only the current publication question: no push,
  publication, or relaxed secrets hygiene follows, and hostnames/account/restricted-card names stay
  out of external artifacts until the posture changes.
- **Inherited failures:** capture baseline counts and exact failing examples; each slice states a
  delta ("5 -> 3 -> 0", totals/pending unchanged); green only when the full command returns rc 0 with
  0 failures; report nonzero rc literally even when the slice objective was met.
- **Spec drift vs production defect:** read-only diagnosis first (production method, failing
  examples, sibling guard specs), classified `spec_only`, `production_code`, or `unclear`. Never
  adjust mocks to hide a real defect; surface questionable production behavior as a decision.
  Stale-auth repair: satisfy the real auth predicate (e.g. set the shared secret in an `around` hook
  and send the local-auth header through the production request-helper path), restore ENV in
  `ensure`. Stale response doubles get the minimal faithful shape (`headers: {}`), not extra
  assertions.
- **Ruby ENV probes:** assigning `nil` to `ENV[key]` deletes it (prove it if a spec relies on it);
  run specs that mutate the same env var together under two explicit `--seed` values.
- **RuboCop:** no autocorrect or slice widening; fix only touched-line offenses and record the rest as
  inherited lint debt (file gate not green) for a later one-file manual slice. For `Lint/AmbiguousBlockAssociation` around WebMock matchers use
  `expect(WebMock).to(have_requested(...).with do |req| ... end)` and have reviewers confirm binding
  to `.with`; for skipped/pending examples, `Ripper.sexp` plus a tiny probe is parser/static proof,
  not runtime proof.
- **Bundler on Windows/Git Bash:** if `bundle` shims fail on an MSYS/native path mismatch, use
  `ruby -S bundle exec ...`. Capture readable `bundle check`/`rspec` output to a log file before
  citing it in a reviewer packet.
