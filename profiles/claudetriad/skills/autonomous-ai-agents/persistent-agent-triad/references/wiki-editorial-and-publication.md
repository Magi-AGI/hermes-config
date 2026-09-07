# Wiki Editorial and Publication

Scope: consolidated lessons for Claude-led wiki editorial, publication, verification, redaction, and session-hygiene work on Magi Archive / Hyperon Wiki (Decko-based wikis) via the persistent agent triad.

## A. Claude-led relay/publish workflow

- **Claude is the author of record in relay mode.** When the user asks for Claude-led operation, Hermes should pass the task to Claude Code and relay Claude-authored user-facing text verbatim. Hermes should avoid substantive reasoning/prose except for mechanical transport/status/error notices required by the runtime.
- **Give Claude a narrow publish packet** for any side-effecting wiki write. Must name: exact local staging file paths; exact remote staging directory; allowed commands and forbidden scopes; card names that may be touched; cleanup rule after success; required final report fields. Do not route publication through Gemini/Codex unless the user explicitly changes their read-only reviewer role.
- Packet skeleton:
```text
You are Claude Code acting as publisher/orchestrator. Hermes is only relaying.
User explicitly authorized the following side effects.

Goal: publish <cards> to Magi Archive using these exact local files: ...
Remote: ssh -T magi-archive, app ~/magi-archive, staging /tmp/<dir>.
Allowed: recreate staging dir, scp listed files, run Decko runner, cleanup after success.
Forbidden: repo edits, commits, any rm outside staging, any cards except listed names.
Final report: success/failure, exact runner output, cleanup status, verification, blockers.
```
- **Do not treat Claude Code `error_max_turns` as success or failure by itself.** Inspect or verify the external artifact (MCP readback, remote staging, `updated_at` timestamps, expected headings/markers) before deciding whether to resume Claude with a narrower continuation or accept the result.
- **Hermes verification remains useful in relay mode.** After Claude reports publication, Hermes can perform read-only verification (MCP `search_cards`/`get_card`, or non-destructive SSH `test`) and report only mechanical evidence, not re-summarize the work.
- **Follow-up pattern for addenda:** when the user provides dictated/pasted verbal review after publication, preserve the existing card structure and add a clearly marked addendum section/subcard (e.g. `Lake — GM Verbal Review Addendum`); publish via the same Claude-led runner flow, then verify live cards read back.

## B. Decko runner environment & execution pitfalls

- A bare `ssh -T magi-archive 'cd ~/magi-archive && RAILS_ENV=production ~/.rbenv/shims/bundle exec decko runner ...'` can fail because the SSH shell does not inherit the production DB env that systemd normally provides — this can look like a local Postgres/socket failure even though production actually uses RDS.
- Fix: load the app's production env file before invoking the runner.
  - App directory: `~/magi-archive`
  - Env file used by the service: `~/magi-archive/.env.production`
  - Bundle path: `~/.rbenv/shims/bundle`
```bash
ssh -T magi-archive 'cd ~/magi-archive && set -a && . ./.env.production && set +a && RAILS_ENV=production ~/.rbenv/shims/bundle exec decko runner /tmp/<stage>/make_cards.rb'
```
  - If `.env.production` could be shell-expanded unsafely, have Claude load it safely per-line rather than echoing secrets; never print env values.
- **Claude Code continuation mechanics:** if `claude -p --resume <session-id> '<prompt>'` fails with `No deferred tool marker found`, pipe a small continuation packet through stdin instead:
```bash
cat continue.md | claude -p --resume <session-id> --output-format json --max-turns 10 --allowedTools 'Read,Bash'
```
  If Claude hit permission denials on file edits during the first pass, include `Edit` in `--allowedTools` on the continuation — otherwise Claude may spin on a simple staged-file patch.
- If Claude exits `error_max_turns`, mechanically inspect before assuming publication succeeded: whether staged files were created locally; whether remote staging exists; whether target cards' `updated_at` changed; whether expected headings/markers appear live. Then resume the same session with a narrow finish packet (exact current state, exact remaining files, exact target cards, allowed tools) rather than redoing the whole audit.

## C. Verification: three surfaces, byte hashing, cache expiry

Treat these as three distinct evidence surfaces for every participant-facing write — MCP/raw success alone is not enough:
1. **Raw/DB body** via MCP or Decko runner readback.
2. **Rendered card content** via MCP `rendered=true` when available.
3. **Anonymous public HTTPS route**, no cookies/auth.

