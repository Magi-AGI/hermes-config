# DesignSync manifest sidecars and count hygiene

Use this reference when staging Claude Design / DesignSync handoff packages with manifests, credential scans, and checksum sidecars.

## Durable lesson

If you add package-quality sidecars after first generating `manifest.json` — for example `credential-scan.json` or `manifest.sha256.txt` — regenerate the manifest completely before asking for upload approval. Do not just append files and leave old count fields in place.

CP072 caught this before upload: the package grew from 13 to 15 files after adding a credential scan and checksum sidecar, but the manifest still had an older `file_count_excluding_manifest` field. Upload-facing metadata must not contain stale counts or status fields.

## Recommended package sequence

1. Stage only the intended Design handoff files under a fresh local directory.
2. Generate review-facing files: README, design prompt, screenshots/crops, runtime manifests, reviewer markdown.
3. Run a local credential/high-risk text scan and save a review artifact such as `credential-scan.json`.
   - Exclude raw transport JSON if it can contain session/conversation IDs.
   - Include reviewer markdown, not raw CLI transport logs, unless raw logs are explicitly needed and sanitized.
4. Generate `manifest.json` after the scan artifact exists.
5. Generate `manifest.sha256.txt` after the final manifest is written.
6. If anything is added/removed after that, repeat steps 4-5 and remove obsolete count/status fields.

## Count-field convention

Prefer explicit fields that say what is counted, e.g.:

```json
{
  "file_count_excluding_manifest_and_sha_sidecar": 13,
  "file_count_including_manifest_and_sha_sidecar": 15
}
```

Avoid keeping older ambiguous fields such as `file_count_excluding_manifest` after adding checksum sidecars, because reviewers and upload agents can misread the package scope.

## Upload gate

Before asking the user to approve an external DesignSync upload, verify:

- local file count matches the proposed approval phrase;
- `manifest.json` and `manifest.sha256.txt` agree with final package contents;
- credential scan result is included and has no token/password/API-key hits;
- target prefix was probed read-only and is empty/non-colliding;
- approval text states exact count, target project/name, target prefix, `deletes []`, and no overwrites.
