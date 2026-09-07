# QCellect-style contract-to-implementation triad pattern

Use this reference when a source-of-truth agreement or business document must drive both docs
alignment and implementation work in a repo (e.g. a signed contract's Section 4 answer-contract
becoming a RAG service's actual response schema). For the contract-drafting side of this same
workstream, see `references/commercial-documents-triad-drafting-patterns.md`.

## Durable workflow lessons

1. **Commit aligned governing docs before implementation, once approved.** Keep the commit local
   unless explicitly told to push; stage only the aligned docs named in the task. If a reviewer
   finds a blocker in the docs commit before push, patch the doc and
   `git commit --amend --no-edit` so implementation still starts from one clean local baseline.
2. **Treat reviewer verdicts precisely.** `approve`/`approve_with_notes` means usable, subject to
   the listed notes; `changes_required` means route a narrow fix packet to the writer before
   continuing; a timeout or auth failure is `no_verdict` — it can be reported as missing coverage if
   the user wants to move quickly, but never called full triad sign-off.
3. **Use narrow implementation slices after contract alignment**: first pin the response contract
   and a synthetic corpus with tests; next address reviewer risks (unsupported-answer gating, quote/
   summary grounding, a smoke eval); only then improve retrieval, once a smoke harness exists so
   retrieval changes are measured rather than subjective.
4. **Keep source-of-truth and deferred artifacts separate.** Don't edit contract-type docs unless
   the user authorizes contract cleanup; if older milestone/contract docs are deferred, list them
   explicitly as untouched and don't let stale terms in those files block implementation.
5. **Verification bundle for each checkpoint:** full test suite; task-specific smoke/eval command;
   `git diff --check`; `git status --short --branch`; reviewer verdicts and exact remaining
   nonblocking notes.

## Implementation sequence that worked

- Build on mock/synthetic data until a real-corpus preflight clears.
- Implement the contract's answer schema before retrieval tuning: `answer_status`, `question_type`,
  `summary`, `evidence` (with quote/source/hash fields), `sources`, `confidence`,
  `unsupported_or_unknown_items`, and an optional decision-card-style output only for documented-
  decision queries.
- Make grounding-critical behavior deterministic in service code, not just prompts: no-evidence and
  irrelevant-evidence paths return `no_supported_answer`; evidence quotes are copied verbatim from
  retrieved passages, never paraphrased by the model; a decision-card-style output uses explicit
  textual decision markers plus ghost-decision safeguards; model-authored summaries pass a
  conservative grounding gate before being presented as supported.
- Add an offline smoke harness **before** hybrid retrieval: at least 10 synthetic queries; explicit
  no-supported-answer cases; at least 3 documented-decision cases; a ghost-decision negative case; a
  fabricated-quote count check; status/type correctness; per-query source-count expectations where
  applicable.
- Then add hybrid retrieval: a lexical (BM25-style) scorer; dense retrieval; rank fusion (RRF)
  rather than raw score mixing; dedupe by chunk id; adjacent same-document expansion as supporting
  context; explicit cache invalidation on upsert.

## Pitfalls

- Don't let a CLI/plain-file fallback be worded as an alternate acceptance path if the governing
  agreement requires wiki summary cards/search/snapshot records — label such paths as internal
  sequencing only.
- Don't silently count retrieval misses as success. If temporarily tolerated, budget and report
  them explicitly, and drive the budget to zero once hybrid retrieval lands.
- BM25/all-record caches must invalidate on upsert, not only on a collection-count change — the same
  IDs/count can still mean changed underlying text.
- Clarify explicitly what `top_k` means in a hybrid pipeline — it may denote selected fused hits
  *before* parent-document expansion, if expansion can return additional context chunks beyond that
  count.
- If a secondary reviewer repeatedly times out, keep implementing but continue reporting the
  verdict as missing — never imply consensus that didn't happen.
