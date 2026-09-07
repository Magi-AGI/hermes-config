# Qcellect RAG and AWS Archive Lessons

Scope: consolidated lessons from the qcellect RAG/wiki project and its AWS-archive/deployment planning — data-provenance and PHI gating, AWS risk classification, implementation-relay workflow, commit-packaging discipline, and Ruby/Rails fork-foundation work — for use by the persistent agent triad.

## A. M0 gate / data-provenance / PHI classification

- **Separate PHI/HIPAA risk from the full M0 gate.** A client confirmation that real lab data is non-patient/non-PHI materially downgrades the hardest blocker, but does **not** complete M0 by itself when the governing agreement also requires written confirmation that the corpus is: non-proprietary, non-confidential, authorized for processing, free of third-party/employer/customer-confidential/export-controlled material, that provider categories are acceptable, and that the shared-access scope is acceptable. Treat this as an email/checklist artifact, not a new legal negotiation.
- **Check the controlling document before labeling a tech choice "contractual."** In one session the governing agreement was silent on the vector-store choice while engineering docs named a specific store and described the stack as "confirmed at M0" — that made it an engineering/doc-alignment decision, not a change order. Always search the agreement/spec before making this classification.
- Session-specific facts that generalize: agreement search found no vector-store term in the contract — a named vector store only in v0.4 engineering docs, so treat vendor-vs-vendor as engineering/doc alignment unless the client says otherwise. **Chroma is compelling for a small pilot** because it's embedded and already green; **Qdrant becomes compelling** for full-corpus scale, stronger payload filtering/indexing, service-level backups, or when the client's infra expects it. Keep the vector store reversible — put its construction behind the same factory/interface pattern already used for embedding/LLM clients, and align docs to whichever store is chosen.

## B. AWS deployment risk classification & hybrid recommendation

When the user wants to go direct to AWS, distinguish three separate risks:
1. **Data/provenance risk** — real corpus upload/provider processing waits for written M0.
2. **Repo-history risk** — do not clone/build from full git history if that history contains sensitive/legacy corpus data; deploy from a clean export, build artifact, or history-free image context.
3. **Engineering sequence risk** — skipping a polished local build can be reasonable when a native local stack (e.g. Windows Rails/Decko) is slower to bring up than a Linux path, but don't skip a minimal reproducible smoke test and synthetic-first hosted verification.

Hybrid direct-AWS recommendation shape: build cloud-targeted artifacts and an AWS plan first, no resources created until exact account/region/cost/security approvals; stand the stack up with synthetic data first; upload/process real corpus only after written M0; treat AWS deployment itself as hosting/operations progress, not milestone completion — the converter, parser, chunk-review UI, wiki-side cards, ingestion trigger, and reviewer gates remain separate deliverables.

Local Windows Rails/Decko bring-up failures may be a poor proxy for a Linux deployment path — a Linux AWS instance can be the paved path for native gem/Rails dependencies where local Windows setup is slow.

Approval boundary checklist required before any AWS resource creation: AWS account owner/email and MFA/root custody; exact region; monthly cost ceiling and billing alarm; SSH allowlist; domains/DNS/TLS path; shared-access boundary; real-corpus upload timing; backup retention; RAG placement; sizing branch; clean-artifact/no-history deploy method.

## C. Data-provenance audit commands & classification gates

Before any push/PR/cloud/wiki/provider action, audit tracked-data provenance read-only, avoiding raw content exposure by default:
```bash
git status --short --branch --untracked-files=all
git ls-files -- data
git log --diff-filter=A --date=short --format=... --name-only -- data
git diff --name-only <baseline>..HEAD -- data
```
Collect/report: tracked file count and total bytes; extension counts; path/name risk-hit counts (prefer path hashes over raw names); synthetic-marker counts in paths and in the first bytes of text-readable files; binary/unreadable count; the commit(s) that introduced the tree; whether the current commit range touched the tree. Do not treat a negative content scan as safety when most files are binary/legacy — phrase it as "no terms detectable by this method; N/M files were binary/unreadable."

