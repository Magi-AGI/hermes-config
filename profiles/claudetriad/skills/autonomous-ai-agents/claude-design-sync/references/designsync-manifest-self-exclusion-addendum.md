# DesignSync manifest self-exclusion addendum

## When this applies

Use this after staging a DesignSync handoff package with a `manifest.json` that lists package files by hash but intentionally excludes itself to avoid a self-referential hash.

## Pitfall

If the upload packet is generated directly from `manifest.json.files`, the package upload can correctly upload every listed file while accidentally omitting `manifest.json` itself. The remote handoff then contains the review payload but lacks its integrity manifest.

## Recommended pattern

1. Keep `manifest.json` excluded from its own hash list.
2. Treat the uploaded package set as:
   - all paths in `manifest.json.files`, plus
   - `manifest.json` itself as a package metadata file.
3. In the upload packet, state both counts explicitly:
   - `hashed_file_count_excluding_manifest`
   - `expected_package_file_count_including_manifest`
4. If the main upload already succeeded without `manifest.json`, do a narrow addendum:
   - pre-write `list_files` under the prefix;
   - confirm the previously uploaded files are present;
   - confirm `manifest.json` is absent;
   - finalize/write exactly `handoff/<prefix>/manifest.json` with `deletes: []`;
   - verify the full package count including manifest;
   - report no overwrites if the path was absent before writing.
5. Do not re-upload the full package just to add the manifest. Avoid touching the already verified files unless the user explicitly approves overwrites.

## Reporting language

- Say “package files present: N/N including manifest” for final status.
- If only the listed files are present and manifest is missing, say “payload uploaded, package integrity manifest missing” rather than “fully uploaded.”
- Structural directory nodes emitted by DesignSync listings are not package files; ignore them when counting extras.
