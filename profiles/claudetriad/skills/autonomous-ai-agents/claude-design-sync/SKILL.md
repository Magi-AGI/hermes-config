---
name: claude-design-sync
description: "Upload local artifacts to claude.ai/design via DesignSync."
version: 1.1.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [claude-code, claude-design, designsync, design-sync, artifacts, handoff]
    related_skills: [claude-code, claude-design]
---

# Claude Design Sync

## When to Use

Use this skill when the user provides a `claude.ai/design/p/<uuid>` URL or project ID and expects
files, previews, deck handoffs, or design artifacts to be routed into that Claude Design project
through Claude Code, or when a Design-built artifact must be pulled back and audited.

This covers the shared-project workflow, not a live agent-to-agent chat channel.

## Approval policy (supersedes approval wording in references/)

- If the user asked for the work to go to Claude Design (or the workstream plan they okayed includes the Design upload), that IS approval for an **additive** upload: new non-colliding prefix, `deletes: []`, no overwrites. Do not ask again, and never require an approval phrase, echo-back, or file-count recitation.
- Additive follow-ups inside an okayed upload (a read-first status addendum, a corrected-narration package under a fresh prefix, an idempotent retry of the same file map) are covered by the same go-ahead.
- Ask one plain yes/no only for: overwriting an existing remote path, any delete, uploading into a live deck/asset root, or an upload the user has not asked for at all. State the recommendation and what will and will not change.
- Read-only probes, staging, manifests and scans never need approval.
- Runtime/harness blocks are authoritative: if DesignSync or a consent layer says not to retry, stop and tell the user plainly. Same-session continuity (below) is a Claude Code harness requirement, not an approval ritual.

## Core facts

- Claude Design project sync is a first-party Claude Code capability exposed as the built-in
  **DesignSync** tool, commonly orchestrated by `/design-sync`.
- It is **not** a CLI subcommand, plugin, MCP server, or public REST API. Do not conclude it is
  unavailable because `claude --help`, `claude plugins list`, or `claude mcp list` do not show it.
- The handle in `https://claude.ai/design/p/<uuid>` is a design project ID, not a Claude Code
  session ID.
- DesignSync authorization is separate from normal Claude Code auth and may require `/design-login`
  with `user:design:read` / `user:design:write` scope.
- Some projects are `PROJECT_TYPE_PROJECT` file buckets, not `PROJECT_TYPE_DESIGN_SYSTEM`. File upload
  still works; design-system card/component behavior may not. Regular uploads are review files, not
  design-system component cards.
- DesignSync moves files; it is not a control channel into hosted Claude Design chat. Design's
  review comes back when the user pastes it. The user relaying messages does not replace uploading: upload,
  verify, then give them a prompt naming the prefix.

## Workflow

1. **Confirm context.** Target project ID from the URL; local artifact paths; whether the user wants an
   upload, an overwrite, or only handoff instructions. For a write, state the scope in your progress
   report: project, new prefix, file list, no overwrites, `deletes: []` (see Approval policy).
2. **Probe read-only first.** Through Claude Code: `get_project` the UUID (require the expected
   project name; remembered IDs drift between workstreams), `list_files` the target prefix. Report
   project name/type and whether target paths exist.
3. **Authorize if needed.** Missing design authorization: `/design-login` in an interactive Claude
   Code session; relay the auth URL, feed back the user's code; redo read-only discovery.
4. **Stage a small explicit set.** Copy only the intended files into a local staging directory with
   descriptive names (`preview.html`, `deck-draft.md`, `design-review-prompt.md`, `README.md`),
   generate the manifest last, scan for stale status strings and credentials. Grant out-of-repo
   staging dirs with `--add-dir` (native `C:/...` paths on Windows).
5. **Use a new non-colliding prefix.** `handoff/<topic-version>/` or `previews/<topic-version>/`. If
   a target exists, pick a fresh prefix; overwrite only on the user's yes.
6. **Write narrowly.** Re-list the prefix, `finalize_plan` with exactly the intended writes and
   `deletes: []`, accept the confirmation only when it matches, `write_files` once. Keep the Claude
   Code session DesignSync-only (`--disallowedTools 'Bash,Edit,Write'`).
7. **Verify independently.** Fresh read-only session: exact expected paths present, no extras under
   the prefix (ignore structural directory rows), no writes/deletes during verification. Report
   path-presence verification as such; do not imply byte-level checks DesignSync did not expose.
8. **Relay and clean up.** Give the user a short paste prompt naming the prefix and the review block to
   return. Record project ID, paths, plan ID, verification log. Exit temporary interactive sessions,
   keeping resume handles if a retry may follow.

## Failure handling (full detail in `references/upload-procedure.md`)

- **Never report from the write call alone.** A blocked-looking or max-turns write result is
  ambiguous: list the prefix read-only before saying failed or uploaded. Classify as blocked before
  execution, ambiguous after a write call, or verified uploaded.
