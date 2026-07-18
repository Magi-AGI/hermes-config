# VTT / media asset catalog Phase 1–2 lessons

Session pattern distilled from a local VTT asset organization workflow over explicit roots `D:/Patreon-Art-Asset-Inventory` and `D:/Roll20-Marketplace`, with remote Foundry and ML dataset work deliberately gated.

## Safe phase sequence

1. **Stat-only census first**
   - Scan only explicitly approved asset roots.
   - Write all outputs to a disjoint local catalog root such as `D:/_VTT-Catalog/`, never inside scanned roots.
   - Do not read asset bytes: no hashing, image headers, magic sniffing, ZIP EOCD, extraction, dimension probes, or extension repair.
   - Make the walker resumable with committed offsets and an output/run fingerprint.
   - On Windows, avoid live-reading progress files while a long run is active; concurrent reads can trigger transient sharing violations around atomic `os.replace`. Inspect after process exit.

2. **Reconcile after census, before downstream work**
   - Produce separate ledgers: physical `files.csv`, `containers.csv`, logical `master_catalog.csv`, and `reconcile_qa.csv`.
   - Preserve rights fields from the beginning. Conservative defaults are required: Roll20 personal-use-only/no-AI by default; Patreon unknown/needs-review until creator terms are verified.
   - Include every manifest item, even unavailable/vtt-only rows, so the catalog captures owned-but-not-downloaded inventory.
   - Treat extensionless, zero-byte, outside-convention, unmatched inventory, and duplicate stem conditions as QA signals rather than destructive actions.

3. **Metadata matching must be one-to-one**
   - Exact `(creator_key, asset_key)` matches consume source metadata rows first.
   - Normalized/fuzzy matches may enrich only when unambiguous on both sides and the source row is unconsumed.
   - Reused/ambiguous normalized matches become QA (`normalized_inventory_reused`, `normalized_census_collision`, `normalized_inventory_collision`) and must not copy title/tags/source_url/rights/provenance.
   - Reviewers should treat false enrichment as a blocking catalog correctness issue.

4. **Stage 0 before byte reads**
   - Before hashing or image probing, run a CSV-only classification pass from the finalized Phase 1 catalog.
   - Classify content from extension/path/manifest metadata only; generic `.json` should default to metadata/admin unless strong VTT indicators exist.
   - Generate byte-read budgets from `size_bytes`; do not open asset paths.
   - Generate structured pilot manifests (`csv` + `json` metadata with scope hash) instead of plain path lists only. Include `file_record_id`, `canonical_asset_key`, `abspath`, `size_bytes`, `mtime_ns`, `root_key`, `creator_key`, and `content_class`.

5. **Gate every byte-read subpass**
   - Stage 1 hashing/header probes require explicit user approval, exact scope manifest, max files/bytes, and NTFS last-access policy.
   - Before reading, validate each scoped file against Stage 0 metadata: approved root, file_record_id, size_bytes, and mtime_ns; mismatch goes to QA.
   - Keep pHash and ZIP EOCD/member count as separate opt-in gates. ZIP EOCD must be read-only/no extraction and should handle ZIP64/oversized central directories by QA fallback, not extraction.

6. **If the user re-scopes to Foundry/EC2, stop dataset-style processing**
   - When the user says only a subset is needed on EC2/Foundry now (for example “only sci-fi maps”), park ML dataset policy and byte-read/dedup/hash pilots unless they are directly needed for the upload decision.
   - Switch to a Foundry asset pass: identify candidate creators/bundles from the existing catalog, separate direct Foundry media (static/animated maps) from containers/modules/zips/tokens, and preserve source/rights notes for human review.
   - Pull the relevant Administrator/Foundry access cards and treat their commands as sensitive operational data: redact credentials in summaries and do not persist secrets.
   - Before any upload/deploy, run only a read-only remote audit: disk free space (`df`), current Foundry data/world asset sizes (`du`), shallow asset directory inventory, Foundry version/world path, and service state if needed. Compare free space to the candidate upload budget before proposing copy commands.
   - Do not upload to `/opt/foundrydata` or create scenes until the user has approved the exact subset, destination structure, space budget, and rollback/backup plan.
   - Once the work moves from triad-reviewed cataloging into operational Foundry upload/cost planning, load `foundry-vtt-asset-operations`; its reference `magi-foundry-sci-fi-asset-pass-2026-07.md` contains the concrete EC2 disk audit, sci-fi curation manifest pattern, EBS cost check, and “strictly necessary maps only” re-scope lesson.

## Reviewer packet checklist

Ask Gemini/Codex to check:
- outputs are outside scan roots and no source-root writes occurred;
- no byte reads happened in stat-only/Stage 0 passes;
- row counts reconcile across file/container/master ledgers;
- rights defaults stay conservative and no ML candidate is inferred from local byte-read eligibility;
- normalized matching is one-to-one and ambiguous matches are QA-only;
- pilot manifests are structured and scope-hashed;
- remote Foundry sync and ML dataset extraction remain blocked until rights/scope answers are recorded.

## User-facing gate wording

When asking for the first byte-read pilot, surface the exact IO budget and scope:
- number of files;
- total bytes to read;
- creators included;
- whether Roll20/animated/container files are excluded;
- what signals will be computed;
- that no extraction, deletion, rename, sync, or ML training will occur.
