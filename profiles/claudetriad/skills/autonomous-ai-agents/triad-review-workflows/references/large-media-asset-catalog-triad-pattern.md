# Large local media/VTT asset catalog triad pattern

Consolidated from the VTT/media asset-catalog workstream (explicit local roots such as
`D:/Patreon-Art-Asset-Inventory` and `D:/Roll20-Marketplace`, with remote Foundry serving and a
future ML training dataset as downstream, deliberately gated uses). Use whenever a user asks to
organize a large local media/dataset asset root where downstream uses may include remote serving or
ML training.

## Why this needs a triad, not just a script

Even when assets aren't moved, writing catalog scripts, progress files, NDJSON/CSV/Parquet outputs
is still a **local mutation** requiring user approval and an output-path decision. The safe shape
for this class of work is: a drafter-authored plan, adversarial review focused on mutation risk and
Windows traversal safety, and a user gate before any local writes.

## Safe phase sequence

### Phase 0: stat-only census

- Scan only explicitly approved asset roots.
- Write all outputs to a **disjoint** local catalog root (e.g. `D:/_VTT-Catalog/`), never inside a
  scanned root — reviewers correctly flag a catalog directory placed under a scan root, because the
  crawler can then catalog its own outputs, changing counts and resume behavior on the next run.
- Do not read asset bytes: no hashing, image headers, magic sniffing, ZIP EOCD reads, extraction, or
  dimension probes at this stage.
- Check NTFS last-access policy first (`fsutil behavior query disableLastAccess`) — if last-access
  updates are enabled, any byte read is itself a metadata side effect; keep the first pass strictly
  stat-only, or get explicit approval for that side effect before a later sniffing pass.
- Handle Windows reparse points explicitly — `follow_symlinks=False` alone is not sufficient. Skip
  reparse-point entries (symlinks, junctions, mount points, cloud placeholders) and assert canonical
  paths remain under the approved roots.
- Make the walker resumable with committed offsets and an output/run fingerprint; separate **resume**
  (continue one interrupted run from progress markers) from **refresh** (a new run that re-stats
  files, compares against the prior ledger, and records new/changed/missing paths).
- On Windows, avoid live-reading progress files while a long run is active — concurrent reads can
  trigger transient sharing violations around an atomic `os.replace()`. If this happens, patch the
  writer to retry the atomic replace rather than removing atomicity, and prefer checking process
  status/CPU during the run, inspecting `progress.json`/NDJSON only after the process exits.

### Phase 1: reconcile into separated entity tables

Split schema by entity rather than one flat table:

- `files.csv` — one row per physical file (path/stat/extension; hash/dimensions only after an
  approved byte-read subpass).
- `containers.csv` — one row per archive/module/container path, with blank member counts unless an
  opt-in container-read pass was separately approved.
- `master_catalog.csv` — one row per **logical** asset/scene/pack/manifest item, extending existing
  inventory metadata and carrying rights fields from the start.
- `reconcile_qa.csv` — every anomaly (extensionless, zero-byte, outside-convention, unmatched
  inventory, duplicate stem) as a QA signal, never as grounds for a destructive action.
- `summary.{json,md}`.

Every marketplace manifest item gets a logical row in `master_catalog.csv`, including
downloaded, unavailable, and platform-only items — don't drop no-file manifest rows, since the
catalog should capture owned-but-not-downloaded inventory too. Preserve the exact manifest type
(e.g. a platform's own item-type field) in the master row in addition to a broader modality field.

Preserve rights fields from the beginning with conservative defaults: a platform's personal-use-
only assets default to no-AI/not-training-cleared; independently-sourced assets default to unknown/
needs-review until the specific creator's terms are verified. Variants (grid/gridless, day/night,
animated/static, seasonal, tier, watermark, resolution) are **not** duplicates — cluster them with
evidence/confidence, never delete or merge them.

**Metadata matching must be one-to-one and conservative.** Exact `(creator_key, asset_key)` matches
consume their source metadata row first. Normalized/fuzzy matches may enrich only when unambiguous
on *both* sides and the source row is still unconsumed. Reused or ambiguous normalized matches
become QA findings (`normalized_inventory_reused`, `normalized_census_collision`,
`normalized_inventory_collision`) and must **not** copy title/tags/source_url/rights/provenance —
reviewers should treat false enrichment as a blocking catalog-correctness issue, not a nitpick.

### Phase 2: byte-read passes are opt-in and gated