Classification: if tracked corpus-like files have client/lab-looking path signals with no explicit synthetic markers, classify as **"unproven; treat as real legacy lab material until confirmed otherwise."** This blocks: `git push`, PR creation, branch publication, remote sync; cloud upload/S3/AWS transfer; hosted wiki serving/indexing; provider/API processing (parsing services, LLM providers, embedding services); any public/shared export that could include the files or their paths. It does **not** block local-only code work that avoids raw corpus processing and makes no network/cloud/provider calls, and does not retroactively invalidate a packaging commit range that never touched the legacy data.

Required disposition questions for the client/owner: is the tracked data real lab/client material, historical synthetic material, or unknown; if real/unknown, should the repo become permanently no-push, should the data be untracked going forward (history still contains it), or should history be purged (rewrites the commit graph)?

## D. AWS/Decko cutover gate checklist

When asked "when does the wiki stand up on AWS," answer as a **gated cutover, not a date**, until evidence exists. Required gates before cutover:
1. Tracked-data provenance/disposition resolved.
2. M0 written authorization for corpus/provider/shared-access assumptions.
3. M1 met locally: local Decko + Postgres, converter path, parent-child chunker, chunk-review UI, per-document summary cards, keyword search, snapshot records, reviewer confirmation of chunk quality.
4. Fork/deployment architecture decided relative to the source wiki/MCP lineage.
5. Access/redaction policy for paths, hashes, quotes, previews, attachments, exports.
6. AWS/security boundary plan: private repo posture, IAM, secrets, backups, ingress, outbound integrations, rollback.

If the RAG code itself is more advanced (M2-shaped) than the local wiki infrastructure (M1 unverified), call out the milestone inversion explicitly and prioritize a read-only M1 gap assessment before estimating any AWS date; continue local-only safe hardening slices in parallel.

## E. Persistent-docs migration pattern (Magi Archive, qcellect-specific)

Persistent project docs belong on the shared archive wiki once the client/owner says so — but search first for an existing header/card tree before creating a new one (precedent structure for another client project used a header-like parent with child buckets: Technical Documentation, Design, SOWs, table of contents). If greenfield, draft a header + child hierarchy and get approval before writing; for client-named cards, confirm the audience/access level is private/internal enough. Claude-authored cards default to draft/`ai_generated`, never Published/human-approved, until the owner approves; write a small first batch, then do raw/rendered/history/readback verification.

## F. Implementation relay workflow (contract-aligned RAG build)

Applies when docs were just aligned to a contract/spec and the user authorizes implementation immediately (often with "mock/synthetic data first", "do not push", "defer old cleanup" constraints), with Claude Code as writer and Codex/Gemini as read-only reviewers.

1. **Commit the aligned docs before code** if a clean baseline is requested — stage exactly the approved docs, commit locally, don't push without explicit authorization.
2. **If a reviewer later finds a docs blocker on a local/unpushed docs commit, fix and amend that local commit** rather than stacking an avoidable cleanup commit; re-run the reviewer on the amended blocker before moving to code.
3. **Treat reviewer `no_verdict` as no approval, but retry when the user expects the reviewer to be working.** A quick auth probe distinguishes persistent vs transient failure:
```bash
codex exec --skip-git-repo-check -s read-only ... 'Return exactly: CODEX_AUTH_OK'
```
   Don't record an original auth failure as a durable limitation if a retry succeeds.
4. **Claude Code can finish the requested side effect even when its JSON result reports `error_max_turns`.** Always verify the repo directly (`git status --short --branch`, `git log -1 --stat`, tests) before assuming failure or rerunning.
5. **Test commands may inherit Hermes' own `PYTHONPATH` on Windows**, causing imports to resolve from the wrong venv. Run tests with the project venv directly and clear the inherited path:
```bash
env -u PYTHONPATH ./.venv/Scripts/python.exe -m pytest -q
```
   Capture this as a test-invocation pattern, not a negative claim about the project or tool.
6. **Implementation starts should be narrow vertical slices with TDD evidence** — failing tests first (capture RED output), implement, then run the full suite and `git diff --check`.
7. **When moving from an old API schema to a new contract schema, update stale tests/UI assertions instead of preserving old fields for backward compatibility**, unless the spec requires it. (Example: old fields `answer_summary`, `rationale_breakdown`, `supporting_evidence`, `limitations` were intentionally removed from a required `/ask` contract.)
8. **Keep dirty implementation work uncommitted across sequential slices unless the user authorizes a commit.** Report dirty tracked/untracked sets clearly at checkpoints; don't create ad-hoc commits just to clean session state.
9. **Treat reviewer `changes_required` as blocking even when tests are green.** Route a narrow fix packet, rerun verification, and send a closure re-review before reporting the slice closed.
10. **When the user pre-authorizes continuation until an architecture boundary, stop exactly at that boundary** (e.g. local API work proceeds without a wiki-fork discussion, but wiki-hosted integration triggers a pause for that decision).

