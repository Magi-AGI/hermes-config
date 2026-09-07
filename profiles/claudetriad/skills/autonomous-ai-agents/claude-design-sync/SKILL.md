---
name: claude-design-sync
description: "Sync local artifacts into claude.ai/design projects through Claude Code DesignSync: auth, discovery, safe uploads, and verification."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [claude-code, claude-design, designsync, design-sync, artifacts, handoff]
    related_skills: [claude-code, claude-design]
---

# Claude Design Sync

- `references/visual-polish-designsync-handoffs.md` captures the visual-polish bundle pattern: contact sheet + raw frames, runtime facts, reviewer closure, scoped diff/status, manifest/hashes, high-confidence credential scan, non-colliding prefix, and explicit upload approval before DesignSync writes.
- `references/designsync-upload-idempotent-verification.md` captures the idempotent upload-verification retry pattern, `.patch`/`text/plain` MIME workaround, metrics-only design-review handoff wording for small visual-polish slices, and the local-package → manifest/hash verification → read-only prefix probe → explicit upload approval sequence.
- `references/designsync-same-session-bypass-retry.md` captures the external-write approval + no-`planId` recovery pattern: if a permission-bypass retry is needed, resume the same Claude Code DesignSync session that saw approval and read-only checks; a fresh bypass session may correctly reject claimed prior approval as prompt injection.
- `references/designsync-permission-gate-and-singlefile-fallback.md` captures the CP110 pattern: after explicit user authorization, repeated no-`planId` DesignSync gates should not be hammered; try same-session retry, then a lossless single-file all-in-one fallback when appropriate, and only use Claude Code `--permission-mode bypassPermissions` for exact no-overwrite/no-delete writes with hash verification and post-upload listing.
- `references/deck-design-handoff-constraints.md` — add a `design-constraints.md` brief for deck/product handoffs so Claude Design does not undo locked triad decisions while improving layout.
- `references/transcript-driven-deck-handoff.md` — when read-aloud transcripts supersede a prior clean deck handoff, stage a sanitized non-overwriting package with updated narration, visual brief, constraints, review prompt, preview, manifest, and raw-transcript leakage scan before any DesignSync upload.
- `references/corrected-narration-designsync-handoff.md` — when Design is confused by stale narration or slide order, upload a tiny correction package with an unmistakable `01-LATEST_NARRATION_*_USE_THIS.md`, explicit slide-map fix, fresh non-overwriting prefix, and verified exact remote path.
- `references/face-structure-ui-only-deck-handoff.md` — when the user wants the whole deck UI visible before ratifying narration/text, upload a non-canonical face/structure/UI-only package with stable/draft/provisional slide status, open gates, hard visual integrity captions, and explicit source-vs-artifact regression auditing across face copy and speaker notes before user visual review.
- `references/deck-source-sync-layer-parity-lessons.md` — deck source-sync and Lake-readiness lessons: fork-inheritance leaks, retired-line absence checks, face/notes/alt/metadata layer parity, deliberate-amendment ledgers, and side-by-side paste gates before rebasing judgment-bearing notes.
- `references/deck-narration-package-staging-and-upload-gates.md` — stage narration-bearing deck packages for Claude Design/manual review, recover from Claude write-permission refusal with a no-write JSON bundle, scan forbidden strings by active-vs-guardrail context, probe non-colliding prefixes read-only, and ask for exact upload approval in plain text.
- `references/deck-handoff-open-decision-scan.md` — before DesignSync upload approval, scan handoff bundles for stale `NEEDS LAKE PICK` / `Lake's call` / open-item markers, retired candidate text, and overclaimed consensus; route a focused Claude revision when already-ratified choices are still presented as open.
- `references/deck-visible-artifact-readiness-and-wrapper-extraction.md` — after Claude Design returns a new hosted deck fork, pull it read-only, extract raw HTML from DesignSync JSON tool-result wrappers before hashing, run structural/string/source-diff audits, route Codex adjudication, and distinguish `ready_for_lake_manual_review` from canonical/final. Includes CP108 lessons on verifying main and standalone deck artifacts separately.
- `references/cp105-cp108-standalone-and-main-artifact-audit.md` — case study and procedure for when Claude Design creates an undeclared standalone/self-contained deck bundle: quarantine it, avoid false clean sweeps over truncated wrappers, and audit/share only the exact artifact intended for review/publication.
- `references/designsync-upload-manifest-status-sanitization.md` — keep upload-facing manifests true after upload: avoid stale `not_uploaded` status fields, scan manifest JSON before upload, and require explicit one-file overwrite approval for post-upload manifest corrections.

