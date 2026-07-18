# DesignSync upload: idempotent verification and MIME retry pattern

Use this when uploading design handoff artifacts into a Claude Design project and the write run is interrupted, hits max turns, or fails on a file MIME type.

## Pattern

1. Stage a small, explicit manifest: prefix, project id/name, exact file names, and deletes `[]`.
2. Before writing, run a read-only `get_project`/`list_files` check for the exact prefix.
3. If the prefix is absent or empty, write exactly the expected files and no deletes.
4. If the run times out or hits max-turns after a possible write, do **not** blindly retry the write. First run a read-only verification:
   - if all expected paths exist and there are no extras, record `uploaded_and_verified` and stop;
   - if the prefix is partial or has extras, stop as `blocked_existing_paths` unless the user explicitly approves a repair plan.
5. If `write_files` rejects a `.patch` or diff artifact because it inferred `text/x-patch`, retry with that file treated as `text/plain`, then verify the full prefix.
6. Preserve provenance: note whether the final pass wrote files or was an idempotent no-op verification after an earlier successful write.

## Review-packet wording

For metrics-only UI/design handoffs where fresh screenshots are unavailable, state the limitation explicitly and ask Claude Design to decide whether pixels are required. Include source diff, runtime metrics that directly confirm each visual constant, source-review verdicts, and the exact screenshot/capture failure. Do not upload or cite stale screenshots that captured the wrong state.
