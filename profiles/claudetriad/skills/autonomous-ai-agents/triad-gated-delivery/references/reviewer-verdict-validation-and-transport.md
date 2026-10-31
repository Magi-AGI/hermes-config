# Validating reviewer verdicts, and CLI transport gotchas

Use this whenever Codex and Gemini/agy are acting as persistent reviewers in a triad and you need to decide whether their output actually counts as a verdict before presenting the next step to the user.

## A verdict only counts if it matches the current artifact

Never count a verdict from its label alone (`approve`, `approve_with_notes`, exit code 0, JSON `status: SUCCESS`). Before treating a reviewer's output as closure, check all of:

- the topic/subject matches exactly what you're currently asking about, not an earlier checkpoint or bundle;
- any hash/manifest the reviewer cites (`reviewed_bundle_sha256`, `reviewed_artifact_hashes`, etc.) matches the current artifact bytes;
- the verdict is one of the expected values, and an approving verdict has zero listed blockers;
- for Codex, the JSONL stream contains the agent's message and a final `turn.completed` event for *this* run, and stderr is empty or explicitly classified.

If a script, wrapper, packet, audit-log path, or hash changed after a reviewer approved it, the prior verdict doesn't cover the change: have the reviewer re-check the delta (a narrow confirm-review of the changed excerpt and final hash). A full re-route from scratch isn't required for a small change.

**If the lead agent patches a packet after reviewers already commented on it**, closure has to bind to the *final* bytes, not the first-reviewed hash. If the patch is purely additive (it only incorporates the reviewers' own notes), a narrow confirm-review is enough — final hash, the changed excerpt, and the resolution rationale — rather than a full re-review from scratch.

## No output, or a tool-denied run, is not approval

A reviewer CLI that exits with success-looking metadata but an empty response, or that hits a permission denial (e.g. "no output produced — a tool required the command permission ... auto-denied"), has produced **no verdict**. Don't infer approval from token usage or the absence of an explicit blocker. Rerun with a permitted shape (read-only/plan mode, an inline packet, or an explicitly approved permission mode) instead.

If a reviewer genuinely can't read the files it needs (sandbox/permission/timeout), a fallback inline review — packet facts embedded directly in the prompt with file/tool use forbidden — can substitute, but only if you label it in the final report as an "inline fallback" rather than a full artifact-read pass, and only if the inline packet includes the current hash, scope, exclusions, and any other reviewers' current state.

## Stale verdicts and how to recover

A reviewer can return a syntactically valid, even approving, verdict block that's actually left over from an earlier topic or bundle. Don't count it. Retry in the *same* persistent thread (not a fresh session) with a prompt that names the specific stale values that made the prior answer invalid and pins the current facts inline or by exact path. This preserves the reviewer's context while forcing it to re-anchor on the current artifact.

If you have two reviewer lanes running (e.g. a slow file-reading attempt and a faster inline fallback) and the fallback already produced a usable verdict, kill the stale/obsolete lane rather than letting a late, superseded output re-enter the conversation as if it were current.

## Parsing verdicts out of reviewer output

Reviewer prompts often include a template showing the expected verdict-block schema, and reviewer output can contain the substring you're searching for inside a closing marker (e.g. `TRIAD_REVIEW` appearing inside `END_TRIAD_REVIEW`, or inside the schema example itself). Anchor extraction to a line start (e.g. a pattern like `^TRIAD_REVIEW\b`) and require an actual `^verdict:` line nearby — don't do a bare substring search. If your parser comes back empty but the visible output plainly has a verdict, fix the parser and re-extract before concluding there's no verdict.

For agy/Gemini, parse the JSON response's actual `response` field, not stale transcript prose. For Codex, pick the current-topic result and validate the session id/prompt where possible.

## CLI transport gotchas

- **Codex flag order.** Put top-level options before the `resume` subcommand:
  ```bash
  codex exec -s read-only --json -C /path/to/repo --add-dir /path/to/context -o /path/to/result.md \
    resume <session-id> "Review the packet and return the requested verdict."
  ```
  Putting `-s`/`-C` after `resume` can fail with `unexpected argument` because the subcommand parses a smaller option set.
- **Codex wrapper lingering.** When running Codex in a background PTY, the result file can be written before the wrapper process exits, and the wrapper can linger after the JSONL stream already emitted `turn.completed` (often because child MCP/TTY subprocesses are still alive). If the result is valid, save it and kill only the wrapper — don't wait indefinitely for the process to exit on its own.
- **agy/Gemini `--print` swallowing the next argument.** A shape like `agy --print --conversation "$CONV" ... "$PROMPT"` can cause agy to treat `--conversation` as the prompt and ignore the real one. Use `--print="$PROMPT"` (attached) instead, and prefer `--output-format json` over `--json`. If the response is empty or missing the expected verdict block, treat it as a transport failure — no verdict — and retry the same packet; don't smooth it over as an approval.
- **Large packets on Windows.** Very large review packets can hit Windows argv-length limits when embedded directly on the command line. Prefer stdin for Claude Code (`claude --print < prompt.md`); for Codex, point at a packet file (and if the file is outside the reviewer's readable sandbox, retry with a compact embedded packet rather than counting a failed read as a review); for agy, the same compact self-contained no-tool prompt approach works if file reads are denied.
- Treat any of these transport failures — launcher errors, empty response fields, missing verdict blocks — as no verdict, not as approval, and retry only the affected reviewer lane rather than re-running the whole triad.

## Static/mechanical checks worth running before routing a packet to reviewers

- Every path referenced in the packet actually exists — a stale audit-log timestamp or dangling hash makes a packet unreviewable and wastes reviewer effort on traceability instead of substance.
- No secrets/ARNs/public IPs/JWTs/private keys/account IDs/endpoints appear in a packet meant to be shared.
- Any future-step approval language in a readiness packet is clearly marked as not-yet-authorized, so a reviewer or future reader can't mistake it for a live instruction.
- No executable/mutating command blocks are present in what's meant to be a read-only readiness packet.

## Multi-step verification wrappers

A shell wrapper that runs several steps and then prints a metadata summary can exit `0` even if an earlier step (tests, lint) actually failed. Have the wrapper record a per-step return code to a file and parse those — don't trust the wrapper's own final exit code as the verdict.

A `claude --print` run that hits a max-turns limit can still have done real, usable work (commits, staged diffs). Inspect `git log`, status, and staged/unstaged diff directly before deciding whether to retry, continue narrowly, or report the run as blocked — don't assume a nonzero/"reached max turns" result means nothing happened, and don't reset/stash/clean to "recover" unless that's separately approved.
