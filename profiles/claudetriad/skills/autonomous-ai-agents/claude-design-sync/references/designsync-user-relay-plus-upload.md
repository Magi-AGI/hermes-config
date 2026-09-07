# DesignSync when the user will relay Claude Design chat

Use when a user provides a Claude Design project ID/URL and says they will relay messages to Claude Design.

## Lesson

User relay and DesignSync upload are complementary, not alternatives. If the artifacts are local, still use Claude Code DesignSync to upload and verify a non-colliding `handoff/.../` prefix when possible, then give the user a short prompt naming that prefix to paste into Claude Design.

## Reliable pattern

1. Stage exact local files in a handoff directory with manifest/hashes and any credential scan appropriate for the artifact class.
2. Probe DesignSync read-only: `get_project`, project type/editability, `list_files` for the target prefix.
3. Require an empty/non-colliding prefix unless overwrite/delete was explicitly approved.
4. Run `finalize_plan`/write with exact paths and `deletes: []`.
5. If `finalize_plan` returns no `planId`, first verify the prefix is still empty. Then retry only with a tightly scoped DesignSync-only permission bypass: no Bash/Edit/Write repo tools, no deletes, no overwrites, exact staged files.
6. Independently verify in a fresh read-only Claude Code DesignSync pass: exact expected paths present, no extras under prefix, writes/deletes false.
7. Give the user a pasteable Claude Design prompt referencing the verified prefix.

## Wording

Good:

> I uploaded and independently verified `handoff/<topic>/`. Please paste this review prompt to Claude Design.

Bad:

> Since you can relay messages, here is a zip; I did not try DesignSync.

unless DesignSync probing or authorization truly failed and the blocker is reported.
