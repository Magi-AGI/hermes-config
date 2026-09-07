# DesignSync visual handoff identity, crop, and manifest gates

Session lesson from CP071 LedgeBoardGame portrait highlight/visitor-family evidence handoff.

## Problem shape

Visual-polish handoffs often reuse remembered Design project IDs, generated manifests, and crop/contact-sheet helpers. Any of those can silently drift:

- A remembered project ID can belong to a different workstream even when the target prefix is absent.
- Checkpoint numbers collide across workstreams (`CP071` in Ledge and deck work were unrelated), so a plausible slug is not proof of destination.
- Package files can differ from upload-facing manifest records, especially when `manifest.json` and `manifest.sha256.txt` are meant to ship as metadata.
- Derived crops can be contaminated by prior diagnostic overlays/crosshairs if regenerated from annotated files or not overwritten cleanly.
- A pre-upload manifest may become stale after a verified upload if it says `not_uploaded` / `local_only_not_uploaded`.

## Durable workflow

### 1. Prove the Design project, not just the prefix

Before any write, recover the project ID from workstream-local records and perform a read-only DesignSync probe:

1. `get_project` the candidate ID and require the expected project name.
2. `list_files` and require a prior known handoff prefix for the same workstream to exist with the expected file count.
3. Require the new target prefix to be absent or exactly already-complete/idempotent.
4. If the project name is wrong, STOP even if the new prefix is absent and no overwrite would occur.

For LedgeBoardGame, CP071 used CP069's verified prefix and count as the identity proof: `handoff/cp069-statuslog-nameplate-overlap-2026-08-31/` with 22 files.

### 2. Resolve the exact upload count before approval

If the local package has N files but the manifest has M records, do not let the upload tool decide implicitly. Record the intended remote count before asking the user to approve:

- Are package metadata files (`manifest.json`, `manifest.sha256.txt`) included?
- Are helper/debug scripts excluded?
- Are duplicate-but-separately-labeled artifacts intentional?
- What exact post-upload count and path list should readback verify?

The user approval text should include project name/ID, prefix, count, deletes `[]`, and overwrite policy.

### 3. Clean-crop hygiene for visual review packages

Full runtime frames are authoritative; crops are derived review aids. For crop packages:

1. Regenerate crops from raw full-frame sources, not prior annotated crops/contact sheets.
2. Keep labels outside the crop image. Do not add crosshair/marker overlays inside review crops unless explicitly requested.
3. Programmatically compare each crop against a direct crop of its source frame (for example PIL `ImageChops.difference(...).getbbox() is None`).
4. Inspect the contact sheet visually after the programmatic check.
5. If two crops have identical hashes, decide whether that is intentional labeling or a wrong source/box before upload.

### 4. Handle stale manifest status after upload

If an already-uploaded manifest still says `staged_local_not_uploaded` or similar:

- Do not silently overwrite it; a one-file correction is a new external write.
- If review can proceed, carry an explicit caveat that the DesignSync upload result/readback is authoritative.
- If downstream tooling depends on the manifest semantics, stage a one-file manifest correction and ask for exact overwrite approval.

### 5. DesignSync permission gate language

When `finalize_plan` returns the approval summary but no `planId`, no write occurred. Verify with a fresh read-only list before reporting. A later successful retry is not necessarily a bypass; if the user approved the tool permission prompt, describe it as permission granted rather than implying the gate was circumvented.

## Reporting checklist

For visual handoffs, report:

- project name and ID verified
- prior workstream prefix proof
- target prefix status before write
- exact expected count
- deletes/overwrites policy
- uploaded/readback actual count
- missing/extras under prefix
- any stale-manifest caveat
- next paste-ready Design review prompt