Verification bundle to request from the writer: RED output for new tests; final full test command/output; `git diff --check`; `git status --short --branch` and `git diff --stat`; files changed and any intentionally deferred cleanup; reviewer verdicts explicitly distinguishing approval from `no_verdict`/timeout.

Gate commands for this class of Windows Python repo:
```bash
env -u PYTHONPATH ./.venv/Scripts/python.exe -m pytest -q
env -u PYTHONPATH ./.venv/Scripts/python.exe -m app.evaluation.smoke_eval
git diff --check
git status --short --branch
git status --short docs/qcellect_magi_rag_milestone_contract_draft.md docs/M1_acceptance_criteria.md
```
The smoke-eval harness should report metrics, not just pass/fail: status correctness, question-type correctness, fabricated-quote count, decision-card count, ghost-decision handling, multi-source shortfalls, retrieval misses.

Implementation sequence that worked for a contract-grounded RAG build: (1) align docs to the approved contract, commit docs locally only; (2) build the core answer contract on mock/synthetic data — status, question type, cited evidence, sources, confidence, unsupported items, decision cards only for documented-decision queries; (3) add no-supported gating and grounding fail-closed behavior before enabling any real provider; (4) add an offline synthetic smoke harness and make it a gate; (5) add hybrid retrieval (BM25 + dense + RRF + parent/local passage expansion) and drive smoke retrieval-misses to zero before moving up the stack; (6) add local artifacts — manifest, chunk-review surface, citation-backed per-document summary cards; (7) add local Markdown/UI export surfaces; (8) pause before wiki-hosted integration to decide fork/reuse boundaries.

## G. Local vs hosted boundary, export & redaction pitfalls

Local prototype endpoints may expose absolute paths, raw previews, and verbatim quotes when the corpus is synthetic/mock and the app is single-operator local — do **not** carry that assumption into hosted/wiki integration. Before wiki-hosted integration, pause for an explicit decision covering: how to fork/reuse existing wiki/MCP work; what remains shared "background technology" vs project-specific; hosted auth/shared-access boundary; redaction/export policy for absolute paths and raw previews/quotes; whether local JSON/Markdown artifacts become wiki cards, attachments, or generated pages.

Export/classification pitfalls: every content-revealing export should carry prototype/non-audit labeling; use mixed-safe wording ("contains synthetic/mock documents") rather than claiming every document is synthetic unless all are known synthetic; emit per-document or per-chunk `data_classification` so mixed corpora stay honest; preserve full `source_hash`/`parsed_text_hash` in fidelity/export artifacts (abbreviated display is fine only if full values are also present); summary cards should be extractive/verbatim until provider grounding has been exercised — missing aim/status becomes `unsupported_or_unknown_items`, never inferred prose.

Other pitfalls: don't let a fallback/internal-sequencing note redefine contractual acceptance criteria — if flagged, restate that the contingency is not an alternate acceptance path; don't process real corpus data before M0 written confirmation of corpus authorization/provider list/shared-access assumption; don't turn setup-state failures (expired auth, polluted env, missing packages) into persistent tool limitations — save the fix/retry pattern only; a reviewer may flag a cache-invalidation risk even after green tests — add a same-process regression test, and for BM25/all-record caches, invalidate on successful upsert rather than relying on count-only invalidation.

## H. Concern-split / dependency-ordered commit packaging (with import-graph mechanism)

**Mechanism: a clean concern split can still be red if tests import a top-level app/service object and module-level imports pull in the full feature graph.** In one RAG package, `app.main` imported routes, routes imported both the export renderer and the service layer, the service imported the answer modules plus the vector store, and the vector store imported BM25/RRF — so a naive six-way concern split couldn't be committed incrementally without breaking imports at each step.

