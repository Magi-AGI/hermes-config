# agy reviewer no-output / command-permission reroute

## Trigger

Use this when an Antigravity `agy` reviewer invocation is meant to be read-only and self-contained, but returns JSON `status: SUCCESS` with an empty response while stderr says a command/tool permission was auto-denied, e.g. `no output produced — a tool required the "command" permission`.

This is **not** reviewer approval and not proof that agy is unavailable. Treat it as a no-verdict transport/agent-behavior anomaly.

## Working reroute pattern

For a reviewer packet that genuinely needs no file, command, MCP, browser, or repo access:

1. Condense the evidence into the prompt itself. Include the failure excerpt, intended change, local verification, and forbidden actions.
2. Explicitly tell agy: `Do not call tools, do not run commands, do not read files. Answer only from this prompt. If you cannot comply without tools, return changes_required explaining no verdict.`
3. Use `--disable-slash-commands` and JSON output.
4. Do **not** use `--dangerously-skip-permissions` merely to get a review. A read-only reviewer lane should not be converted into an auto-approved command lane.
5. Count the response only if it contains the required complete verdict block. Empty response, missing verdict, or unparseable output remains no-verdict.

Example shape:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p "$COMPACT_SELF_CONTAINED_REVIEW_PROMPT" \
  --mode plan \
  --disable-slash-commands \
  --output-format json \
  --print-timeout 180s
```

Note: agy may warn that `--mode plan` has no effect when slash command expansion is disabled. That warning is acceptable for this fallback because the prompt is self-contained and the verdict is accepted only if the model returns the required review block without tool use.

## Boundaries

- Prefer the normal reviewer lane (`--mode plan --sandbox`, packet by file path / `--add-dir`) when the reviewer needs to inspect files.
- Use this fallback only for compact evidence packets where the reviewer can reason from inline text.
- Do not present the no-output attempt as a tool failure in future guidance; capture and reuse the successful reroute pattern.
- Preserve continuity-loss / fresh-conversation notes when the reroute cannot use the intended persistent conversation id.
