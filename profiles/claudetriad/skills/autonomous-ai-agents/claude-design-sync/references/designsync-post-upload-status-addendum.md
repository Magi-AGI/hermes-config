# DesignSync post-upload status addendum pattern

Use this when a DesignSync handoff upload succeeds and verifies, but an already-uploaded `README.md`, `manifest.json`, or prompt still contains pre-upload/current-state wording such as `local_only_not_uploaded`, `not_uploaded`, or `external_write_status: local_only_not_uploaded`.

## Preferred prevention

Generate upload-facing manifests and READMEs whose status fields remain true after upload. Prefer `package_generated_at`, `intended_remote_prefix`, `pre_upload_checks`, and `safety` fields over current-state claims like `not_uploaded`.

## If discovered after upload

Do not silently overwrite the stale files. That breaks the no-overwrite promise and is a new external write.

Lowest-risk correction when the evidence package is otherwise valid:

1. Stage a single new addendum file named something like `00-UPLOAD_STATUS_VERIFIED_READ_FIRST.md` in the same local package.
2. The addendum should state:
   - authoritative upload status (`uploaded_verified` or equivalent);
   - project and prefix;
   - original expected/present file counts;
   - missing/extras result;
   - deletes `[]`;
   - overwrites `none`;
   - that it supersedes stale pre-upload wording in the README/manifest.
3. Ask Lake for explicit approval for exactly one new remote path, deletes `[]`, no overwrites.
4. Before writing, list the prefix and verify:
   - the original package files are already present;
   - the addendum file is absent;
   - there are no unexpected partial files.
5. Upload exactly the addendum file.
6. Verify the prefix afterward as `original_count + 1` files; exclude directory entries from the count.
7. In the Lake-facing relay prompt, tell Design to read the addendum first.

## Permission-gate recovery

If the one-file addendum upload hits the familiar DesignSync `finalize_plan` no-`planId` permission gate:

- treat it as no-write unless post-listing proves otherwise;
- preserve same-session continuity with the read-only/listing and approval context;
- retry only the identical one-file plan after explicit approval;
- keep `--disallowedTools 'Bash,Edit,Write'` or equivalent so the recovery cannot turn into repo mutation;
- still require post-write `list_files` verification.

## Reporting language

Be precise:

- “The original upload is verified; the stale status text is metadata hygiene.”
- “The addendum is a new file, not an overwrite.”
- “Final prefix count is original files plus the addendum; no deletes/no overwrites.”