The split that packaged cleanly, dependency-ordered:
1. Synthetic mock corpus fixtures.
2. Leaf ingestion helpers (classification, snapshot).
3. Leaf answer helpers, including shared lexical tokens.
4. Leaf retrieval helpers (BM25, fusion).
5. Leaf export renderer.
6. One atomic service/API/vector-store/LLM/prompt wiring commit plus behavioral tests.
7. Smoke evaluation runner.

Commits 2-5 are dependency-correct/import-clean leaf commits, not behavioral proof — behavioral proof lands in the atomic wiring/test commit. Don't rewrite imports merely to make history look more granular. Before staging, run an import/dependency check to place shared helpers in the *first* commit that imports them; if a clean dependency-ordered split becomes contorted, prefer fewer larger green commits over more small red ones.

Verification sequence before and after packaging (project venv, cleared Hermes `PYTHONPATH`):
```bash
env -u PYTHONPATH ./.venv/Scripts/python.exe -m pytest -q
env -u PYTHONPATH ./.venv/Scripts/python.exe -m app.evaluation.smoke_eval
git diff --check
git status --short --branch --untracked-files=all
```
For the fixtures commit, scan **staged blobs** (not just the worktree) to prove `.txt` files carry a synthetic/not-real-data header and the README states the corpus is synthetic. Use exact staging (`git add -- <path>`); never `git add .` in a dirty repo.

If a temporary validation worktree fails because pre-existing tracked files exceed a Windows path length limit, disclose the fallback, validate staged content where possible, and rerun final full tests/smoke/clean-tree checks in the main worktree — don't turn the path-limit failure into a durable negative claim about worktrees in general.

Closure notes: a pre-existing tracked `data/` tree with real-looking filenames should not block closing a commit range that never touched it, but it *is* a blocking provenance gate before any push/PR/publication (audit the whole tracked tree, protected docs, and push targets — not just the new commits). Keep smoke-eval language narrow — it's a synthetic local dev gate, not milestone acceptance; quote metrics like `ghost_ok`, retrieval-miss denominator, and fabricated-quote counts literally. Log small hardening follow-ups (e.g. an endpoint trusting an unbounded parameter while siblings bound theirs) as a separate slice instead of expanding a packaging-only pass.

## I. Shared-state re-anchor pattern (resumed/concurrent triad sessions)

Trigger: the user asks whether suspicious checkpoint names were picked up by another session, or `state.json`/checkpoints/git history show CPs/commits that look ahead of the current chat handoff, or a large uncommitted implementation body needs packaging after a detour.

1. **Pause the forward writer lane** — don't continue a recommended next coding slice until live state is reconciled.
2. **Audit the live source of truth, not the compacted chat summary** — inspect the workstream `state.json`, checkpoint/log directory, live repo `git status`, recent `git log`, and remotes. A compacted handoff can legitimately be behind another resumed session that advanced the same shared workstream.
3. **Classify the mismatch precisely:** same workstream/repo advanced by another/resumed session; wrong repo/workstream contamination; or mere checkpoint-label collision/bookkeeping drift.
4. **Do not rerun an already-committed slice** — verify suspicious commits by hash/diff/tests instead of replaying the writer packet.
5. **Be transparent about reviewer-lane gaps** — if a reviewer produces no verdict due to capacity/model limits, record `no_verdict`, not approval; one successful audit plus one reviewer is useful but is not full triad closure.

Suspicious-commit audit bundle:
```bash
git status --short --branch
git log --oneline --decorate -6
git remote -v
git show --patch --unified=25 <commit> > <checkpoint>/<commit>.patch
git diff --check
ruby -c <changed_spec.rb>
ruby -S bundle exec rspec <focused specs> --format progress
ruby -S bundle exec rspec --format progress
```
Additional probes for semantic risks the normal suite may miss: Ruby `ENV` restore semantics (assigning `nil` to `ENV[key]` deletes it — prove this if a spec relies on it); cross-file ENV leakage (run specs that mutate the same env var together with two explicit random seeds); skipped/pending assertion rewrites (use a tiny runtime probe plus `Ripper.sexp` to prove block binding/parser shape — label this parser/static proof, not runtime assertion proof).

(A parallel version of this problem — a *user* pointing out the wrong workstream lane, rather than detecting a resumed session's silent advance — is covered in the wiki-editorial file's "Session/lane re-anchoring discipline" section.)

