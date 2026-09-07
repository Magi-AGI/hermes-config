# CP067 DesignSync manifest/status correction lessons

Session class: Claude Design handoff uploads through Claude Code DesignSync where a staged package includes manifest/status metadata.

## What was learned

A DesignSync upload can be correctly scoped and verified while still leaking stale upload-facing metadata if the local README/manifest were authored before remote upload. In CP067, the first tuned upload verified the approved evidence paths, but `README.md` still said the package was locally staged/not uploaded. The local `manifest.json` also self-excluded from the generated file map, so the remote prefix had the expected evidence files but not the manifest itself until a separate approved correction.

## Reusable safeguards

1. **Sanitize upload-facing status immediately before file-map generation.**
   - Scan README, manifest, relay prompt, and design prompt for stale phrases such as `not uploaded yet`, `local_staged_not_uploaded`, and `staged locally only`.
   - Status files that are intentionally local-only may mention local staging, but files uploaded into Design should not misstate remote state.
2. **Decide whether the manifest itself is part of the upload.**
   - If the manifest is generated from the file list and then written after the list is built, it can self-exclude.
   - If Design reviewers should see the manifest remotely, add it explicitly to the file map or generate a second upload manifest that includes itself intentionally.
3. **Do not silently repair remote metadata.**
   - If stale wording is discovered after upload, ask for exact approval before any overwrite/create correction.
   - State the exact remote paths, whether each is an overwrite or create, and `deletes: []`.
4. **Probe before correction.**
   - A path believed to exist may be absent because of self-exclusion. If the correction was approved as an overwrite but the path is absent, report the discrepancy; creating the approved path can be acceptable if it is strictly within the approved path list, but the final status must say it was a create, not an overwrite.
5. **Update downstream counts.**
   - If adding a missing manifest after the initial upload, the remote prefix count changes. Checkpoints and relay notes that say `expected_count: 21` may need a follow-up note that the effective remote count is now 22.

## Recommended pre-upload checklist

Before asking for or executing a DesignSync write:

- Fresh read-only prefix probe done.
- Exact file map generated from the final local staging contents.
- Upload-facing status strings scanned and corrected.
- Manifest inclusion/exclusion is deliberate and documented.
- If no overwrites are approved, every target path is absent.
- If overwrites are approved, each path is labeled as expected overwrite vs create.
- Final relay prompt references the remote prefix and asks for the exact review block.

## Reporting language

- `uploaded_and_verified` can mean path presence was verified; do not imply remote byte/hash verification unless DesignSync exposed and checked those values.
- `metadata correction` should name whether paths were overwritten or newly created.
- If the correction changes effective file count, say so explicitly in the checkpoint.