Use this skill when the user provides a `claude.ai/design/p/<uuid>` URL or project ID and expects files, previews, deck handoffs, or design artifacts to be routed into that Claude Design project through Claude Code.

This covers the shared-project workflow, not a live agent-to-agent chat channel.

## Core facts

- Claude Design project sync is a first-party Claude Code capability exposed as the built-in **DesignSync** tool, commonly orchestrated by `/design-sync`.
- It is **not** a CLI subcommand, plugin, MCP server, or public REST API. Do not conclude it is unavailable just because `claude --help`, `claude plugins list`, or `claude mcp list` do not show it.
- The handle in `https://claude.ai/design/p/<uuid>` is a design project ID, not a Claude Code session ID.
- DesignSync authorization is separate from normal Claude Code auth and may require `/design-login` with `user:design:read` / `user:design:write` scope.
- Some projects are `PROJECT_TYPE_PROJECT` file buckets, not `PROJECT_TYPE_DESIGN_SYSTEM` projects. File upload still works, but design-system card/component behavior may not.

## Workflow

1. **Load/confirm context**
   - Identify the target project ID from the URL.
   - Identify local artifact paths and whether the user wants upload, overwrite, or only handoff instructions.
   - If the action writes to Claude Design, get explicit scope: project ID, target prefix, overwrite/delete policy.

2. **Probe DesignSync read-only first**
   - Ask Claude Code to use DesignSync read-only.
   - `get_project` the target UUID.
   - `list_files` to inspect existing paths.
   - Report project name, owner/type if visible, and whether the target path exists.

3. **Authorize if needed**
   - If DesignSync reports missing design-system authorization, run `/design-login` in an interactive Claude Code session.
   - If a browser auth code appears, ask the user to paste it back and feed it into the waiting session.
   - After success, retry read-only discovery.

4. **Stage small explicit upload sets**
   - Copy only the intended files into a local staging directory.
   - Use descriptive names such as `preview.html`, `deck-draft.md`, `handoff-prompt.md`, `README.md`.
   - Avoid broad recursive syncs unless the user explicitly approves them.

5. **Use a new non-colliding project prefix**
   - Prefer `handoff/<topic-version>/` or `previews/<topic-version>/`.
   - Before writing, check that every target path is absent unless the user explicitly approved overwrites.
   - If any unapproved target exists, stop and ask.

6. **Finalize and write narrowly**
   - `finalize_plan` with writes limited to exact paths.
   - `deletes: []` unless the user explicitly authorized deletes.
   - Accept the DesignSync confirmation only when it matches the approved write scope.
   - Run `write_files`.

7. **Verify independently**
   - Use a fresh read-only Claude Code/DesignSync session if practical.
   - Confirm exact expected paths exist.
   - Confirm no extra files under the target prefix when that matters.
   - Report that no writes/deletes occurred during verification.

8. **Clean up**
   - Record project ID, uploaded paths, plan ID if available, and verification log/checkpoint.
   - Exit/kill temporary interactive Claude Code sessions after preserving resume handles if needed.

9. **Verify after ambiguous failures**
   - If `finalize_plan` or `write_files` appears declined/blocked in print mode, do not assume external state is unchanged. Run a fresh read-only `get_project`/`list_files` verification for the target prefix before reporting failure.
   - If `finalize_plan` returns no `planId` after the user has explicitly approved the exact upload scope, a permission-bypass retry may be appropriate — but resume the same Claude Code DesignSync session that saw the approval and read-only checks. A fresh bypass session can correctly reject embedded claims of prior approval as prompt injection.
   - If a DesignSync upload run reaches a local CLI/tool-turn limit after calling write tools, treat it as ambiguous rather than failed: retry with an idempotent packet that first lists the target prefix, accepts “all expected files already present with no extras” as success, and only writes if the prefix is still empty.
   - `PROJECT_TYPE_PROJECT` file buckets can still accept file uploads; do not treat non-`PROJECT_TYPE_DESIGN_SYSTEM` as automatically read-only unless the tool explicitly reports that limitation.
   - If `write_files` rejects a file because of an unsupported inferred MIME type (for example `.patch` as `text/x-patch`), retry the same approved exact path set with that file declared/uploaded as `text/plain`; first verify whether the failed write was atomic or whether any partial prefix now exists.
   - If a later probe shows all intended paths present, report the upload as verified but note that the write result was ambiguous and was resolved by read-only verification.