- Runner scripts should re-fetch each card after write and print type + stored byte count + OK/EMPTY, or a row-count comparison. For multi-card updates, prefer a byte-for-byte staged-vs-stored check (`BYTES_MATCH`) per changed card.
- Verify from outside Claude with MCP: `search_cards` for the exact card family plus targeted `find_in_card`/`get_card` checks for the root and changed child cards — check both structural markers (headings/sections) and at least one high-risk content point.
- If an update intentionally leaves a sibling card unchanged, verify its `updated_at` stayed old while changed cards got fresh timestamps — this catches accidental broad writes.
- Clean remote staging only after runner success, then verify `test ! -e /tmp/<stage>`.
- **Hash the exact live body, not the intended text.** Bodies written via heredoc/runner paths may include a trailing newline even when the packet's visible text does not. If a guard fails after a prior runner write, recompute the old hash from the fresh live body before rerunning — don't force writes.
- **Expire touched cards after runner/DB edits.** Runner writes can update stored content while anonymous public pages still serve stale rendered content. After a write, do a card-scoped expire, then re-check anonymous public HTML — this is cache/content refresh, not a reason to broaden into admin/deploy actions.

## D. Anonymous/public route verification pattern

Use when a wiki/card route must work for public participants, especially since authenticated MCP/API reads can see cards that anonymous HTTPS cannot (a card can read fine over MCP while returning 403 over public HTTPS — never conflate authenticated read access with participant reachability).

Procedure:
1. Treat authenticated MCP/API reads as context only, not public-access proof.
2. Verify each routed card with a plain HTTPS client: no cookie jar, explicit empty `Cookie:` header when possible, no auth headers, a synthetic user-agent identifying the verification lane, full GET (not just HEAD) so rendered content can be inspected.
3. Confirm per page: HTTP 200; final URL did not redirect to a login/permission page; rendered page contains expected card-specific text (not just a shell); the app's own anonymous signal if exposed (Decko exposes `decko.signed_in=false`); rendered size/bytes and UTC timestamp recorded.
4. Check article/body outbound links, not just landing URLs: extract links from the main content/article region to avoid sidebar/nav noise; verify internal wiki links anonymously and sequentially (this is link verification, not a load test); verify external links with anonymous GET; flag forbidden-domain links for hard-scope routes even if they 200.
5. Distinguish failure classes: 401/403 permission/login; 404 missing/uncreated target; 422/render/application error; transport/DNS/TLS failure; malformed URL from bad prose/HTML.
6. Recheck suspicious HEAD failures with GET before reporting (some sites handle HEAD differently); if GET also fails, report the GET confirmation.
7. Write the verification artifact locally only unless explicitly authorized to mutate the wiki.
8. Keep checks bounded to the named route and its article links, sequential and low-volume — a broad full-site crawl can become an accidental load test.
9. A direct routed card can PASS while its expanded TOC/body links to a 403/404/422 target — the route verdict should stay FIX-NEEDED until outbound article links are safe. Event-root candidates may be named in local plans before they exist; mark them pending/fix-needed rather than assuming a live route.

Report shape: exact URL, status, final URL if redirected, bytes/rendered size, UTC timestamp, rendered OK yes/no with expected snippet, signed-out/anonymous signal observed, PASS/FAIL/FIX-NEEDED per card, outbound-link failures with source page(s), route-level verdict, explicit no-cookies/no-auth/no-MCP-public-proof/no-wiki-mutation statements.

## E. Markdown/autolink rendering pitfalls (Decko)

- Angle-bracket links like `<https://wiki.magi-agi.org/new/Sign_up> and` can render as a bad href that absorbs the following word (`Sign_upand`). Indented/code URLs can get syntax-highlighted/autolinked incorrectly, producing visible artifacts like `cp.magi-agi.org` when the intended URL was `mcp.magi-agi.org`. Markdown links and inline HTML anchors followed directly by text/punctuation can absorb the next word or punctuation mark (`mcp.magi-agi.org.`, `wiki.magi-agi.org/.`).
- Robust pattern for external URLs on public Decko cards — keep the anchor on its own paragraph/line with **nothing immediately after it** (no period, dash, word, or parenthetical):
```markdown
Use this sign-up page:

<a href="https://wiki.magi-agi.org/new/Sign_up">Magi Archive sign-up page</a>

Continue with the next sentence in a separate paragraph.
```
```markdown
In Claude web, add a new connector using this URL:

<a href="https://mcp.magi-agi.org">https://mcp.magi-agi.org</a>

Accept the OAuth defaults...
```
- **Parse hrefs, don't substring-match hosts** when scanning HTML for bad links — a naive substring check for `cp.magi-agi.org` will false-positive inside `mcp.magi-agi.org`. Use `urllib.parse.urlparse` for host comparisons; keep literal token checks only for known absorption artifacts (`Sign_upto`, `mcp.magi-agi.org.`, `wiki.magi-agi.org/.`).
- Suggested checklist per route: status 200 on each companion/source route; old shell text absent; rendered-error/Traceback/Exception tokens absent; known bad tokens absent (`metta-lang.devcovering`, `Known_Limitations`, `Known-Limitations`, `Sign_upto`, `mcp.magi-agi.org.`, `wiki.magi-agi.org/.`); expected exact hrefs present when relevant.
- **Demo rehearsal honesty:** distinguish source-card documented warnings from locally reproduced failures. A card may document that state inside `let` may not persist unless wrapped in `superpose`/`collapse`, but a minimal local smoke test not reproducing the loss doesn't mean the caveat is false — frame it as "the card documents the gotcha and the safer pattern," not "this runtime deterministically fails here."

