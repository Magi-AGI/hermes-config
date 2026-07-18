# Large Local Asset Catalog Triad Pattern

Use this reference when a user asks to organize large local media/VTT/dataset asset roots and downstream uses include remote serving or ML training.

## Session-derived pattern

Context: Lake asked to organize VTT assets from explicit local roots (`D:/Patreon-Art-Asset-Inventory`, `D:/Roll20-Marketplace`) for local use, EC2/Foundry serving, and a future map-generator training dataset. The safe approach was a Claude-led plan, Gemini/Codex adversarial review, and a user gate before any local writes.

## Key lessons

1. **Local catalog writes are still mutations.** Even if assets are not moved, writing scripts, progress files, NDJSON, CSV, or Parquet requires user approval and an output path decision.
2. **Do not put catalog outputs inside scanned roots.** Reviewers correctly flagged `_catalog/` under a scan root as unstable: the crawler can catalog its own outputs, changing counts and resume behavior. Prefer a disjoint sibling output directory such as `D:/_VTT-Catalog/` and still hard-exclude it.
3. **First pass should be stat-only.** For multi-TB media libraries, separate fast/stat metadata collection from byte-reading passes. Magic-byte sniffing, image dimension reads, ZIP EOCD reads, full hashing, and perceptual hashing should be opt-in subpasses.
4. **Check NTFS last-access before sniffing.** `fsutil behavior query disableLastAccess` can show last-access updates enabled. If enabled, byte reads are a metadata side effect; keep the first pass stat-only or ask the user to approve the side effect for a later sniffing pass.
5. **Handle Windows reparse points.** `follow_symlinks=False` is not sufficient. Skip reparse-point entries (symlinks, junctions, mount points, cloud placeholders) and assert canonical paths remain under approved roots.
6. **Separate resume and refresh modes.** Resume continues one interrupted run from progress markers. Refresh creates a new run, re-stats files, compares with prior ledger, and records new/changed/missing paths.
7. **Split schema by entity.** Use at least three record families:
   - `file_record`: one physical file, path/stat/extension/hash/dimensions later.
   - `asset_record`: one logical scene/pack/post, extending existing inventory metadata and carrying rights fields.
   - `container_record`: one ZIP/module/token pack, with member counts only after an opt-in read-only container pass.
8. **Variants are not duplicates.** Grid/gridless, day/night, animated/static, seasonal, tier, watermark, and resolution variants should be clustered with evidence/confidence, not deleted or merged.
9. **Rights travel in the catalog.** Add rights/license fields from the start; default to unknown/not-cleared for ML training and public distribution. Roll20/personal-use-only assets should not be assumed training-cleared.
10. **Remote sync and ML dataset generation are separate gates.** EC2/Foundry needs audience, storage, auth, and Foundry layout answers. Training needs model target, tiling/resolution, grid policy, dataset location, and explicit license clearance.
11. **Do not inspect live progress files during Windows background runs unless necessary.** If an atomic `os.replace()` progress writer hits transient sharing violations, patch the writer to retry the atomic replace rather than removing atomicity. During long runs, prefer process status/CPU checks and inspect `progress.json`/NDJSON only after the process exits.
12. **Reconcile after census into separate entity tables.** A good Phase-1 baseline is usually: `files.csv` (one physical path), `containers.csv` (one archive/module/container path, no member reads yet), `master_catalog.csv` (one logical asset/pack/manifest item), `reconcile_qa.csv`, and `summary.{json,md}`. Keep this under the disjoint catalog output root, not under any scanned asset root.
13. **Inventory enrichment must be one-to-one and conservative.** Exact `(creator_key, asset_key)` matches consume their metadata row. Normalized matches may enrich only when the normalized inventory key and normalized census group are both unique and the inventory row is unconsumed. Reused exact rows, inventory-side collisions, and census-side collisions should become QA findings and must not copy title/tags/source URLs into asset rows.
14. **Every marketplace manifest item gets a logical row.** For Roll20-style manifests, include downloaded, unavailable, and VTT-only items in `master_catalog.csv`; link downloaded zips by numeric stem, but do not drop no-file manifest rows. Preserve exact manifest type (for example `roll20_item_type`) in the master row in addition to broad modality.
15. **Reviewer disagreements are useful closure gates.** If one reviewer accepts a draft catalog and another blocks on false enrichment or unsafe matching, treat the blocking review as controlling. Patch, rerun, add regression tests for the exact blocker, then route a focused closure packet back to both reviewers before declaring the catalog baseline approved.

## Reconcile verification checklist

After a full run, verify with direct file reads/scripts rather than child-agent summaries:

- manifest finalized and output files exist; no leftover temp progress file;
- `files.ndjson`/`files.csv` row count equals summary count; file IDs/paths are unique;
- committed byte offsets match actual output file sizes for resumable writers;
- `containers.csv` count equals the container-extension policy and has blank member counts if no container-read pass was approved;
- `master_catalog.csv` count equals Patreon asset groups + all marketplace manifest items + inventory-only rows;
- no row has `ai_training_allowed=yes`, `remote_host_allowed=yes`, or `review_state=rights-cleared` before the rights gate;
- normalized QA rows are not used as provenance, title/tag enrichment, rights evidence, or subset-selection evidence.

## Recommended checkpoint sequence

1. Read handoff and verify explicit roots only.
2. Ask Claude for a read-only Phase-1 plan; forbid moves, deletes, extraction, upload, sync, and dataset shard generation.
3. Route plan to Gemini/Codex; focus review on mutation risk, schema separation, Windows traversal safety, rights gates, and resumability.
4. If reviewers approve, still run read-only preflight checks: root existence, root reparse status, proposed output disjointness, last-access policy, manifest counts, sample folder structure.
5. Ask the user to approve the local output directory and whether the pilot is stat-only or may perform byte reads.
6. Generate scripts only after that gate; run a small pilot before full background census.

## User-facing phrasing

Be explicit that Phase 1 cataloging is safe in principle, but writing catalog artifacts is a local mutation. Present the default recommendation compactly: `D:/_VTT-Catalog`, stat-only pilot, defer magic sniffing until after last-access/side-effect decision.