**Dirty RAG implementation packaging gate** (returning from a detour with a large green-but-uncommitted dirty base):
1. Verify/package before new coding — convert the dirty base to known-good, reviewable state first.
2. Run the standard gates: `pytest`, smoke eval, `git diff --check`, `git status --short --branch --untracked-files=all` (as above, with `PYTHONPATH` cleared).
3. Audit mock-corpus provenance before any commit — scan every mock document for explicit synthetic headers and hash the files; treat any doubt about real data as blocking, and escalate before staging.
4. Package the **full** dirty diff including untracked files — `git diff --binary` for tracked changes, `git diff --no-index -- /dev/null <untracked>` for untracked files, so reviewers see the whole artifact.
5. Route the full diff + verification to reviewers before asking for commit authorization; ask whether packaging now is correct, whether tests encode the intended acceptance gates, and whether local export surfaces leak anything that matters before hosted use.
6. Ask for explicit local commit authorization — no push/fetch/pull/remote-creation/hosted-integration/real-data step is implied by commit permission alone.

Reporting guardrails: a synthetic smoke eval is not contractual milestone acceptance on real material/providers; a single `ghost_ok=1` is not enough for a gate requiring several designated ghost-decision negatives; `retrieval_misses=0/0` means the miss case wasn't exercised at all, not that misses were handled; lexical grounding/relevance checks are not entailment validation — don't call them real-provider fabrication proof; local exports with absolute paths/hashes/verbatim previews are acceptable only for local/private review until an access/redaction decision is made; LF→CRLF warnings on Windows with `git diff --check` returning 0 are usually packaging notes, not a reason to add `.gitattributes` in the same slice — line-ending policy belongs in its own clean-tree slice.

## J. Local wiki/MCP fork-foundation gates

Trigger: forking or foundation-building a new local wiki/MCP repo from an existing family repo, especially when feature branches must be selectively replayed, integration-specific (e.g. AtomSpace) code must be excluded from a generic foundation, the new repo must stay local-only with push disabled, and old test failures need cleaning to a baseline before commit/publish decisions.

1. **Fork-foundation gates before feature work** — verify source commit ancestry explicitly, especially the first unwanted integration merge (select the base as the first-parent commit immediately before that merge, then selectively replay later clean diffs). Prefer the cleanest available baseline over one that already includes integration-specific tooling. Disable push URLs on new local remotes and re-check `git remote -v` before any publication-adjacent or commit step.
2. **Functional-path grep beats whole-repo panic, but docs/archive still need a publication gate** — grep functional paths (`mod`, `lib`, `spec`) for forbidden concepts first. A whole-repo grep may still find historical docs/archive references — classify those separately as a redaction/classification blocker before external publication, not a functional blocker. If the user explicitly decides the repo stays private, record that as closing the *current* publication-gate question only — it does not authorize pushing, publishing, relaxing secrets hygiene, or making the repo externally visible; state docs/scripts are left as-is under a private-repo assumption and must be revisited before any future external handoff.

## K. Ruby/Bundler on Windows/Git Bash

If direct `bundle` shims fail from an MSYS/native path mismatch, use `ruby -S bundle ...` instead. Treat `bundle check`/`rspec` failures as evidence only after capturing readable output to checkpoint/log files — compressed terminal summaries aren't enough for reviewer packets.

## L. Baseline failure-delta closure gate

If a new local fork starts with inherited test failures: capture baseline counts and exact failed examples first; require explicit delta claims per slice (e.g. "5 failures -> 3 failures -> 0 failures", with total/pending counts unchanged); never call the suite green until the full command returns rc 0 and 0 failures; report nonzero exit codes literally even if the current objective was otherwise met.

Read-only diagnosis before production-vs-spec fixes: when a failure trace points into production code but may be stale test drift, do a read-only diagnosis pass first — read the production method, the failing examples, and any sibling guard specs already covering the behavior — and classify explicitly as `spec_only`, `production_code`, or `unclear`. Do not adjust mocks to conceal a genuine production defect; if production behavior is questionable, stop and surface the decision.

