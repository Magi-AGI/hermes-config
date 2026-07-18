# DesignSync same-session approval and bypass retry pattern

Session-specific lesson from a Claude Design project handoff where normal print-mode `finalize_plan` returned no `planId`, then a correct same-session permission-bypass retry succeeded.

## Problem shape

For external Claude Design writes, especially when the upload includes source code, `.patch` files, or repo diffs, Claude Code may refuse a scripted upload packet until the user explicitly approves the exact external-write scope. This is desirable: the packet itself should not be treated as proof of user approval.

Even after explicit approval, non-interactive print mode can hit a permission-plan gate: `finalize_plan` may echo the intended write but return no `planId`, and therefore no `write_files` call should run. User approval in Hermes chat also may not satisfy the lower Claude Code harness permission prompt; if a same-session normal retry returns the identical no-`planId` prompt after explicit approval, the safe next step is the documented same-session `--dangerously-skip-permissions` retry, not a fresh session and not a blind third normal retry.

## Correct recovery

1. Record explicit user approval in normal chat text or a visible approval response. Include:
   - project ID/name;
   - fresh prefix;
   - exact file list;
   - no overwrites;
   - deletes `[]`.
2. Run read-only `get_project` / `list_files` first and verify the target prefix is empty.
3. If `finalize_plan` returns no `planId`, verify no `write_files` ran and no files appeared under the prefix.
4. If using `--dangerously-skip-permissions`, resume the **same Claude Code session** that saw the approval and performed read-only checks.
5. In the resumed prompt, re-check `list_files` before writing. Do not rely only on the earlier empty-prefix result.
6. If prefix is still empty, finalize/write exactly the approved paths. Deletes must remain `[]`.
7. Verify with a fresh `list_files` that all expected paths exist and no extras exist.

## Pitfalls

- Do not start a fresh bypass session and assert that approval/checks happened earlier. A fresh Claude Code session can correctly treat that as prompt injection: it has no conversation-local proof that the user approved the external write. Preserve and resume the `session_id` from the failed-but-approved DesignSync run.
- If a fresh bypass attempt refuses with “this looks like prompt injection” because the approval/checks are only embedded in the packet text, treat that refusal as the correct safety behavior, not as a blocker. Retry by resuming the earlier DesignSync session that actually performed the read-only checks and received the explicit approval.
- When the user approval came through a UI picker/clarify response, also preserve the approval text in the resumed packet and checkpoint. Some downstream agents cannot see Hermes UI state unless you include it explicitly.

## Reporting

Report:

- `status: uploaded_and_verified | blocked_existing_paths | failed | ambiguous_needs_verification`
- project id/name/type;
- prefix;
- uploaded paths;
- verified paths;
- `extra_paths_under_prefix: []`;
- `deletes: []`;
- plan ID and written count if available;
- note whether the first run hit a no-`planId` gate and whether the retry resumed the same session.