## F. Public-content redaction guardrails for transcript/log cards

When staging public wiki cards from local recovery/transcription artifacts, separate private provenance from public prose. Do **not** publish: local/server filesystem paths (`C:/`, `E:/`, `AppData`, `/home/...`); database filenames (`bot.sqlite`); backend/app directory names; local helper script or prompt filenames. Rephrase backend evidence at a high level, e.g. "Discord recording backend session row and per-speaker tracks recovered by session ID; server filesystem paths intentionally omitted."

Harden staged-payload validators and publishers with a **hard forbidden-marker list**: operational paths plus secret-bearing forms (`Bearer `, `Authorization:`, `Set-Cookie`, `access_token`, `refresh_token`, `PRIVATE KEY`, etc.). Treat generic words like "token", "secret", "password" as **soft hits** — inspect exact context before redacting, since they may be ordinary table talk, in-fiction keys, or third-party (e.g. Foundry) tokens rather than real credentials.

Before any real publish after a reviewer-blocked payload: regenerate the staged payload from the patched builder, rerun the local validator, grep the staged JSON for hard markers, rerun `DRY_RUN=1`, then publish.

## G. Name-audit pattern for transcript-derived content

1. Audit names against canonical/authoritative reference cards first; use transcript/Whisper text only as secondary evidence.
2. Correct obvious transcription drift in the body, but keep old/incorrect spellings only inside an explicit "Name audit" / "offline normalizations" section.
3. Do not silently resolve ambiguous transcript artifacts — flag them for confirmation (e.g. is this a distinct character or a phonetic split of another name; did a speaker intentionally diverge from prior canon).
4. Keep human/GM verbal addenda clearly marked as assessment rather than transcript inference, then thread consequences into the relevant tracking cards.

## H. Wiki closeout / target-identity audit

Do not relay Claude's final closeout prose just because implementation and independent verification are green — run a narrow evidence audit on the *report itself* first.

In Decko/compound-card trees, the same visible label can refer to different identities: a full compound target/card path that holds content or receives referers; an empty part-name card sharing the short label; or a sibling proposal/`+AI` child intentionally out of scope. Claude's prose can compress these into a phrase like "canonical `<label>` (`<part-card-id>`)" — if verifier evidence says the referer count actually belongs to the full compound name while the part card is empty/untouched, that phrasing is an evidence overclaim.

Correction procedure:
1. Compare every target/card identity in the prose against verifier evidence (full name, card ID, sha, latest act, role: changed target / relationship target / bystander / proposal child).
2. If a full compound target is collapsed into an empty part-card ID/name, don't silently edit Claude's wording — send Claude a tiny correction packet naming the exact overclaim and the verified facts.
3. Ask Claude for a revised closeout and save it as a superseding checkpoint artifact.
4. Relay only after the revision no longer overclaims, has no secret-like assignments, and preserves local/production and graph-mutation scope boundaries.

Good closeout language template:
```text
The verified relationship count is for the full compound path `<full card path>`. Part card `<short label>` / `<id>` remained an untouched empty bystander and is not the canonical content target. Any referer consolidation is a separate graph-change packet and requires fresh approval.
```

## I. Exact-edit packet workflow (wiki card edits reviewed by a triad)

Core loop for wiki exact-edit packets:
1. Ask Claude for exact old/new strings against saved live raw card bodies.
2. Parse the packet into machine-checkable JSON when possible.
3. Locally preflight old-string uniqueness before reviewer dispatch.
4. Send reviewers the parsed JSON plus scan evidence, not only Claude's prose.
5. Apply only after reviewers approve and the live dry-run still passes.

Splitting broad requests: when a single exact-edit request spans multiple surfaces (e.g. a root structural reorder + tags/rendering + a guidelines doc), it can time out or produce an unwieldy packet. Split by surface instead of retrying the same broad prompt (e.g. root structural rewrite only / tag + small formal edits / guidelines only), then recombine the parsed edits into one review packet if independent and clean on preflight.

Parser pitfall: Claude checkpoint text may include reviewer-question entries (e.g. `RQ-B1-1`) that look like edit-list items. Parse only the `edits:` block and restrict accepted IDs to the expected edit-family prefix. Verify every parsed edit has card name, card ID, old_string, and new_string before preflight.

Reviewer fix workflow when a reviewer returns `changes_required` for wording but is otherwise ready-after-fixes:
1. Apply the requested wording fixes to the parsed JSON edit file, not the live wiki.
2. Re-run saved/live old-string preflight — old_strings should stay unchanged unless the reviewer requested an old_string change.
3. Run a dry-run projecting post-checks before any write.
4. Record the reviewer fix in checkpoint logs/state so the final applied packet differs traceably from the first draft.

Verdict handling: do not average reviewer verdicts. If one reviewer approves and another requests concrete `changes_required` items, treat those items as blockers, fix them, and proceed only after the corrected packet passes preflight/dry-run again.

