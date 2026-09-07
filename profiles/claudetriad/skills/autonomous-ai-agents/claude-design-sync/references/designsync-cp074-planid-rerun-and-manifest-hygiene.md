# DesignSync CP074 — no-planId rerun and upload-facing manifest hygiene

Use this reference when an approved Claude DesignSync handoff is staged locally, the target prefix has been probed empty, but the normal print-mode upload returns a `finalize_plan` permission body/error with **no `planId`**.

## Validated recovery pattern

1. Treat the first result as **not uploaded** unless `write_files` actually ran and a fresh list verifies files. In CP074, `finalize_plan` returned no `planId`; `write_files` could not be called; present count was still `0`; zero bytes were uploaded.
2. Preserve the exact user-approved scope in a checkpoint packet:
   - project ID/name;
   - exact target prefix;
   - exact file count and local→remote path list;
   - deletes `[]`;
   - no overwrites.
3. Resume the same Claude Code DesignSync session that performed the read-only probe and saw the approved packet. Do not start a fresh bypass session that only asserts prior approval.
4. In the recovery packet, require a fresh read-only prefix re-list before any write:
   - if all expected files are already present and no extras exist, return `already_present_verified`;
   - if the prefix is empty, upload exactly the approved files;
   - if unexpected paths exist, stop with `blocked_existing_paths`.
5. Run the recovery with DesignSync-only constraints: allow DesignSync tools, but disallow repo/shell writes such as `--disallowedTools 'Bash,Edit,Write'`. A CLI flag such as `--permission-mode bypassPermissions` may be appropriate only for the same approved session and exact no-delete/no-overwrite scope.
6. If the second `finalize_plan` returns a real `planId`, check that its writes array exactly matches the approved list and deletes remain `[]`, then call `write_files` once.
7. Always run a fresh read-only verification after upload from a separate/new verification prompt when practical. Count only files under the prefix; ignore structural directory nodes. Report missing/extras explicitly.
8. Be precise in reporting: if the rerun succeeded because `finalize_plan` issued a planId, do not overstate that a dangerous bypass wrote files without approval. Say that the earlier permission-gate artifact is superseded by a verified same-session upload.

## Upload-facing manifest hygiene

Before asking for upload approval, ensure uploaded manifests remain truthful **after** upload:

- Avoid stale fields or marker strings such as `not_uploaded`, `local_only_not_uploaded`, or `no DesignSync write performed` anywhere in upload-facing README/prompt/manifest text. CP074 caught a false positive in a field name (`manifest_upload_safe_no_not_uploaded_status`) and renamed it before upload.
- A manifest cannot honestly contain its own final SHA-256. Put the manifest hash in `manifest.sha256.txt` and use manifest fields such as `sidecar_info` / `self_hash_note` instead of a self-hash placeholder.
- Include exact intended upload count and paths, plus bytes/hashes for content files. If sidecars are generated after the manifest, verify their bytes and paths explicitly.
- Run a high-confidence credential scan over text files and report `passed`/findings before upload. Do not flag game/domain words such as “token” unless they match secret-like assignment patterns.

## Minimum final report

- project name/id and prefix;
- expected and verified file count;
- missing/extras;
- deletes `[]` and overwrites false;
- whether normal upload first hit no-`planId`;
- whether recovery reused the same session;
- verification method (`get_project`/`list_files`, no writes during final verification).
