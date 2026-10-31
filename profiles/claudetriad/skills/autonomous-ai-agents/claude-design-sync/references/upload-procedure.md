# DesignSync upload procedure

The full mechanics for getting a staged local package into a `claude.ai/design/p/<uuid>` project
through Claude Code's built-in DesignSync tool, verifying it, and recovering from the gates and
ambiguous results that recur. Approval follows SKILL.md "Approval policy"; nothing here adds an
approval step.

## 1. Discover and authorize

- DesignSync is a built-in Claude Code tool (often orchestrated by `/design-sync`). It does not
  show in `claude --help`, `claude plugins list`, or `claude mcp list`; checking only those gives
  a false "unavailable".
- Read-only probe in print mode:

  ```bash
  claude -p "Check whether DesignSync is available. If so, list_projects and get_project <uuid> read-only; do not write." --output-format json --max-turns 5
  ```

- Missing design authorization: start interactive Claude Code and run `/design-login` (scopes
  `user:design:read` / `user:design:write`). It may print an OAuth URL and wait at
  `Paste code here if prompted >`; give the user the URL, feed their code back, submit with a carriage
  return. Success text: `Design-system access authorized. /design-sync can now reach your
  claude.ai/design projects.` Then redo read-only discovery.
- `PROJECT_TYPE_PROJECT` (plain file bucket) accepts uploads; only design-system card/component
  behavior is missing. Do not treat it as read-only unless the tool says so.
- DesignSync is file/project sync, not a live chat bridge into hosted Claude Design. The loop is:
  upload, the user pastes a prompt into Design, Design's reply is pasted back and recorded. The user
  relaying messages and a DesignSync upload are complementary: still upload and verify, then give
  them a short prompt naming the prefix. Offer a zip/manual relay only when probing or auth truly
  failed, and say so.

## 2. Prove the destination

- `get_project` the ID and require the expected project name. Remembered IDs drift across
  workstreams, and checkpoint numbers collide (two unrelated `CP071`s), so an absent prefix in the
  wrong project is still the wrong destination. Where possible, require a known earlier handoff
  prefix from the same workstream to be present with its expected count.
- `list_files` the target prefix. Use a fresh non-colliding prefix (`handoff/<topic-version>/`,
  `previews/<topic-version>/`, a `-v2/` or `-latest-corrected-narration/` suffix for
  corrections). Never write into live deck roots, screenshots, or asset folders unless the user named
  them.

## 3. Stage and fix the exact file map

- Copy only the intended files into a local staging directory; no broad recursive sync.
- Decide the exact remote count before writing: are `manifest.json` / `manifest.sha256.txt`
  included, helper scripts excluded, duplicate-looking artifacts intentional? Build the upload list
  from the staging directory, not from `manifest.json.files` (see `package-manifest-hygiene.md`).
- Staging outside the repo (Hermes profile/checkpoint dirs): grant every such directory to Claude
  Code with `--add-dir`, using native Windows slash paths (`C:/Users/<user>/...`), not `/c/...`. A chat
  approval does not let Claude Code read arbitrary external paths.
- State the scope in the progress report: project name/ID, prefix, file count and list,
  `deletes: []`, no overwrites.

## 4. Write narrowly

1. Re-list the prefix immediately before writing; abort if any target exists (unless every
   expected file is already present with no extras, which is `already_present_verified`).
2. `finalize_plan` with writes limited to the exact paths and `deletes: []`. Accept the
   confirmation only if its write list matches the intended map.
3. `write_files` once.
4. Keep the upload session DesignSync-only: `--disallowedTools 'Bash,Edit,Write'` so it cannot edit,
   stage, commit, push, or delete anything locally.

## 5. Verify independently

- Fresh read-only session (plan/write/delete tools disallowed) running `get_project` and
  `list_files`:

  ```bash
  claude -p "Use DesignSync read-only. Verify project <uuid> contains <paths>. Do not write/delete anything." --output-format json --max-turns 5
  ```

- Count file rows only. Listings include structural directory nodes for the prefix and
  subdirectories; exclude them from counts and mention them so a count mismatch is explainable.
- "Uploaded and verified" means path presence unless contents were read back; do not imply remote
  byte/hash verification DesignSync did not expose.
- If the fresh verifier fails for quota/model reasons after the upload session already did exact
  pre/post listings, record the verifier as `no_verdict`, not a reversal; say "uploaded and
  verified from the upload session; separate verifier was quota-blocked".
- Result schema:

  ```text
  DESIGNSYNC_VERIFY
  status: verified | missing | inaccessible | unavailable | blocked
  project_id / project_name / project_type
  target_prefix
  expected_count / present_count
  missing_paths: []
  extra_paths_under_prefix: []
  writes_performed: false
  deletes_performed: false
  notes: []
  END_DESIGNSYNC_VERIFY
  ```

- After verification, give the user the copy/paste Design prompt naming the prefix and the review
  block to return. If they asked to be told when to relay, do not stop at local staging or an
  ambiguous result: finish the verified upload or report the blocker with the local path.
- Exit or kill temporary interactive Claude Code sessions once done; keep resume handles if a retry
  may be needed.

## 6. Classify every non-clean result before reporting

Three states, never collapsed: **blocked before execution** (no attempt ran), **ambiguous after a
write call** (verify read-only before saying anything), **verified uploaded** (exact paths listed).

- A Claude Code CLI exit of success is not an upload verdict. Parse the JSON result; `blocked_permission`,
  `written_count: 0`, or no `planId` means no upload until a readback proves otherwise.