Before any hashing or image probing, run a CSV-only classification pass from the finalized Phase-1
catalog: classify content from extension/path/manifest metadata only (generic files like `.json`
default to metadata/admin class unless strong indicators say otherwise); generate byte-read
*budgets* from `size_bytes` without opening any file; generate a structured pilot manifest (CSV +
JSON with a scope hash, carrying `file_record_id`, `canonical_asset_key`, `abspath`, `size_bytes`,
`mtime_ns`, `root_key`, `creator_key`, `content_class`) rather than a plain path list.

Gate every byte-read subpass explicitly: hashing/header-probe passes require explicit user
approval, an exact scope manifest, a max-files/max-bytes budget, and a stated NTFS last-access
policy; before reading, validate each scoped file against its Phase-0 metadata (approved root,
`file_record_id`, `size_bytes`, `mtime_ns`) and route any mismatch to QA instead of reading it.
Perceptual-hash and ZIP EOCD/member-count checks are separate opt-in gates from plain content
hashing — ZIP EOCD reads must stay read-only/no-extraction and should QA-fallback (not extract) on
ZIP64/oversized central directories.

### Re-scoping to a remote target (Foundry-style upload)

If the user re-scopes to "only a subset is needed on the remote server now" (e.g. one content
category), stop dataset-style processing — park ML-dataset policy and any byte-read/dedup/hash
pilots not directly needed for the upload decision, and switch to a targeted pass: identify
candidate creators/bundles from the existing catalog, separate direct-usable media from containers/
modules/zips/tokens, and preserve source/rights notes for human review. Treat any remote access
credentials/commands as sensitive operational data — redact them in summaries and never persist
secrets. Before any upload/deploy, run only a **read-only remote audit**: disk free space, current
remote data/world asset sizes, a shallow asset-directory inventory, version/path/service-state
checks as needed — and compare free space to the candidate upload budget before proposing any copy
command. Do not upload or create remote content until the user has approved the exact subset,
destination structure, space budget, and rollback/backup plan.

## Reviewer packet checklist

Ask reviewers to check: outputs are outside scan roots and no source-root writes occurred; no byte
reads happened during stat-only/Phase-0 passes; row counts reconcile across the file/container/
master ledgers; rights defaults stay conservative and no ML-training candidate is inferred merely
from local byte-read eligibility; normalized matching is strictly one-to-one with ambiguous matches
routed to QA only; pilot manifests are structured and scope-hashed; remote sync and ML-dataset
extraction remain blocked until rights/scope questions are explicitly answered; and — when a
reviewer disagrees with another (e.g. one accepts a draft catalog while another blocks on false
enrichment or unsafe matching) — the **blocking** review controls: patch, rerun, add a regression
test for the exact blocker, then route a focused closure packet back to both reviewers before
declaring the baseline approved.

## Reconcile verification checklist (run directly, don't trust a child-agent summary)

- Manifest finalized, output files exist, no leftover temp progress file.
- `files.ndjson`/`files.csv` row count equals the summary count; file IDs/paths are unique.
- Committed byte offsets match actual output file sizes for resumable writers.
- `containers.csv` count matches the container-extension policy with blank member counts if no
  container-read pass was approved.
- `master_catalog.csv` count equals asset groups + all marketplace manifest items + inventory-only
  rows.
- No row has an AI-training-allowed, remote-host-allowed, or rights-cleared flag set before the
  rights gate has actually been decided.
- Normalized QA rows are never used as provenance, title/tag enrichment, rights evidence, or
  subset-selection evidence.

## Recommended checkpoint sequence

1. Read the handoff and verify explicit roots only.
2. Ask the drafter for a read-only Phase-1 plan; forbid moves, deletes, extraction, upload, sync,
   and dataset-shard generation.
3. Route the plan to both reviewers, focused on mutation risk, schema separation, Windows traversal
   safety, rights gates, and resumability.
4. Even after approval, run read-only preflight checks: root existence, root reparse status,
   proposed output disjointness, last-access policy, manifest counts, sample folder structure.
5. Ask the user to approve the local output directory and whether the pilot is stat-only or may
   perform byte reads.
6. Generate scripts only after that gate; run a small pilot before a full background census.

## User-facing phrasing

Be explicit that Phase-1 cataloging is safe in principle, but writing catalog artifacts is still a
local mutation. State the default compactly, e.g.: "`D:/_VTT-Catalog`, stat-only pilot, defer magic
sniffing until after the last-access/side-effect decision."

Once work moves from triad-reviewed cataloging into operational upload/cost planning on a remote
service (e.g. a Foundry VTT server), that's a distinct operational-deploy workflow — load the
project's own asset-operations skill/reference rather than continuing to apply this cataloging
pattern, since it now involves live disk-space/cost tradeoffs on a remote host rather than local
read-only classification.
