# DesignSync upload manifest/status sanitization

Session lesson from CP104B Magi pitch-deck handoff upload.

## Problem shape

A local handoff package may include a generated `manifest.json` before upload. That manifest is useful for hashes and staging verification, but fields like `external_write_status: not_uploaded` or `status: local_handoff_package_ready_for_designsync_probe` become stale immediately after a successful DesignSync upload.

In CP104B, the package uploaded and verified correctly, but post-upload read-only verification flagged the uploaded manifest as internally stale because it still said no upload/write had occurred. The upload itself was valid; the stale field was a metadata hygiene issue caused by using the pre-upload manifest as an uploaded artifact.

## Durable workflow adjustment

Before asking for external upload approval:

1. Generate an upload-facing manifest that is safe to remain true after upload, or mark pre-upload status as explicitly time-scoped.
2. Prefer fields such as:
   - `package_generated_at`
   - `intended_remote_prefix`
   - `canonical_status: noncanonical until Lake/manual review`
   - `files: [...]` with bytes/hashes
   - `safety: { overwrites, deletes, scope }`
3. Avoid fields that will become false once uploaded:
   - `external_write_status: not_uploaded`
   - `status: local_package_ready_for_probe`
   - `no DesignSync write performed`
4. If a manifest must include pre-upload state, label it unambiguously, e.g. `pre_upload_checks: { completed: true }`, not as current global status.
5. Scan the manifest as part of the upload-facing stale-marker scan. Do not scan only markdown source files.

## If stale manifest metadata is discovered after upload

- Do not silently overwrite the manifest; that is a new external write and needs explicit approval if the prefix already exists.
- Report the distinction clearly: uploaded file set is verified, but manifest contains stale metadata.
- If the stale field matters for downstream Design review, stage a one-file manifest correction and ask for exact overwrite approval for that single path.
- If it does not affect the review, carry it as a caveat and keep the no-overwrite promise.

## Related same-session bypass pattern

This lesson composes with the no-`planId` / same-session bypass retry pattern: after a bypass upload succeeds, run a fresh read-only verification that checks both exact file paths and manifest semantics, not just path presence.
