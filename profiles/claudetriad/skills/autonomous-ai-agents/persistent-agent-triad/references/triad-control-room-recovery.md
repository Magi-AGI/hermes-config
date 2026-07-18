# Triad control-room recovery pattern

Use when Hermes discovers that it has implemented, edited, or reasoned ahead without the Claude-led triad actually active.

## Trigger signals

- User asks "are you still routing this through the triad?" and active Claude/Codex/Gemini review outputs are not recorded for the current change.
- Hermes wrote repo files directly while the workstream doctrine says Claude is the normal repo writer.
- A prior response summarized tests/implementation but no Claude checkpoint, Codex review, Gemini review, and Claude resolution exist for that checkpoint.

## Recovery sequence

1. Stop implementation immediately. Say plainly whether the triad was active.
2. Package the current state:
   - `git status --short --branch`
   - `git diff --stat`
   - `git diff --name-status`
   - focused diffs for modified tracked files
   - full contents or patch text for untracked new files (plain `git diff` omits them)
3. Write a Claude ownership packet with:
   - current user intent
   - prior triad decisions
   - exact changed/new files
   - test results claimed so far
   - request for `TRIAD_CHECKPOINT` with `acceptance_decision: accept_base | revise_first | rollback_partial | rollback_all | pause_for_review`
4. Send to Claude first, read-only. Claude is the canonical driver.
5. Send Claude's checkpoint and artifact bundle to Codex and Gemini read-only.
6. Relay both reviews back to Claude for `TRIAD_RESOLUTION` before any new code edits.
7. Update `state.json` with verdicts, paths, and `hermes_role: control_room_only_no_direct_implementation`.

## CLI patterns that worked on Windows/Git Bash

Claude resume via stdin:

```bash
cat packet.md | claude -p --resume '<claude-session-id>' \
  --add-dir '<triad-state-dir>' \
  --output-format json --max-turns 10 \
  --allowedTools 'Read,Grep,Glob,Bash' \
  > logs/NNN-claude.json
```

Codex resume via stdin and final-output file:

```bash
codex exec --sandbox read-only --json -o checkpoints/NNN-codex-review.md \
  resume '<codex-thread-id>' - < checkpoints/NNN-reviewer-packet.md \
  > logs/NNN-codex-review.jsonl
```

Gemini lane resume in headless read-only review. The transport is Antigravity (`agy`), not the retired Gemini CLI. Pass the packet by **file path** — piping a packet into agy's stdin times out. Keep the read-only defaults `--mode plan --sandbox`:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation '<agy-conversation-id>' \
  -p "Review this packet file and stay read-only. Return exactly one TRIAD_REVIEW block: $PWD/checkpoints/NNN-reviewer-packet.md" \
  --mode plan --sandbox --output-format json --print-timeout 120s \
  --add-dir '<triad-state-dir>' \
  > logs/NNN-gemini-review.json
```

Resume uses `conversation_id` from a prior run's JSON output. There is no list-sessions equivalent in agy: if the conversation ID is lost or rejected, run a fresh review with a fully self-embedded packet and record the loss explicitly instead of silently starting a new lane.

The reviewer may emit capacity/retry warnings but still produce valid JSON output. Extract `.response` from the JSON log into the checkpoint markdown.

Historical (dead for this profile) — the Gemini CLI form this replaced, kept for rollback context:

```bash
# Historical dead Gemini CLI: cat checkpoints/NNN-reviewer-packet.md | gemini -p 'Review the packet from stdin. Stay read-only.' \
#   --resume '<gemini-session-id>' --skip-trust --approval-mode plan \
#   --output-format json --include-directories '<triad-state-dir>' \
#   > logs/NNN-gemini-review.json
```

## Control-room guardrail

After recovery, interpret user "continue" as "send the next packet / relay feedback" unless the user explicitly authorizes Hermes to edit. The next repo writer should be Claude, not Hermes.
