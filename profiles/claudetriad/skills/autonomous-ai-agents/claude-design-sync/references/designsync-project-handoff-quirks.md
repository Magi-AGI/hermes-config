# DesignSync project handoff quirks

Use this reference when routing artifacts into `claude.ai/design/p/<uuid>` projects through Claude Code DesignSync.

## Key distinction

DesignSync provides project/file sync. It is not currently a guaranteed live chat bridge into hosted Claude Design. The reliable workflow is:

1. upload/read files in the design project;
2. ask the user or hosted Claude Design UI to run the review;
3. have the result pasted back into Hermes;
4. record and relay the verdict through the triad.

Do not describe this as “impossible”; describe it as “file/project sync works, live hosted-chat control may not be exposed.”

## Print-mode ambiguity pattern

In Claude Code print mode, DesignSync write steps can appear ambiguous:

- `get_project` and `list_files` succeed;
- `finalize_plan` reports declined/blocked or returns no plan ID;
- a later probe may show the intended files actually present.

Do not immediately report failure from the first blocked-looking write result. Run a fresh read-only verification:

- `get_project` target UUID;
- `list_files` under the target prefix;
- compare exact expected paths;
- report missing/extra paths;
- state whether deletes/overwrites were performed.

If all expected files are present and no extras exist, record the upload as **verified present**, with a note that write-result reporting was ambiguous and resolved by read-only verification.

## Project type note

Some Claude Design project URLs report `PROJECT_TYPE_PROJECT`, not `PROJECT_TYPE_DESIGN_SYSTEM`. This does not by itself prove uploads are impossible. Treat it as a caveat: regular project file buckets may still accept handoff files, while design-system card/component behavior may not apply.

## Safe handoff rules

- Use non-colliding prefixes like `handoff/<topic-version-date>/`.
- Never overwrite existing paths without explicit approval.
- Keep `deletes: []` unless deletion is explicitly requested.
- Include a `manifest.json` with paths, sizes, and hashes.
- After upload, perform a read-only verification in a fresh prompt/session when practical.

## Verification result schema

```text
DESIGNSYNC_VERIFY
status: verified | missing | inaccessible | unavailable | blocked
project_id: ...
project_name: ...
target_prefix: ...
expected_count: ...
present_count: ...
missing_paths:
  - ...
extra_paths_under_prefix:
  - ...
writes_performed: false
deletes_performed: false
notes:
  - ...
END_DESIGNSYNC_VERIFY
```
