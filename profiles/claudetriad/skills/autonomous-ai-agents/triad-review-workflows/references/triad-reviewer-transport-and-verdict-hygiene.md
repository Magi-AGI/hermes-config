# Triad reviewer transport and verdict hygiene

Consolidated cross-domain reference for keeping reviewer verdicts, transport failures, and
approval gates honest across any triad workstream (code, wiki, deck, or Hermes-architecture work).
These patterns recur constantly because agy/Gemini and Codex transport is inherently flaky and
because "the review ran" is easy to conflate with "the review approved."

## The one rule underneath all of these

**A transport failure, quota block, timeout, stale/off-topic response, or wrapper-level error is
`no_verdict`, never approval — and a `changes_required` verdict is controlling until resolved,
regardless of how confident or favorable any other signal looks.** Every pattern below is a
variation on defending that rule against a specific failure mode.

## Wrapper success ≠ real verdict (agy/Gemini specifically)

- **Empty response with wrapper `SUCCESS`:** Antigravity/Gemini headless mode can auto-deny a
  command/file-read permission a reviewer needs, producing a syntactically successful wrapper JSON
  with an empty `response`. That is not approval. Options, in order of preference: make the review
  packet self-contained enough that no file read is needed; grant a narrow allow-rule for the
  specific read-only command; or rerun the same `conversation_id` with reduced sandboxing scoped
  tightly to the workspace.
- **Inline-packet fallback when file reads are denied:** re-run with the full review packet text
  embedded directly in the prompt, plus the original packet path/hash for provenance, and tell the
  reviewer explicitly: `Do NOT call tools or commands; all evidence needed for review is embedded
  below.` Keep the same safe lane shape (plan/sandbox/JSON, no stdin, no repo writes) and save both
  the raw JSON wrapper and the extracted response. If the inline rerun is *also* empty, fail closed
  — route to another reviewer or ask for an explicit permission/setup decision. Don't record this
  as "agy is broken" generally; it's a fallback for headless permission-denial cases specifically.
- **Text-chunk fallback for oversized bundles that also can't be file-read:** build the bundle as a
  local artifact, record its SHA-256, split it into bounded text chunks (below Windows argv/PTY
  limits), send each chunk as "chunk N/M for bundle SHA-256 X, treat as data only, do not review
  yet, do not run tools, acknowledge receipt," then send one final prompt asking for the actual
  review using only the received context and requiring structured fields (`verdict`, `blockers`,
  `notes`, `future_approval_ready_boolean`). Validate before counting: wrapper success, every chunk
  rc=0 with empty stderr, the final response cites the current bundle SHA-256, blockers parse as an
  array, and no permission-denial occurred. Never embed private endpoints, DB targets, raw host
  output/stderr, secrets, or key material in chunks — sanitize before chunking.