## J. Triad session recovery & CLI invocation reference

**Persistent-session recovery is not a review verdict.** If a stored reviewer session ID fails, treat it as dispatch recovery, not as a finding.

- Historical Gemini CLI era: `gemini --resume <uuid>` could return "Invalid session identifier" even when other sessions existed; recovery was `gemini --list-sessions` from both the repo workdir and the triad/state workspace. This transport is dead — replaced by Antigravity (`agy`).
- **Current Gemini lane is Antigravity (`agy`), keyed on `conversation_id` not `session_id`.** There is **no list-sessions equivalent** in agy. Resume with `agy --conversation <conversation_id>` using the ID from a prior run's JSON output. If the ID is lost/rejected, run a fresh fully-embedded-packet review and record the loss — do not claim persistent-conversation continuity.
- **Pass agy packets by absolute file path, never stdin** — piping a packet into agy's stdin causes `status: ERROR` / "timeout waiting for response". Referencing the packet path in the prompt also avoids Windows command-line length limits.
```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p "Read this review packet file and output only TRIAD_REVIEW: $PWD/checkpoints/reviewer_packet.md" \
  --mode plan \
  --sandbox \
  --output-format json \
  --print-timeout 120s \
  > logs/gemini_review.json \
  2> logs/gemini_review.stderr.txt
```
  Use `--mode plan --sandbox` for read-only review behavior. Unset `GOOGLE_API_KEY`, `GEMINI_API_KEY`, `GOOGLE_GENAI_API_KEY` so the lane stays on subscription/OAuth allowances rather than metered API keys. Save the JSON, extract the fenced `TRIAD_REVIEW` block to Markdown, and record `conversation_id` in state. Grant needed directories with `--add-dir` when running from outside the repo.
- **Codex CLI** rejects a working directory as untrusted/not-a-git-repo when run from a non-repo path (e.g. a triad state directory). Prefer running from the actual repo workdir; when the packet/output must live in a state directory, use absolute `/c/...` paths and add `--skip-git-repo-check`.
```bash
STATE='/c/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>'
PACKET="$STATE/checkpoints/<packet>.md"
OUT="$STATE/logs/<codex-review>.result.md"
THREAD='<codex-thread-id>'
codex exec --skip-git-repo-check --sandbox read-only --json -o "$OUT" resume "$THREAD" - < "$PACKET"
```
  Codex `exec` can also read a fresh prompt from stdin with `-`, writing the final answer via `-o` and JSON events to a separate stream:
```bash
codex exec -s read-only --json \
  -C /e/GitHub/Magi-AGI/hyperon-wiki \
  -o logs/codex_review.result.md \
  - < checkpoints/reviewer_packet.md \
  > logs/codex_review.stdout.jsonl \
  2> logs/codex_review.stderr.txt
```
  The JSONL stream may contain a `thread.started` event with a durable `thread_id` — extract and record it in `state.json` for later `resume`.
- Read-only inventory/review invocation used for a Gate-0-style pass:
```bash
codex exec --sandbox read-only --cd <repo-or-plan-root> --skip-git-repo-check --json -o <review.md> - > <events.jsonl> 2> <stderr>
```
- **Claude Code**: a `--max-turns 1` run can return `error_max_turns` while still creating the requested session. Resume and ask for completion:
```bash
claude -p "$(cat packet.md)" \
  --output-format json \
  --max-turns 1 \
  --session-id <uuid> \
  --name triad-<slug>-claude \
  --allowedTools Read

claude -p 'Continue the checkpoint and finish with the requested block only.' \
  --resume <uuid> \
  --output-format json \
  --max-turns 4 \
  --allowedTools Read
```
  Save both raw JSON and extracted `.result.md` under `logs/`.
- **Windows subprocess caveat:** from Python on Windows, `shutil.which('agy')`/`shutil.which('codex')` may resolve to `.CMD` shims; raw `subprocess.run([...])` can fail with `FileNotFoundError` or command-line-length errors. Prefer shell patterns run from the Hermes terminal, or invoke through `cmd.exe /c` for short commands. For agy specifically, pass the packet by file path rather than growing the argument string (the stdin half of older "shell/stdin" advice does not apply to agy).
- Missing Gemini/agy quota output (empty review) is `no_verdict`, not approval — preserve the conversation ID, route Codex's notes to Claude, and have Claude produce the resolution/return packet.

## K. Gate-0 / broad read-only wiki cleanup inventory pattern

Trigger: a broad "general cleanup", "Gate 0 inventory", "rubric/worklist" request that is explicitly read-only discovery/local planning (no live wiki writes) across a wiki that mixes public, private/GM, business, admin, and structured-data material.

