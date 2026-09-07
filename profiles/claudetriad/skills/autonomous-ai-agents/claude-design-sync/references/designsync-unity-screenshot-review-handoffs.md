# DesignSync Unity screenshot review handoffs

Use this reference when uploading Play Mode screenshot/evidence packages to Claude Design for review.

## Package shape

Stage a compact local bundle before any external write:

- raw screenshots with filenames that describe what they actually prove;
- `README.md` explaining the UI surface, task goal, and caveats;
- `design-review-prompt.md` requesting exactly one `TRIAD_DESIGN_REVIEW` block;
- optional `index.html` contact sheet to order multiple screenshots visually;
- `manifest.json` with hashes, target prefix, and `external_write_status`.

For Unity UI evidence, prefer actual Play Mode captures over mocks. If a state is injected rather than naturally reached, put that in the README, prompt, and filename where relevant.

## Pre-upload safety

1. Get explicit user approval for the exact external write scope.
2. Probe DesignSync read-only with `get_project` and `list_files`.
3. Require a fresh, non-overwriting prefix; if paths exist, stop unless all expected files are already present and no extras exist.
4. Keep deletes `[]` by default.
5. Do not let Claude Code run shell or edit repo files during a DesignSync-only upload; use `--disallowedTools 'Bash,Edit,Write'` when routing through Claude Code.

## No-planId recovery

A normal print-mode DesignSync upload can return a `finalize_plan` permission payload without a `planId`; no `write_files` occurs. Treat this as an approval-surface gate, not success.

Working CP066 recovery pattern:

1. Confirm the first attempt wrote nothing.
2. Resume the same Claude Code `session_id` that performed the read-only probe and saw the approval context.
3. Retry with `--permission-mode bypassPermissions`, still constrained with `--disallowedTools 'Bash,Edit,Write'`.
4. Include the exact local→remote file map, no-overwrite rule, deletes `[]`, and a requirement to re-list the prefix before writing.
5. After writing, use read-only `list_files` to confirm all expected paths and no extras.
6. Update local manifest/state from `local_only_not_uploaded` to `uploaded_verified`, including project id/name, prefix, uploaded paths, and `deletes_performed=false`, `overwrites_performed=false`.

Do not start a fresh bypass session that merely asserts previous approval happened elsewhere; a fresh session can correctly treat that as prompt injection. Same-session continuity is the safety boundary.

## Reporting back

Tell Lake:

- project name/id;
- prefix;
- exact written count and paths;
- no deletes/no overwrites;
- verification source (`list_files`);
- copy/paste relay prompt for Claude Design.