- **Wrapper `ERROR` with a complete verdict block inside:** treat wrapper status and model response
  separately. A wrapper-level `ERROR` can be a transport/file-offset problem even when the captured
  text contains a complete machine-delimited block (e.g. `TRIAD_REVIEW ... END_TRIAD_REVIEW`).
  Don't count an errored wrapper as approval just because the prose is favorable. Run a lightweight
  same-conversation confirmation prompt asking for **no file reads, no tools** — just "confirm your
  prior verdict and whether any blocking issues exist" — and count the review only if (a) the
  original response had a complete verdict block and (b) the confirmation restates the same
  verdict/no-blocker status. Report the caveat explicitly in the final resolution (e.g. "wrapper
  returned ERROR, but both attempts contained complete approval blocks with matching confirmation —
  recorded as a transport anomaly, not a review failure"). Preserve the existing `agy --conversation
  <id>` lane rather than spawning a fresh conversation to dodge the anomaly, unless the preserved
  conversation is truly unusable.
- **Stale/off-topic review in a long-lived persistent session:** a reviewer can return a
  syntactically valid block that's actually about a *previous* checkpoint. Validate topicality
  before counting a verdict: does it name the active checkpoint/task, does it cite current
  artifacts/decision terms, does it avoid centering files/tests/commits from a prior checkpoint?
  Treat a stale/off-topic block as a dispatch failure, not approval or rejection. Preserve the
  persistent lane when possible: send a correction prompt into the same session that explicitly
  says the previous output was invalid/stale, names the stale topic, restates the active packet/
  scope, and re-requests the strict verdict schema. If a CLI emits a complete review + turn-
  completed event but the wrapper process stays alive, harvest and validate the review, then kill
  only the wrapper — that's transport cleanup, not a verdict failure. Never relay raw card bodies
  or private prose in a correction prompt; use names, counts, hashes, and sanitized metrics.

## Large-packet and CLI-argument transport (Codex specifically)

- **Windows argv length limits:** do not pass a large self-contained review packet as a single
  `codex exec` argv prompt on Windows — it can fail with `The command line is too long.` A short
  "just read this file path" prompt can also fail differently: Codex may return a meta response
  asking for the diff instead of actually reviewing the file. Preferred transport is stdin:
  ```bash
  CP='C:/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>/checkpoints'
  codex exec \
    -s read-only \
    --json \
    -o "$CP/<checkpoint>-codex-review.md" \
    - < "$CP/<checkpoint>-codex-review-prompt.md" \
    > "$CP/<checkpoint>-codex-review-events.jsonl" 2>&1
  ```
  Use `-` so Codex reads the full prompt from stdin, then verify the output file actually contains
  the requested verdict block rather than a "send me the diff" meta-response. For `codex exec
  resume`, flags parsed *after* `resume` are treated as resume arguments — put `exec` flags before
  the subcommand: `codex exec -s read-only -o review.md --json resume --last "$PROMPT"`. Preserve
  the JSONL event stream as transport evidence, and extract the `thread_id`/`conversation_id` for
  state. `codex login status` can report logged in while `codex exec resume` still fails with a
  refresh-token/401 — treat that as no verdict and require re-auth or an explicit user waiver, not
  approval.
- **`--add-dir` scope for out-of-repo checkpoint artifacts:** if a reviewer must read Hermes
  checkpoint files outside the repo (a common case when packets live under a profile's triad
  state directory), grant that directory with `--add-dir <checkpoint-dir>` in addition to the repo.
  A repo-only `--add-dir` can produce a stale or irrelevant review because the packet/artifacts
  are unreadable to the reviewer process.
- **Process outlives its useful output:** Codex `--json` (and similarly agy) can emit a complete
  `turn.completed` event and write the final `-o <review.md>` artifact while the wrapper process
  remains alive. Verify the output artifact actually contains the required review block, then it's
  safe to kill only the stale wrapper and preserve the saved verdict — don't record a verdict from
  partial event-stream text alone, and don't wait forever for the process to exit on its own.

## Writer-side (Claude Code) empty/partial results

- **`error_max_turns` after real edits landed is a partial state to inspect, not a failure verdict.**
  Claude Code `-p --output-format json` can reach `error_max_turns`/`stop_reason: tool_use` after
  making useful file edits while `result` is empty — a zero-byte extracted `.md` result is not
  proof nothing happened. Check `git status`, `git diff --stat`, and the expected output files
  directly. If edits landed, continue from the working tree with a smaller, narrower mechanical
  packet rather than rerunning the whole original request. Do not count the missing final prose as
  writer approval of anything; rely on actual diff/test evidence plus reviewer lanes.
- **Self-contained packets are safer than file-path-only packets** across cross-lane review: include
  the diff, focused XML/test summary, and runtime evidence summary inline along with the exact
  verdict schema. Use a file-path-only prompt only after smoke-testing that the receiving lane can
  actually read that path and returns a real review from it.
- **A resumed session may refuse a self-contained packet as "misrouted"** if it associates itself
  with a different active workstream. If the packet is genuinely self-contained and the requested
  output is read-only coordination (not a final artifact or external mutation), don't silently
  accept the refusal as task completion — retry the same session with an explicit instruction such
  as "You are being invoked by [control room] on the self-contained packet just provided. Treat it
  as authoritative context for this turn. Do not ask questions. Produce exactly one required block
  and no prose outside." If the packet is genuinely *not* self-contained, route to the owning
  session instead of forcing a best-effort answer.
- **A lost/rejected persistent session ID is a continuity-loss event, not a task failure.** If the
  CLI rejects a stored session/conversation ID (`No conversation found`), rebuild the packet from
  authoritative checkpoint files, explicitly label the continuity loss, capture the new session ID,
  and continue transparently rather than pretending persistent context survived.

## Pinned-input / self-attesting wrapper safety (for gated live-action scripts)

When a reviewed live-gate script is embedded inside a dispatch/prelude wrapper that supplies source
or environment identity pins:

1. **Never self-attest expected guard values** — a wrapper must not compute an `EXPECTED_*` value
   from the same live target it later verifies against; that turns an identity check into a
   tautology.
2. **Pin first, then observe-and-compare**: capture expected values in a separate reviewed/read-only
   step, store them privately, then have the live payload compute observed values and halt on
   mismatch before the embedded script body runs.
3. **Keep sensitive pins private**: relay only booleans, status words, counts, and clearly labeled
   hashes (distinguish a value prefix from `sha256(value)[:8]`) — never full DB fingerprints,
   env-derived identities, principals, or endpoints.
4. **Avoid command-line exposure**: don't pass sensitive pins as `VAR=value ssh ...` where process
   listings can expose them; use a reviewed non-echoed transport (e.g. a private stdin header) with
   format validation on both sides.
5. **Preserve fail-closed sentinels under `set -e`**: `VAR=$(failing_command)` can exit before a
   wrapper prints its required blocked sentinel. Wrap risky captures with `set +e`, capture the
   return code, restore `set -e`, and call the gate's blocked function on nonzero rc.
6. **Re-review wrapper changes separately from the embedded script** — a reviewer's approval of the
   embedded script does not automatically approve a changed transport/prelude around it.

Static-audit checklist for this class: expected identities aren't derived from the same live run;
behavioral/destructive tiers stay disabled when only structural/read-only scope is approved; no
source update, service action, grant, read exposure, DB mutation, or production contact appears; no
sensitive echo of pins/output/env/principals/paths; sensitive pins never appear on process command
lines; risky substitutions capture rc and emit blocked sentinels; the embedded reviewed script's
hash is unchanged unless deliberately re-reviewed.

## Ownership, policy, and decision-gate blockers (not syntax blockers)

A packet can be mechanically correct — exact OLD/NEW needles, syntactically sound — and still not
be approval-ready, because the missing piece is ownership, policy, or sequencing:

- Another agent/process owns the card/file class being edited; a parallel migration could later
  overwrite/supersede the edit; the edit changes a reader-facing policy outcome (e.g. broken link →
  permission wall); the packet omits post-write verification criteria even though the needle is
  exact; the author inferred causality from a timestamp/referer/cache-index artifact without enough
  evidence.
- **Do not ask the user for write approval when this is the blocker type.** A `changes_required`
  verdict on ownership/policy grounds blocks approval even when reviewers agree the needle itself is
  mechanically sound. Relay the full blocker text back to the authoring agent and ask it to accept/
  reject each blocker explicitly and name what evidence or owner decision is missing. Convert
  policy/ownership blockers into an explicit decision gate — the next gate may be a user/owner
  question, not another review round. Keep the draft non-executable until ownership, editorial
  destination, and verification criteria are settled.
- If a parallel workflow owns a class of targets (e.g. another workflow owns `+AI` → `+proposal`
  migrations), presume it owns current instances of that class by default unless it explicitly
  disclaims them; prefer handing an owner an exact OLD/NEW-needle packet over editing directly when
  a full-replacement migration could silently drop the owner's local edits. If new evidence changes
  the theory of a resolution (e.g. discovering a broad metadata recompute instead of a targeted
  touch), route that new evidence through reviewers again before opening any write gate. Don't infer
  targeted ownership from a shared timestamp alone — an exact-second `updated_at` can represent a
  metadata/index recompute across hundreds of unrelated records.
- Owner-handoff packet shape: target names/IDs/types and why they fall in the owner's class; exact
  OLD/NEW needles (not whole bodies); explicit "mechanically verified but not approved" framing; the
  specific collision concern (e.g. full-replacement from a stale snapshot); direct questions (are
  these targets in your population, do you want the needles as a handoff, did your tooling already
  touch related metadata/index rows); and editorial caveats that make the destination unratified.

## Dirty-WIP delta proof vs "forbidden files untouched"

When a gate runs on a branch with substantial pre-existing dirty WIP and strict path exclusions
(e.g. "do not touch config.rb/server tools"), a post-gate `git status --short -- forbidden/path`
that shows those files dirty is **not** by itself a violation — but it also doesn't prove
compliance. The reliable claim is a delta claim:

1. Before any edits, capture branch/HEAD, `git diff --cached --name-status`, full `git status
   --short`, target-file snapshots/hashes, and a relevant pre-edit diff for already-dirty files.
2. During/after, compute the pre/post status-line delta. If an excluded file was dirty both before
   and after, report it as pre-existing WIP, not a gate delta. If the only added status line is an
   authorized new file, say exactly that.
3. Report as: "The repo still has pre-existing dirty WIP in `config.rb` and `server/tools/**` —
   those files are not globally clean. The gate claim is narrower: they have no Gate N delta
   relative to the pre-edit status/snapshots." Never phrase it as "forbidden files are clean/
   untouched" — that's misleading when they were already dirty.
4. If a reviewer asks for a post-review comment/doc correction, treat that as a new final delta:
   make the smallest possible edit, rerun the affected unit/lint/diff-check subset, re-route the
   final delta to reviewers (at least the one that blocked), and never deliver a closeout while any
   reviewer still shows `changes_required`. When correcting an overbroad comment/invariant, search
   the local neighborhood and helper-level docs for the same phrase — a constant-level comment fix
   can leave a helper-level overclaim behind.

## Post-compaction reviewer-gate recovery

When an active exact-approval/review gate crosses a context-compression boundary:

1. Reload governing skills that survived compaction pruning before continuing; then re-check each
   pending task against current artifacts (evidence reports exist, statuses are green, reviewer
   outputs present/absent as expected, no newer user instruction reversed scope) rather than from
   memory.
2. Reviewer closure is not write approval. A packet can be `approve`/`approve_with_notes` from both
   reviewers and still be non-executable — the user-facing gate must preserve the exact
   owner-approval phrase and clearly state nothing runs unless the user sends it. Machine-check the
   exact approval text before relaying; if a drafting agent shortens or paraphrases the future
   approval phrase, reject it and ask for a corrected gate (hashes and reviewed packets can be
   invalidated by wording drift).
3. Any packet change after review — even a "clarification-only" revision — needs a fresh focused
   closure review before asking for apply approval.
4. Checklist: relevant skills reloaded after compaction; current todos reconciled against artifacts
   and the latest user message; evidence/validation status read from artifacts, not assumed; reviewer
   verdicts parsed for explicit "no blocking issues"; any changed packet has a new hash and fresh
   closure; the user-facing gate includes the exact approval phrase verbatim; the gate states that
   reviewer closure is not approval and no writes have run.

## Source-of-truth rename / preflight-dependency sweep

When a checkpoint establishes a new canonical module/file/source or removes a previously required
artifact: code and docs can be internally consistent while operational launchers still fail before
the new code path ever runs, because side-effecting scripts often carry static preflight lists
(`required_files=(...)`, dependency guards, CI/deploy checks, training-launch checks) that still
reference the retired name.

1. Identify the exact old and new tokens (e.g. old `"card_database.py"`, new
   `"generate_card_database.py"`).
2. Search beyond language imports: shell scripts/launchers, CI/deploy workflow files, docs/
   checklists, test fixtures/static assertions, and runtime preflight/dependency lists
   (`required_files`, `REQUIRED_*`, health checks).
3. Distinguish intentional historical/test mentions (a regression test asserting the old token is
   *absent*, a changelog mentioning it as history) from actionable dependencies (a launcher preflight
   that still requires the old token — that blocks readiness).
4. For side-effecting scripts, prefer a no-run static regression over executing the launcher: read
   the script text, assert the retired quoted token is absent from dependency/preflight
   requirements, assert the new canonical token is present — don't start training/deploy/live/
   network processes just to verify a static list.
5. Update package include/exclude lists after fixing stale preflights (include the fixed script +
   the new regression test; keep unrelated local settings, runtime DB/model artifacts, and external
   checkpoint artifacts excluded).
6. Never claim "no stale references remain" from an import-only search — scope token searches by
   role: executable/preflight references are blockers, historical changelog/test strings may be
   expected evidence.

## Destructive live-deploy review gate (`git reset --hard` class)

When reviewing or drafting a live-server deploy runbook that runs a destructive tree rewrite (e.g.
`git reset --hard <target>`) against a worktree that may have tracked local WIP, untracked
live-only files, or *ignored* live-only files (`.env*`, bundle/vendor dirs, runtime dirs, generated
assets, secrets):

- `git reset --hard TARGET` can overwrite files that are currently untracked or ignored on the live
  host, whenever `TARGET` tracks that path. `git status --porcelain -uall` alone is not enough:
  `-uall` expands untracked directories (needed for the untracked closed-set check) but excludes
  ignored files entirely — a plan that only protects untracked paths can miss `.env.production`,
  `.bundle/config`, `vendor/bundle`, `log/`, `tmp/`, generated assets, etc.
- Model clobber risk with the set of paths that flip from untracked-at-`LIVE` to tracked-at-`TARGET`:
  ```bash
  NEW_TARGET_TRACKED=$(comm -13 \
    <(git ls-tree -r --name-only "$LIVE"   | sort) \
    <(git ls-tree -r --name-only "$TARGET" | sort))
  ```
  Paths tracked at `LIVE` are ordinary source paths already governed by the tracked-dirt guard.
  Paths not tracked at `LIVE` but tracked at `TARGET` are exactly the paths that can convert
  live-only untracked/ignored material into tracked content. Checking raw `TARGET` paths under
  protected roots directly can false-HALT on files tracked at both commits (e.g. `tmp/.keep`).
  Use boundary-safe root matching to avoid prefix false positives (a protected root `log` should
  not match `logger/foo.rb`):
  ```bash
  under_root() {
    printf '%s\n' "$NEW_TARGET_TRACKED" \
      | awk -v r="$1" 'BEGIN{n=length(r)} NF && ($0==r || substr($0,1,n+1)==r"/")'
  }
  ```
- A robust destructive-reset guard has three layers, each an exact-match/empty-set check against a
  literal allowlist (HALT and route a decision packet on any unexpected member, never relax live):
  (1) untracked closed set — `(live untracked paths) ∩ NEW_TARGET_TRACKED` must equal the allowlist
  exactly; (2) ignored roots — for every live ignored root, `under_root(root)` minus the allowlist
  must be empty; (3) explicit protected roots (`.env.production`, JWT PEMs, service scripts,
  `.bundle`, `vendor`, generated public assets, `log`, `tmp`, etc.) — same empty-minus-allowlist
  check.
- Separate an **advisory precheck** from the **authoritative execution guard**: if the live server
  doesn't yet have the target commit, a server-side dry run requires `git fetch`, which writes
  `.git` metadata and is therefore not read-only. Do the advisory computation off-server (live side
  collects only read-only metadata — `git status --porcelain -uall`, `git status --porcelain
  --ignored`, `git rev-parse HEAD`, hostname; target side uses a trusted local clean worktree that
  already has the target commit), then rerun the authoritative guard on the server immediately
  after the approved fetch and immediately before `reset --hard`. If a fetch is required on the
  live server, name it explicitly inside the mutating-approval gate text — don't call it read-only.
- Don't overclaim database immutability from `schema_migrations_count == <baseline>` — that proves
  no migration was applied, not that zero database writes occurred (web boot/background workers can
  write incidentally: job locks, session/cache rows, app bookkeeping). Use precise wording: "no
  intentional DB writes and no migrations," "schema migration count proves no migration applied,"
  "strict zero DB writes requires a separate writer-control/read-only-DB/audit gate."
- If a live-only file becomes tracked at `TARGET` but was absent from `LIVE`, rolling back via
  `git reset --hard LIVE` deletes it. Mark restoring it from backup as a **mandatory** rollback step
  if old live behavior needs it.