Required posture:
1. Treat unknown visibility as private until proven otherwise.
2. Do not mutate live cards, tags, types, assets, routes, admin settings, or production systems.
3. Do not apply public-wiki editorial rules blindly to a mixed-visibility archive — use family-specific rubrics.
4. If cleanup overlaps an active publication lane, record observations only and route edits back to that lane.
5. Keep local planning artifacts under the requested plan directory; don't create durable wiki cleanup cards until approved.
6. Use concrete visibility states instead of vague "public-ish" language: `anonymous-reachable`, `intentionally-public`, `authenticated/internal`, `GM/private/spoiler`, `operator/admin`, `archive/retention`, `unclassified-private`.

Discovery sequence:
1. Read the handoff/local plan first; record non-goals/write gates.
2. Start with topology, not prose polish: `get_types(limit=500)`; `run_query(limit=1, query={type: ...})` per major type to capture totals; `list_children(depth=1..2)` for required top-level surfaces, recording true total vs returned count.
3. Resolve tags carefully: `get_tags(limit=500)`; `get_tags(card_name=...)` on representative current/legacy structured cards; searches for tag-like names/content and pointer/trait patterns; relationship/children samples when high-level tags look empty. Never conclude the conceptual tag model is absent from `get_tags` alone.
4. Sample by family: root/landing card, typical child, recent card, large/render-heavy card if stats indicate unusual size, and a problematic card from detection signals.
5. Use rendered reads and anonymous HTTPS only for small public-ish samples; keep route checks bounded so they don't become load tests.
6. Run detection-only searches for generated titles/HTML artifacts, `Unknown User`, TODO/TBD/DRAFT, confirmation markers, RawData/transcripts, render errors, malformed links, missing children, duplicate summaries, and route-prone patterns.

Recommended local artifact set: `gate0-inventory.md` (narrative), `gate0-inventory.json` (machine-readable counts/samples/risks), `cleanup-rubric.md` (family-specific rubric), `worklist.md` (priority-ranked candidates with severity/visibility-risk/write-gates/evidence), `pilot-recommendations.md` (3-5 small pilots), `next-handoffs.md` (follow-on lanes with scope/non-goals/review gates), `cleanup-track-return.md` (final return packet). Validate JSON parseability and key counts; if file-discovery tools disagree with direct path reads, verify with a second local mechanism rather than treating it as a durable tool failure.

Post-Gate-0 adversarial review: write a `review-packets/gate0-adversarial-review-packet.md` with absolute paths to all artifacts and strict read-only constraints; ask reviewers to check scope/privacy/active-lane-overlap/rubric-sufficiency/pilot-ordering/severity correctness/evidence needs; dispatch to persistent Codex and agy lanes preserving thread/conversation IDs. Treat `approve_with_notes` as usable only after notes are folded in; treat `changes_required`/`blocked` as a stop.

Reviewer-learned gates worth carrying forward (from one such pass): keep nav/home-overlap areas observation-only unless explicitly delegated; a "Weekly Work Summaries" ledger (dates/author/provenance/`Unknown User`/duplicates) is a good first low-risk pilot; exclude sensitive families (business plan, campaign/GM, admin/privileged, archive/IP) from "low-risk" batches unless separately gated; classify privacy/spoiler/player/GM/raw status before touching campaign navigation; split public capability docs from operator runbooks and route privileged review through an admin-only channel; treat structured/tag/media data as schema/integrity work, not prose cleanup — no retype/delete/tag-mutation without exact proof; use "write_possible_later" instead of implying writes are inevitable.

Every later exact-edit lane derived from such an inventory needs: a fresh raw read, exact old-string uniqueness proof, a backup/readback plan, rendered verification for public-ish pages, a small batch size (10-25 edits by default), reviewer closure for broad/high-risk batches, and explicit user approval. Retype/deletion/tag-mutation stay flag-only until separately approved; deletion defaults to trash-not-purge. For visibility-sensitive cards, anonymous-route status proves only route *behavior*, not intended publication status or safe disclosure.

Final return shape: an explicit status block with summary, artifacts, counts, priority pilots, write gates, decisions needed, risks, and non-goals observed — restate decision options in plain chat text in case UI choice widgets are invisible to the recipient.

## L. Load-harness / production-gating lessons

For read-only load-harness validation tracks where production execution is explicitly gated:
1. Treat Dev harness validation and production capacity testing as separate gates — Dev proves test mechanics, not production capacity.
2. **Encode the production gate in the harness itself, not only in prose.** A safe harness should refuse `--target prod` unless explicit owner approval/window text is supplied; verify the refusal path writes no output.
3. Preserve local artifacts even if a print-mode agent hangs/must be killed. If on-disk harness/results/docs exist but no final JSON returns, don't rerun broad load — send a narrow continuation to read the artifacts and produce a checkpoint only.
4. If a first run exposes harness bugs, keep the superseded dataset for audit (mark `do not quote`), produce a corrected primary dataset, and state exactly which metrics are valid.
5. In load-result reports, separate status classes: served 2xx, throttled 429, hard errors (5xx/network/timeouts), unexpected 4xx — don't let fast 401/429 responses flatter latency percentiles for real work.
6. Persist raw evidence (per-request samples / JSONL/CSV traces), not just summary JSON, so reviewers can recompute percentiles.
7. If authenticated MCP/tool calls are in scope but credentials are unavailable, don't bypass auth or inspect secrets — record the gap explicitly and test only safe metadata/auth-reject paths as placeholders.
8. **Attribute rate-limit findings carefully.** Cloudflare pass-through headers don't prove Cloudflare generated the response; body text like `nginx/1.18.0` can indicate origin `limit_req`, which changes the owner/fix path.
9. Missing Gemini/agy quota output is `no_verdict`, not approval — preserve the conversation ID and route Codex's notes to Claude for resolution.

