# Package, manifest and status hygiene

Upload-facing metadata goes wrong in a few repeatable ways: the manifest leaves itself out of the
upload, counts go stale when sidecars are added, and pre-upload status text ("not uploaded") gets
uploaded and becomes false. The upload can be valid while the metadata lies. Fix it before upload;
after upload, prefer an additive addendum.

## Build order

1. Stage only the intended handoff files in a fresh local directory.
2. Generate the review-facing files (README, design prompt, screenshots/crops, runtime facts,
   reviewer markdown).
3. Run a **high-confidence** credential scan over text files and save it (for example
   `credential-scan.json`). Match API-key / password / authorization-secret assignment patterns;
   do not flag domain words such as a game "token". Exclude raw CLI transport JSON, which can carry
   session/conversation IDs; include reviewer markdown instead.
4. Generate `manifest.json` last, after every other file exists: paths, byte sizes, sha256 (line
   counts useful for markdown).
5. Write `manifest.sha256.txt` after the final manifest. A manifest cannot honestly contain its own
   final hash; use a `self_hash_note` / `sidecar_info` field instead of a placeholder.
6. If anything is added or removed afterward, regenerate steps 4-5 completely and delete obsolete
   count or status fields. Re-read the manifest against the bytes on disk.

## Manifest self-exclusion

`manifest.json` normally excludes itself from its own hash list. The package still includes it.

- Build two explicit sets: `package_files` (everything to upload, including `manifest.json` and
  sidecars) and `hashed_files` (entries inside the manifest).
- State both counts in the upload packet with names that say what is counted, for example
  `file_count_excluding_manifest_and_sha_sidecar: 13` and
  `file_count_including_manifest_and_sha_sidecar: 15`. Drop ambiguous older fields like
  `file_count_excluding_manifest`.
- Upload `package_files`, never just `manifest.files`.
- If an upload already went up without the manifest: list the prefix, confirm the earlier files are
  present and `manifest.json` absent, write exactly that one path with `deletes: []`, verify the
  full count. Do not re-upload the package. Report "payload uploaded, package integrity manifest
  missing" until then, and "package files present N/N including manifest" after. Update any
  checkpoint `expected_count` (for example 21 becomes 22).

## Status fields that stay true after upload

Avoid current-state claims in uploaded files:

- avoid `external_write_status: not_uploaded`, `local_only_not_uploaded`,
  `status: local_package_ready_for_probe`, "no DesignSync write performed", "staged locally only";
- prefer `package_generated_at`, `intended_remote_prefix`, `pre_upload_checks: { completed: true }`,
  `canonical_status: noncanonical until the user/manual review`, `safety: { overwrites, deletes, scope }`.

Scan README, relay prompt, design prompt, upload notes and the manifest JSON itself (field names
included: a field named `manifest_upload_safe_no_not_uploaded_status` tripped the scan once) for
stale status strings before upload. Files that intentionally stay local may keep local-staging
wording.

## Stale status found after upload

The upload is still valid; the stale text is metadata hygiene. Options, least risky first:

1. **Carry a caveat** in the paste prompt: name the verified prefix, say the `not uploaded` wording
   is stale, tell Design to trust the visible prefix and the latest verification.
2. **Read-first addendum** (additive, covered by the original go-ahead): stage one new file such as
   `00-UPLOAD_STATUS_VERIFIED_READ_FIRST.md` stating status `uploaded_verified`, project, prefix,
   expected/present counts, missing/extras, `deletes: []`, overwrites none, written count, and which
   stale fields it supersedes. Before writing, confirm the original files are present and the
   addendum path absent; upload exactly that file; verify `original_count + 1`, excluding directory
   rows. Tell Design to read it first.
3. **Overwrite** the stale file only with the user's yes for that single path.

If a correction approved as an overwrite finds the path absent (self-exclusion), creating it is fine
within the approved path list, but report it as a create, not an overwrite.

Update local state after upload (`local_only_not_uploaded` becomes `uploaded_verified`, with project,
prefix, paths, `deletes_performed=false`, `overwrites_performed=false`). After any recovery upload,
the fresh verification checks manifest semantics as well as path presence.

## Pre-upload checklist

- Fresh read-only prefix probe done; every target absent (or labelled expected overwrite vs create
  if the user okayed overwrites).
- File map generated from the final staging contents; count matches intended scope.
- Manifest and sha sidecar agree with the final package; inclusion of the manifest is deliberate.
- Credential scan included with no hits.
- Upload-facing status strings scanned and corrected.
- Relay prompt names the remote prefix and the exact review block to return.
