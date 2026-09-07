# DesignSync read-first upload-status addendum

Use when a DesignSync handoff has already uploaded and verified, but an uploaded README/manifest still contains pre-upload wording such as `local_only_not_uploaded`.

## Pattern

1. Treat the upload itself and the metadata hygiene problem separately: exact file set can be verified even if a manifest/status field is stale.
2. Do not silently overwrite uploaded README/manifest files. Overwriting is a new external write and needs exact approval.
3. If the original promise was no-overwrite and the stale wording could confuse Design, prefer a new unmistakable addendum such as `00-UPLOAD_STATUS_VERIFIED_READ_FIRST.md`.
4. The addendum should state authoritative post-upload facts: project, prefix, file count, missing/extras, deletes, overwrites, written count, and which stale fields it supersedes.
5. Ask for approval for exactly that one new file; before writing, verify the original expected files are present and the addendum path is absent.
6. After writing, verify file count as original files plus the addendum; exclude structural directory entries from the count.
7. In the user relay prompt, explicitly tell Claude Design to read the addendum first.

This preserves the no-overwrite promise while giving the design reviewer a current status source.