- **No `planId` from `finalize_plan`**: no write happened. Classify before retrying. If the result
  shows a permission or consent prompt that print mode could not answer, that is a consent block:
  stop, report the staged path and planned prefix, and ask the user plainly (they can grant it in an
  interactive session). Never change the permission mode to get past it. Only a transport-class
  failure (timeout, max turns, malformed output, no prompt shown) gets one retry in the same
  session with the normal permission mode. Do not loop identical calls.
- **Idempotent retries.** Re-list first: everything present with no extras is
  `already_present_verified`; empty prefix writes exactly the map; anything else stops as
  `blocked_existing_paths`.
- **MIME rejection** (`.patch` inferred as `text/x-patch`): check the failed write was atomic, retry
  the same paths with that file as `text/plain`.
- **Transport keeps failing** (never a consent block): consider one lossless `*_ALL_IN_ONE.md`
  upload, and report that the single file, not the multi-file package, is what went up.
- **Consent or no-retry block:** stop, give the staged path and planned prefix, and wait for the user.

## Package rules that prevent most rework

- Manifest excludes itself from its hash list, so upload the staging directory's file set, not
  `manifest.files`; state counts with names that say what is counted.
- Regenerate the manifest and sha sidecar after any file is added or removed.
- Uploaded files must stay true after upload: no `not_uploaded` style status fields. If one slips
  through, prefer a read-first addendum (additive) over an overwrite.
- For decks: send the complete authoritative source, a `design-constraints.md` ("text locked;
  layout open"), and an unmistakable `01-LATEST_*_USE_THIS.md` when correcting a stale handoff.
  Corrections go under a new prefix; the old prefix stays as history.
- Scan design-facing files for stale open-decision markers (`NEEDS <OWNER> PICK`, `<OWNER>'s call`, in whatever spelling the files use),
  retired copy in active context, raw transcript leakage, and overclaimed consensus before upload.

## Hosted Claude Design review loop

1. Upload and verify a non-colliding `handoff/<topic-version>/` prefix with previews/screenshots
   and a `design-review-prompt.md` (plus `design-constraints.md` for long-running deck/product
   workstreams).
2. Give the user the paste prompt; ask for a `TRIAD_DESIGN_REVIEW` block.
3. Treat the pasted response as an official design-lane review and record it in the triad state.
4. On `approve_with_notes`, separate true visual blockers from carry-forward polish; do not expand a
   scoped branch late for nonblocking notes unless the user asks.
5. After design approval, run any small requested visual verification probes, then package, commit
   or PR with carry-forward notes in the body.
6. When Design builds an artifact, pull it read-only and audit it before calling it ready for the user:
   extract HTML from the tool-result JSON wrapper before hashing, include `data-speaker-notes` in
   scans, audit any standalone bundle separately (256 KiB `get_file` cap). "Ready for manual review"
   is not canonical or investor-send.

### Approval UX pitfall

When you do need to ask (overwrite, delete, or an upload the user never asked for), do not rely only on
the `clarify` picker; some clients hide it, and an empty picker result is no answer. Ask one plain
yes/no in the chat text with your recommendation. Any affirmative reply ("yes", "go", "continue")
is approval.

## User-facing clarification

If the user asks "why can't you connect to Claude Design via Claude Code?", do not say it is
impossible after checking only normal CLI surfaces. Say:

> Claude Code may have the built-in DesignSync tool even though it does not appear in CLI
> help/plugins/MCP. I'll probe DesignSync read-only and, if needed, run `/design-login` for the
> design authorization scope.

## Safety rules

- Never overwrite existing Claude Design project files without the user's yes (see Approval policy).
- Never delete files by default; keep `deletes: []`.
- Avoid uploading into existing live deck roots, screenshots, or asset folders unless the user
  explicitly names them.
- Keep upload sessions to DesignSync work. Launch interactive DesignSync upload sessions from the narrow staging/checkpoint directory, not a repo root that may load `.claude/settings.local.json`; if Claude Code warns that the workspace pre-approves unrelated tools, exit and relaunch from the staging directory. `--disallowedTools 'Bash,Edit,Write'` narrows the tool set but does not by itself prove a DesignSync-only boundary, and it is never a reason to raise the permission mode.
- Do not upload raw transcripts, raw CLI transport logs, credentials, or private local paths.

## References

- `references/upload-procedure.md` — read for any upload: discovery and `/design-login`, project
  identity proof, exact file map, write and verify steps, result classification, no-`planId`
  classification (consent block vs transport failure) with command shapes, single-file fallback, consent blocks, final report.
- `references/package-manifest-hygiene.md` — read when staging a package: build order, credential
  scan, manifest self-exclusion and counts, status fields that stay true, fixing stale metadata
  after upload.
- `references/deck-handoff-packages.md` — read when handing a deck or narration to Design:
  constraints file, package shapes, corrected-narration / transcript-driven / face-structure-only /
  visual-cleanup / addendum patterns, pre-upload scans, relay prompts.
- `references/deck-artifact-audit.md` — read when Design returns a built deck: read-only pull,
  wrapper extraction, speaker-notes-aware scans, main vs standalone bundles, layer parity and
  fork-inheritance leaks, readiness language, export gate.
- `references/visual-evidence-handoffs.md` — read for UI-polish or Unity screenshot review
  bundles: contents, evidence honesty, clean crops, readiness.
