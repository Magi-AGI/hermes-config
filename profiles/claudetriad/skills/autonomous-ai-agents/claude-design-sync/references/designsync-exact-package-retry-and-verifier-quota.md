# DesignSync exact-package upload retry and verifier-quota caveat

Use this when a Claude Design handoff package has been locally staged, hash/manifest checked, read-only prefix-probed, and explicitly approved by the user, but the first DesignSync upload run reaches `finalize_plan` without a `planId` because the permission surface was declined or not accepted.

## Durable pattern

1. Treat a no-`planId` upload as **no write unless readback proves otherwise**. Save the result and state that zero bytes were written only if the tool explicitly reports no `write_files` call / no present paths.
2. Before retrying, preserve the first upload session ID. A fresh bypass session may correctly reject claims of prior approval as prompt injection.
3. Retry in the **same Claude Code DesignSync session** that saw the read-only project/prefix probe and approval context.
4. Keep the retry constrained:
   - `--permission-mode bypassPermissions` only for the DesignSync plan/write surface,
   - `--disallowedTools 'Bash,Edit,Write'`,
   - exact local staging directory via `--add-dir`,
   - exact approved target prefix and file list,
   - no overwrites unless explicitly approved,
   - `deletes: []` / none.
5. In the retry packet, make the first step another read-only `list_files` of the target prefix. If any target path now exists unexpectedly, stop with `blocked_existing_prefix` unless all expected paths are already present and the packet can honestly report `already_uploaded_and_verified`.
6. After `write_files`, verify in the same session with a post-upload `list_files`: all expected paths present, no missing paths, and no extra file paths under the target prefix.

## Counting and listing quirks

- Be explicit about file counts. A local manifest may list package entries excluding `manifest.json` itself; the approved upload count should include every file actually uploaded, including the manifest file.
- DesignSync/project `list_files` may return structural directory/container nodes for nested paths. Do not count those as extra uploaded files; separate actual file paths from directory nodes in the result.
- `PROJECT_TYPE_PROJECT` is acceptable for plain handoff file buckets. It only means design-system component/card semantics may not apply.

## Independent verifier caveat

A fresh post-upload verification session is ideal, but if it fails from model/session quota after the same upload session already performed pre/post `list_files` verification, classify the fresh verifier as `no_verdict` rather than reversing the upload result. Report the caveat plainly and either retry after reset if the task demands independent verification, or proceed to the user relay when the same-session evidence is exact and non-ambiguous.

## User-facing wording

If the first upload failed at the plan gate, say: “The upload did not happen; preflight passed, but DesignSync did not return a planId, so no files were written.” If the same-session retry succeeds and verifies, say: “Uploaded and verified from the upload session; separate verifier was quota-blocked” rather than implying two independent confirmations occurred.