Reviewer prompts to include before a production gate: does the report accidentally infer production capacity from Dev; are stop conditions measured over the intended windows and is wording honest about rolling-window early aborts after `minSamples`; are 4xx/429/5xx/error classes kept separate so refusals aren't hidden; does the harness fetch the same work as real browsers (HTML-only warm vs cold-plus-subresources) and is that distinction explicit; are production window, latency ceiling, server-side metric observer, and rollback/abort authority explicit owner decisions.

Return-packet hygiene: include exact artifact paths, Dev metrics per stage, what was not proven, production gating decisions still needed, reviewer verdicts including no-verdict lanes, and prioritized remediation with effort estimates.

Target-re-derivation pattern when the participant-facing surface changes (e.g. "this venue only" scope change): preserve the as-run harness profile/result provenance and add new scope as an additive proposed section rather than rewriting history; re-point every participant target explicitly and list now-forbidden systems so reviewers can grep for drift; keep concentration-risk wording honest ("Dev throughput is risk evidence, not production capacity" repeated near numeric findings); produce a single pre-go-live checklist (approved low-traffic window, prod latency/abort thresholds, rate-limit zone/rate/burst/key config, CDN real-IP restoration, venue egress IP, scoped auth/token, deployed SHAs, named human abort authority); distinguish "needed to run the load test" from "needed for readiness signoff"; verify the hard gate mechanically after doc edits (e.g. `node --check` the harness, run the prod command without the override flag, require exit 2/refusal, confirm the gate assertion exits before target hosts are contacted).

## M. MCP tool bridge pattern (weekly summaries / cross-agent tool access)

Use when Hermes' native MCP namespace lacks a dedicated tool but Claude Code/Gemini/Codex have the relevant local MCP server configured.

1. **Prefer the dedicated MCP tool first** — e.g. look for `create_weekly_summary` before falling back to generic `search_cards`/`run_query`/manual pagination.
2. **Route through an existing agent with MCP access** via a narrow print-mode packet with an explicit MCP tool allowlist.
3. **Specify local vs remote server names explicitly** — e.g. require local server names `magi-archive` and `hyperon-wiki`, and explicitly forbid remote `claude.ai ...` connectors when local tools are wanted.
4. **Preview before writing** — for `create_weekly_summary`, pass `create_card: false` unless publication is explicitly approved. Capture returned metadata: `card_updates_total`, `card_updates_shown`, `card_updates_truncated`, `repo_scan_warning`, `card_name`, `content`.
5. **Persist raw outputs before curating** — agent responses may compact/summarize long MCP results; have the bridge agent write the complete structured result JSON and markdown to files under the profile's drafts/logs directory before using counts in the user-facing summary.
6. **Use the MCP baseline as audit truth** — manual review can add curated highlights/WIP notes, but counts and basic card-update lists should come from the dedicated tool when available.

Example Claude Code bridge prompt:
```text
Use ONLY the local MCP servers named `magi-archive` and `hyperon-wiki`; do not use remote `claude.ai ...` connectors.

Call `create_weekly_summary` on both local servers with:
- base_path: `E:/GitHub/Magi-AGI`
- days: 7
- date: `YYYY MM DD`
- username: `Nemquae`
- create_card: false

Do not create or update any wiki card. Do not call create_card/update_card/find_and_replace.
Write the COMPLETE structured result JSON from each tool, without truncating `content`, to profile-local draft files. Then return only compact status metadata.
```

Pitfalls: don't conclude a tool is unavailable just because Hermes' own namespace lacks it — check other agents; don't rely on a bridge agent's abbreviated final answer for full card lists (have it write raw result files); don't convert preview mode into publication mode without explicit authorization; don't hard-code one run's counts as durable fact — only preserve the workflow.

## N. Handoff dirty-patch pickup pattern

Use when a handoff says a local implementation draft exists in a dirty repo and must be treated as a patch candidate before staging/commit/deploy/publication.

