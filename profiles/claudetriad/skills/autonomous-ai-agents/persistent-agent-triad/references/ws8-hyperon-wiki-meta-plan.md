# WS8 Hyperon Wiki Meta-Plan triad example

This reference captures reusable details from a successful triad-control-room session. It is not a transcript; it records patterns worth reusing.

## Workstream setup

Workstream:

```text
Hyperon Wiki Meta-Plan / WS8 Magi Content Ingestion
repo: E:\GitHub\Magi-AGI\hyperon-wiki
state: %LOCALAPPDATA%/hermes/profiles/claudetriad/triads/hyperon-wiki-meta-plan/state.json
```

Durable agent identities used:

```text
Claude Code session_id: 4b66c230-662c-49d1-a9ff-7ca0bf579e8d
Gemini session_id:      ac9d159a-31e9-4475-9519-51ed42dfb893   # historical Gemini CLI session; dead transport
Codex thread_id:        019f0d76-ce39-7901-9d83-350bcaffd884
```

The Gemini reviewer lane now runs on Antigravity (`agy`), which keys durable identity on `conversation_id`, not `session_id`. The Gemini CLI session ID above is a historical record and is not resumable.

## Working CLI patterns

### Claude Code

A `--max-turns 1` run can return `error_max_turns` while still creating the requested session. Resume the same session and ask for completion:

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

### Gemini lane — Antigravity (`agy`)

Pass the packet by **absolute file path**. Do not pipe it into stdin: agy returns `status: ERROR` / "timeout waiting for response" when a packet is piped in. Referencing the packet path in the prompt avoids Windows command-line length limits just as well.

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

Use `--mode plan --sandbox` for read-only review behavior. Resume the durable reviewer lane with `--conversation <conversation_id>`, taking the ID from a prior run's JSON output; agy has no list-sessions equivalent, so if the ID is lost, run a fresh fully embedded packet and record the loss.

Historical (dead) Gemini CLI pattern this replaced. Note its stdin advice is exactly what fails on agy:

```bash
# Historical dead Gemini CLI: gemini -p 'Review the triad packet from stdin. Output only TRIAD_REVIEW.' \
#   --session-id <uuid> \
#   --approval-mode plan \
#   --skip-trust \
#   --output-format text \
#   < checkpoints/reviewer_packet.md \
#   > logs/gemini_review.result.md \
#   2> logs/gemini_review.stderr.txt
```

### Codex CLI

Codex `exec` can read the prompt from stdin with `-`; use `-o` to write the final answer and `--json` for event logs:

```bash
codex exec -s read-only --json \
  -C /e/GitHub/Magi-AGI/hyperon-wiki \
  -o logs/codex_review.result.md \
  - < checkpoints/reviewer_packet.md \
  > logs/codex_review.stdout.jsonl \
  2> logs/codex_review.stderr.txt
```

The JSONL stream may contain a `thread.started` event with a durable `thread_id`; record it in `state.json`.

## Windows subprocess caveat

From Python on Windows, `shutil.which('agy')` / `shutil.which('codex')` (historically `gemini`) may resolve to `.CMD` shims. Raw `subprocess.run([...])` may fail with `FileNotFoundError` or command-line-length errors. Prefer shell patterns from the Hermes terminal, or invoke through `cmd.exe /c` for short commands. For the agy lane, pass the packet by file path rather than growing the argument string — and note that the stdin half of the old "shell/stdin" advice does not apply to agy.

## Reviewer lessons from WS8

The reviewers correctly caught these issues:

1. Private repo names should not leak into public wiki drafts.
2. README prose is not enough for public factual claims; use source lines, metadata, manifests, LICENSE files, commit SHAs, and live card text.
3. Impossible/future dates must be corrected before draft text.
4. A spec/design document does not prove implementation.
5. Existing wiki card content must be read verbatim before proposing edits; summaries are not source of truth.
6. Public references to unpublished papers/demos require user decision.

## Public-draft safety rules distilled

- Private repo names: suppress; use capability-category labels.
- Local filesystem paths: never quote in public wiki text.
- README claims: plausible context only unless backed by source/metadata.
- Spec docs: frame as specs, not implementation.
- External URLs: verify immediately before public card write.
- Missing README: means unverified, not absent coupling.
