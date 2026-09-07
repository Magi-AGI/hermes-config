# DesignSync manifest upload integrity

Use when staging or uploading Claude Design/DesignSync handoff packages with manifests, hashes, screenshots, and review artifacts.

## Lesson

Do not use a manifest's internal hash list as the complete upload list when `manifest.json` is excluded from its own hash list to avoid self-reference. The package still includes `manifest.json`, and an "exact package upload" should upload it unless the user explicitly excludes it.

## Recommended pattern

1. Build two file sets explicitly:
   - `package_files`: every file under the staging directory that should be uploaded, including `manifest.json`.
   - `hashed_files`: files listed inside `manifest.json`, usually excluding `manifest.json` itself.
2. In the upload packet, state both counts:
   - expected package count including manifest;
   - manifest-listed/hash count excluding manifest if applicable.
3. Ask DesignSync to upload `package_files`, not merely `manifest.files`.
4. After upload, verify the prefix contains all package files while ignoring structural directory nodes emitted by `list_files`.
5. If a partial upload omitted only `manifest.json`, treat it as a package-integrity addendum, not as a new broad upload:
   - verify the prefix has the prior files and `manifest.json` is absent;
   - upload exactly `manifest.json` with deletes `[]` and no overwrites;
   - verify package count again.
6. If a command requiring external-write approval times out without user consent, stop and ask. Do not retry the write or pursue the same outcome through a different command until the user explicitly responds.

## CP069 concrete example

CP069 uploaded 21 review files from `manifest.files` but omitted `manifest.json` because the manifest was deliberately excluded from its own hash list. The upload was otherwise valid and verified. The correct recovery is a one-file manifest addendum under the same approved prefix after explicit approval, with no deletes and no overwrites.