1. **Source of truth first** — read the named handoff card as the durable task context; don't infer shipped state from a previous agent's summary. Record explicitly whether the handoff says the work is unstaged/uncommitted/undeployed.
2. **Inventory the live worktree** — `git status --short --branch`, capture branch/HEAD, separate target patch files from unrelated dirty/untracked files.
3. **Include untracked target files** — `git diff` alone omits new files; build the review artifact from tracked diffs plus `git diff --no-index -- /dev/null <untracked-target>` per untracked target file.
4. **Compare against a prior reviewed artifact by substance** — header/label changes in regenerated diff bundles aren't content drift; changed hunks are.
5. **Inspect the implementation shape, not just tests** — spot-check the actual safety invariant, wrapper/schema forwarding, client-only field stripping, logging privacy, and every write path the handoff names.
6. **Rerun focused verification before recommending** — rerun the focused specs and syntax/diff hygiene for the target slice; only label full-suite failures "inherited" when the prior handoff/review and current output support that classification.
7. **Let Claude author the substantive recommendation** in claudetriad mode; Hermes relays verified pickup evidence and adds only mechanical verification notes.
8. **Keep staging/deployment/write gates separate** — a "keep" recommendation means the patch candidate is acceptable to continue, not that staging/commit/push/deploy/live smoke writes are approved.

Pitfalls: don't stage broad dirty trees — call out untracked target files needing `git add` while excluding unrelated untracked files; don't use whole-tree `git diff --stat` as the target patch size when unrelated work is present; don't do live wiki smoke writes without explicit approval of the temporary target card/method; when a validator strips lines before matching, plain indentation may not escape a marker prefix — verify the exact source rule before repeating reviewer shorthand like "indent examples."

Example evidence bundle to Claude: card name/URL/updated timestamp and handoff status; repo path/branch/HEAD/full git-status classification; target + untracked-target file lists; path to current regenerated diff and prior reviewed artifact; substantive diff comparison result; source spot-check bullets; focused spec/syntax/diff-check commands and results; prior reviewer verdicts and open caveats; the explicit keep/revise/reset question.

## O. Onboarding / handoff docs pattern

Use when a wiki handoff shifts from feature completion to newcomer documentation/onboarding.

1. **Intentional URL topology is not a gap** — e.g. a wiki intentionally living at a subdomain separate from the project's landing site is architecture, not a defect.
2. **Don't overclaim "pipeline" when the system is a workflow/toolchain.** If ingestion/edit-generation is human/agent-initiated rather than continuously automated, document it as an editorial workflow, not a pipeline, unless full automation is separately verified. The stronger claim is usually the *governance layer*: proposal/merge workbench, automatic provenance/base stamping, review queue, approval/endorsement tags, banners, merge/audit gates.
3. **Docs are a product surface.** If newcomers can't tell which doc to read first, the handoff is incomplete even when the underlying features work. A dirty production tree from active parallel agents is not itself the docs blocker unless the user says so.

Preferred documentation shape (hybrid model):
- **Canonical docs** published on the relevant wiki when ready (project-specific wiki for operator/editor guidance; a cross-project wiki for broader context).
- **Repo/local bootstrap docs** kept as versioned copies for newcomers without wiki/MCP access yet, and for offline review — state clearly the wiki card wins once published.

First local artifacts that worked well: `ONBOARDING.md` (single front door: audience routing, content model, editorial workflow, trust markers, MCP overview, operator/dev notes, private/out-of-scope fence); `docs/README.md` (documentation map marking current/historical/inherited/to-be-confirmed); a small root `README.md` "Start here" block linking both.

Public/private boundary — include: wiki URL/topology and landing-site split; content model and cardtypes; editorial workflow and review governance; MCP tool surface and client setup pointers; operator/developer docs at a generic level. Exclude unless explicitly authorized: local-only backup/deployment details, localhost ports, personal paths, local agent-profile/triad artifacts, local OAuth wrappers, local dump paths/runbooks, and any secrets/credentials/DB URLs/billing details.

Wording template for a source-to-proposal editorial workflow:
> This is a source-to-proposal editorial workflow: source material is ingested into RawData in human-initiated batches; an AI agent or human editor authors a proposal; server-side governance automatically stamps provenance/base metadata; reviewers use the Review Queue and merge workbench; human approval/expert endorsement and merge audit records determine what becomes published. It is not described as a fully scheduled end-to-end pipeline unless that automation has been separately verified.

Verification before finalizing docs: link-check local markdown; scan added text for secrets/local paths/loopback/private handoff details; confirm documented tag/cardtype vocabulary against code or the live wiki; label inherited/stale docs rather than deleting them during onboarding drafts; keep repo doc drafts uncommitted/unpushed until the user reviews tone and wiki-vs-repo canonical placement.

## P. AtomSpace mirror / write-through activation lessons

Use for a triad-run write-through mirror activation (or similar production go-live for a mirrored/derived data store).

Control-room posture: start read-only; build local artifacts first — no SSH to prod/dev, no migrations/restarts/env flips/repo-or-wiki edits until the user explicitly approves that packet. If the local repo is dirty/stale or belongs to a concurrent workstream, don't mutate it — use `git show origin/main:<path>` snapshots or a clean worktree/clone after approval. Record session/thread IDs in the workstream `state.json`.

Required review-packet topics for a mirror go-live: activation sequence and rollback/fail-closed states; managed sidecar/drain/scheduler service design; durability vs fast-rebuild tradeoff; observability/alerting wiring; production safety gates; the next smallest safe packet. Keep explicitly read-only until reviewers close blockers.