Spec-only repair patterns:
- **Stale-auth repair:** when fail-closed auth makes older tokenless request specs fail, prefer satisfying the real auth predicate in tests rather than weakening/stubbing the gate. If the real same-box path is localhost + shared secret, set the secret env var in an `around` hook and send the local-auth header through the same request-helper path production uses. Restore ENV in `ensure`, and run randomized-order checks across every spec file that writes the same env var.
- **Stale-response-double repair:** if production reads real HTTP response headers and passing guard specs already prove absent-header behavior, give stale strict doubles the minimal faithful shape (e.g. `headers: {}`) rather than adding duplicate checksum assertions just to make the mock look "realistic."

## M. RuboCop handling during focused slices

If RuboCop on a touched file fails with pre-existing offenses, don't run autocorrect or broaden the slice by default — fix only offenses on lines already touched by the slice when that's mechanically safe, and record remaining offenses as inherited lint debt (don't report the file gate as green). After the target suite is green and the original slice is committed, it's safe to split remaining inherited lint debt into its own narrow housekeeping checkpoint — keep it to one file when possible, run RuboCop in reporting mode only, and prefer manual edits over `rubocop -a`/`-A`.

For `Lint/AmbiguousBlockAssociation` around mocking-library matchers (e.g. WebMock/RSpec), prefer a parenthesized matcher argument — `expect(WebMock).to(have_requested(...).with do |req| ... end)` — and have reviewers specifically confirm the block binds to `.with`. If the example is skipped/pending, label the proof as parser/static-review support rather than runtime coverage.

## N. Claude max-turn exits: verify git state before rerunning

If a Claude writer/commit packet exits with `error_max_turns`, don't immediately rerun or assume failure. Inspect actual git state first: `git status --short --branch`, recent `git log --oneline --decorate`, `git show --stat --oneline --decorate --name-only HEAD`, working-tree diff, staged diff. If the intended commit landed and the tree is clean, run the post-commit verification bundle and ask for a no-tools final/checkpoint report from the verified facts instead of redoing the commit. If the intended diff landed but no checkpoint was emitted, run the gates directly and request a no-tools checkpoint-only response from the same session.

## O. Reviewer closure & commit-shape decision pattern

Route the full diff + verification + failure-delta evidence to both reviewer lanes. Ask the writer agent for a closure resolution after reviewer feedback, especially if any checkpoint wording was imprecise. When two independent concerns are fixed in one working tree, ask the user whether to commit as separate commits, one combined commit, or leave uncommitted — recommend split commits when the concerns differ and future bisect value is high.

If a split-commit path is approved, re-run the commit-time gates immediately before staging (`git diff --check`, `git status --short --branch`, `git diff --name-only`, `git remote -v`, full suite) — don't rely on earlier review-gate output for the actual git write. Stage exact paths per concern and commit one concern at a time; after committing, run a post-commit verification bundle confirming clean status, recent commit order, push-disabled remote, `git diff --check` rc 0, and full-suite rc 0. Ask for the final user-facing status from verified facts *after* the commits, including exact commit hashes/messages, restating next-step options in plain text.

Verification bundle template for a Ruby MCP fork slice:
```text
ruby -S bundle exec rspec <target_spec> --format progress
ruby -S bundle exec rspec <guard_spec(s)> --format progress
ruby -S bundle exec rspec --format progress
git diff --check
git status --short --branch
git remote -v
git diff --name-only
```
With RuboCop: `ruby -S bundle exec rubocop <changed_file> --format simple`. With env-order leakage risk: run the two specs together with two different explicit `--seed` values.

Common reporting pitfalls: don't say a skipped/duplicate branch was "replayed" — say "intentionally skipped"; don't cite a timed-out/empty agent run as evidence — use direct git/rspec output plus a checkpoint-only report built from verified evidence; don't treat a Claude `error_max_turns` during a commit packet as proof the commit failed — verify branch/log/tree first; don't call a nonzero full-suite run "PASS" — say the objective was met while the command rc remains nonzero; don't report RuboCop as green if only current-slice offenses were removed and unrelated file offenses remain; don't present a skipped/pending spec assertion as runtime-proven; don't publish or echo production hostnames, account names, or restricted-card names in external artifacts — keep incident docs/smoke scripts frozen until the user decides publication posture, and if the user decides the repo stays private, say the publication gate is closed only under that assumption and must reopen if the repo ever goes external.