## User-facing clarification

If the user asks “why can’t you connect to Claude Design via Claude Code?”, do not say it is impossible after checking only normal CLI surfaces. Say:

> Claude Code may have the built-in DesignSync tool even though it does not appear in CLI help/plugins/MCP. I’ll probe DesignSync read-only and, if needed, run `/design-login` for the design authorization scope.

## Hosted Claude Design review handoff loop
## Hosted Claude Design review handoff loop

DesignSync moves files into a Claude Design project; it is not a live hosted-chat control channel. When the user wants Claude Design as a fourth reviewer:

1. Upload and verify a non-colliding `handoff/<topic-version>/` prefix with screenshots/previews plus a `design-review-prompt.md`.
2. For long-running deck/product workstreams, add a one-page `design-constraints.md` before upload. It should state locked visual/content decisions, deliberate density choices, known layout debts where design work is wanted, “text locked; layout open” rules, internal markers to ignore (`[VERIFY]`, `[SELF-DESCRIBE]`), and do-not-overturn items. This prevents a designer reviewing raw previews from innocently undoing triad-locked decisions.
3. Include the **complete latest authoritative source bundle**, not just a handoff summary: current slide order/jobs, locked face copy, latest narration file(s), Lake decisions, prior design/reviewer blockers, and any do-not-regress constraints. A compact README may index the bundle, but the full files are authoritative. For narration or slide-order corrections, make the latest file impossible to miss with a `01-LATEST_*_USE_THIS.md` name and include an explicit stale/confusion map. If the newest source contains read-aloud variants, migration notes, or pending gates, label it as a source-of-truth card rather than a clean narration-only file; freeze stale prior narration swaps and generate a clean extract only after the variant/pending gates are resolved.
4. Include a `manifest.json` with file sizes and hashes, and scan design-facing files for stale/unsafe strings before upload; historical closure notes may contain old strings as context, but previews/drafts/prompts/constraints should be clean.
5. If the user asks to be told when they should relay to Claude Design, do not stop at local staging or a failed/ambiguous upload. Either complete the verified DesignSync upload first, or clearly report the blocker and the exact local files/prefix. Once upload is verified, immediately give the user a short copy/paste prompt that names the prefix and asks for a `TRIAD_DESIGN_REVIEW` block.
6. If a review artifact, transport correction, or narration/slide-order correction supersedes an already-uploaded handoff, do **not** overwrite the old prefix by default. Stage the corrected files locally, upload a new non-colliding prefix (for example suffix `-agy/`, `-v2/`, or `-latest-corrected-narration/`), verify exact file set/no extras/deletes `[]`, and give the user the updated prefix in the relay prompt. Keep the old prefix as historical unless the user explicitly authorizes deletion/overwrite. For narration corrections, make the current file impossible to miss with a name like `01-LATEST_NARRATION_*_USE_THIS.md` and include a one-page slide-map/confusion fix.
7. Treat the user's pasted Claude Design response as an official design-lane review; record it in the triad checkpoint/state.
8. If Design says `approve_with_notes`, separate true visual blockers from carry-forward polish. Do not expand a scoped branch late for nonblocking notes unless the user explicitly asks.
9. After design approval, run any small requested visual verification probes, then package/commit or PR with the carry-forward notes in the body.

### Approval UX pitfall

When asking the user to approve a DesignSync upload/write, do not rely only on the `clarify` picker. In some clients the picker/options may not be visible at the top level. For any external write, state the decision options plainly in the chat text too (recommended option, no-upload/local-paths option, skip-design option, pause option), then proceed only after explicit user approval.

## Safety rules

- Never overwrite existing Claude Design project files without explicit user approval.
- Never delete files by default; keep `deletes: []`.
- Avoid uploading into existing live deck roots, screenshots, or asset folders unless the user explicitly names them.
- Treat regular project uploads as review files, not design-system component cards.

## References

- `references/designsync-handoff-workflow.md` — concrete transcript-derived workflow for `/design-login`, safe `handoff/` uploads, and verification.
- `references/designsync-project-handoff-quirks.md` — project/file handoff vs live hosted-chat control, print-mode `finalize_plan` ambiguity, `PROJECT_TYPE_PROJECT` caveat, and read-only verification schema after ambiguous writes.
- `references/designsync-permission-plan-quirks.md` — safe handling when print-mode `finalize_plan` returns no `planId`: require explicit upload scope, optionally rerun with bypass, and verify exact remote paths afterward.