- `finalize_plan` declined/blocked in print mode, or a run that hit max turns after calling write
  tools, is ambiguous: list the prefix before reporting. All expected paths present and no extras
  means verified present, with a note that the write result was ambiguous.
- Partial prefix or unexpected extras: stop as `blocked_existing_paths`; a repair plan that
  overwrites or deletes needs the user's yes.
- `write_files` rejecting a file for an inferred MIME type (`.patch` as `text/x-patch`): check
  whether the failed write was atomic, then retry the same path set with that file as `text/plain`.
  Do not rename it or change its content.
- Idempotent retry packet: re-list first; all present and no extras returns
  `already_present_verified`; empty prefix uploads exactly the map; anything else stops.

## 7. No-`planId` result: classify before anything else

Print-mode `finalize_plan` can echo the intended writes (or a confirmation prompt) and return no
`planId`, so `write_files` correctly cannot run. A missing `planId` alone does not say why, so
classify it first.

1. Confirm nothing wrote (no `write_files`, prefix still empty).
2. Read the result and the event log:
   - **Consent block**: a permission or confirmation prompt that print mode could not answer, a
     refusal, or a runtime "not consented / do not retry" block. The user's go-ahead in Hermes chat does
     not answer that lower prompt, and nothing may route around it (D4): do not change the
     permission mode, start a session that asserts approval, split the upload, or switch to a
     single-file upload. Stop, record the staged path, planned prefix and session id, and ask the user
     plainly. They can approve the prompt themselves in an interactive Claude Code session, or tell you
     how to proceed.
   - **Transport-class failure**: timeout, max turns, malformed or empty JSON, a tool error, with
     no permission prompt shown. Retry once in the **same** session (the one that ran the read-only
     probe) with the normal permission mode, the same tool restrictions and `--add-dir` grants;
     the packet re-lists the prefix before writing.
   - **Unclear**: treat it as a consent block.
3. If a retry returns a real `planId`, check the write list matches and `deletes: []`, then
   `write_files` once, then verify.

A fresh session that merely asserts approval happened elsewhere may correctly reject that as prompt
injection; that refusal is right. Do not loop `finalize_plan` after it has returned no `planId`
twice.

If a resumed session inherits a restricted tool state and will not read the packet, rerun with the
same safe tool set restored (`--tools default` plus `--disallowedTools 'Bash,Edit,Write'`) in the
normal permission mode; never widen scope or permissions.

```bash
# First attempt, packet and bundle outside the repo
claude -p --output-format json --max-turns 12 \
  --disallowedTools 'Bash,Edit,Write' \
  --add-dir '<checkpoints dir>' '<bundle dir>' \
  -- "Read and execute: <upload-packet.md>"

# Same-session retry after a TRANSPORT-class no-planId result (never after a consent block)
claude -p --output-format json --max-turns 14 \
  --disallowedTools 'Bash,Edit,Write' \
  --resume '<same-session-id>' \
  --add-dir '<checkpoints dir>' '<bundle dir>' \
  -- "Proceed with the exact DesignSync upload scope verified in this session and okayed by the user. Re-list the prefix before writing; if empty, write exactly the mapped files, deletes [], no overwrites; then verify."
```

Recovery packet skeleton:

```text
Retry after a transport-class failure (no permission prompt was shown) left finalize_plan with no planId.
The user's go-ahead (quote): <their message>
Scope: <N> files to <project> under <prefix>/; deletes []; no overwrites
Safety: DesignSync only; no shell; no local edits; no deletes or overwrites.
Re-list prefix first. All expected present, no extras -> already_present_verified.
Empty -> upload exactly the <N> files. Unexpected paths -> blocked_existing_paths.
After write, list again and verify the exact expected set.
```

Reporting: if the retry got a real `planId`, say the earlier transport failure was followed by a
verified same-session upload. If the user approved the tool permission prompt themselves, call it
permission granted.

### When transport keeps failing

If the same-session retry still returns no `planId` with no permission prompt, stop repeating
identical calls. Never use this fallback after a consent block. When urgency justifies it and the package can be merged losslessly, write one `*_ALL_IN_ONE.md` with the complete
bundle in ordered sections, scan it for the content most likely to be lost in the merge, and upload
that single file under the same empty prefix. Record that the single file is the authoritative
remote handoff and the multi-file variant was not uploaded. If the user instead relays content by hand,
say the Design artifact was produced from relayed content, not a verified upload.

## 8. Runtime consent blocks

If a consent layer or tool says the user has not consented or not to retry this turn, stop (D4).
Do not retry, split, or switch commands to reach the same write. Tell the user plainly:

```text
Upload did not complete. The local package is staged at <path>. Planned prefix: <prefix>.
Nothing was verified as uploaded. Say if you want another attempt.
```

A later message from the user can start a new attempt, scoped to the project, prefix, file set,
no-overwrite policy and `deletes: []` of that request. Any Design paste prompt given before the
upload is visible starts with: "First, confirm you can see <prefix>. If not, stop and tell me what
is missing."

Record the durable lesson (state classification, verification discipline), not the transient
blocker ("DesignSync is broken").

## 9. Final report

Project name/ID/type, prefix, exact uploaded paths and count, plan ID and written count if known,
missing/extras, `deletes: []`, overwrites none, whether the first attempt hit a no-`planId` gate and
whether recovery reused the same session, multi-file vs single-file fallback, verification method
(read-only `list_files`, no writes during verification), any stale-manifest caveat, and the paste
prompt for Design. Uploading a handoff is not artifact readiness; a later Design-built artifact is
pulled and audited separately (`deck-artifact-audit.md`).