**Activation ordering pitfall:** if a mirroring feature flag is `false`, the save hook can exit before the outbox writer runs. Env-last activation only works if a strict write-quiescent window spans from before bootstrap starts through env activation. For live writes: set the mirroring flag `true` on every write-capable process after all mirror migrations/state exist but *before* bootstrap snapshots its starting point, while drain stays paused. This alone only prevents missed writes — it does not make reads safe.

**Readiness-gate pitfall:** don't assume a read API fully fail-closes just because one read-consistency port is gated — no-wait card reads and aggregate reads can bypass per-event readiness checks, and a production read client may bind independently of the mirroring env gate. Treat a mirror-wide "ready" gate as a pre-go-live blocker unless source proves *all* read endpoints return a not-ready error until bootstrap/rebuild completes and is verified. Tests should cover: no-wait card reads, aggregate reads, quarantine/admin reads, bootstrap-in-progress, and sidecar crash/rebuild windows.

**Fast rebuild semantics:** an in-memory fast-rebuild store is acceptable only as a coordinated fail-closed procedure, not a bare auto-restart into service: (1) sidecar crash/stop makes reads return not-ready; (2) drain stops/refuses to apply; (3) operator/health-gated rebuild asserts an empty space; (4) bootstrap or replay restores required atoms; (5) drift/readiness verification passes; (6) drain + reads resume. Bulk bootstrap may restore reference atoms but not delivered provenance/history atoms — ask whether in-memory provenance must survive a sidecar restart; if yes, the rebuild path needs delivered-outbox replay/persistence, not bulk-load only.

Managed service/socket checks: confirm actual process users via read-only inventory before drafting service units; socket mode alone is insufficient if the run directory is `0700` — either deploy same-user or make run-dir mode/group configurable; never broad-`pkill -f` a sidecar process — manage by pidfile/systemd; a drain unit needs a real daemon entrypoint (not just definitions in a mod initializer), and a scheduler needs explicit invocation plus a real alert sink.

Recommended sequence when reviewers disagree on "inventory first" vs "PR first": (1) read-only SSH inventory of prod/dev facts (migrations, env, users, sockets, runtime/deps, memory/disk, concurrent worktree state); (2) source-level PR/runbook off-prod for drain runner, scheduler/alerting, read-readiness gate, fail-closed rebuild, socket topology, chosen provenance-durability path; (3) only then plan activation.

## Q. Session/lane re-anchoring discipline (cross-cutting)

If the user points out the session lane is wrong (e.g. working the wrong workstream after a context-compression boundary or background notice):
1. Acknowledge the mixup plainly.
2. Do not continue or "wrap up" the unrelated workstream.
3. Clear or replace the active todo list so stale preserved tasks stop driving behavior.
4. Re-anchor to the named active workstream by reading/checking only that workstream's state artifacts and live evidence.
5. Record any accidental side effects in the unrelated repo/session separately, but don't let them become the next action unless the user explicitly switches back.

**The key test: the latest user correction wins over preserved todos, compaction summaries, background process notices, and similar-looking historical checkpoints.** (A parallel version of this rule, specific to detecting whether a *different resumed session* legitimately advanced shared state, is documented for the qcellect project in the companion file — see "Shared-state re-anchor pattern.")

Exact-gate sequencing after a fix passes non-production verification but production is still unpatched — split into explicit gates rather than letting "continue" smuggle in a deploy:
1. **Traceability commit gate:** commit exactly the verified source/test files locally with path-scoped staging only (exclude unrelated dirty/untracked artifacts); no push, no deploy, no wiki writes.
2. **Production deploy gate:** separately approved deploy of the traceable commit plus immediate anonymous live post-verify against the same classifier/baseline.

Verification pattern for the local commit gate: preflight branch and empty index; stage exact approved paths with `git add -- path1 path2` (never `git add -A` in a dirty repo); run syntax/spec/diff checks before commit when cheap; after commit, independently verify `git show --name-only --format= HEAD` matches approved paths exactly, `git diff --cached --name-status` is empty, upstream shows no push, relevant checks still pass, and unrelated untracked files remain uncommitted.

Reporting: say explicitly what the gate closed and what it did not. A local non-production PASS plus local commit closes verification/traceability, not live reader-path repair — if production still shows the defect on read-only recheck, say so even in an otherwise successful report.

## R. Public-draft safety rules (distilled)

From triad reviewer feedback on public wiki drafting: private repo names should not leak into public wiki drafts (suppress; use capability-category labels instead); README prose is not enough for public factual claims — back claims with source lines, metadata, manifests, LICENSE files, commit SHAs, or live card text; impossible/future dates must be corrected before draft text goes out; a spec/design document does not prove implementation — frame it as a spec; existing wiki card content must be read verbatim before proposing edits (summaries are not source of truth); public references to unpublished papers/demos require an explicit user decision; local filesystem paths should never be quoted in public wiki text; external URLs should be verified immediately before a public card write; a missing README means "unverified," not "absent."
