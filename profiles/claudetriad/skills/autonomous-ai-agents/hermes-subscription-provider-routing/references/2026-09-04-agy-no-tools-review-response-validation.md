# agy no-tools reviewer fallback: response validation

Session lesson from CP091 REV8 review.

## Trigger

Use this when `agy` is acting as the Gemini reviewer in a triad and a file-reading review returns JSON `status: SUCCESS` but has an empty `response` and `denied_actions` such as a denied `command` / `RunCommand`.

## Rule

Do not count that as a reviewer verdict. A valid agy review needs a complete response containing `TRIAD_REVIEW`, a clear verdict, and blockers/notes. `status: SUCCESS` alone is not enough.

## Working fallback used

1. Keep the persistent `--conversation <id>` when possible.
2. Build a self-contained prompt file that embeds the exact artifacts needed for review, including hashes and the local audit outcome.
3. Start the prompt with: `Do not use tools. Do not run commands. Everything needed for review is embedded below.`
4. Invoke agy through stdin rather than a long argv prompt.
5. Add `--disable-slash-commands` for the no-tools review shape.
6. Keep API-key env vars unset when preserving the OAuth/subscription-backed lane.
7. Accept the stderr warning `--mode plan has no effect while slash command expansion is disabled` as nonblocking only if the JSON response is non-empty, contains a complete `TRIAD_REVIEW`, and `denied_actions` is absent/null.

Example shape:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation "$CONVERSATION_ID" \
      --mode plan \
      --sandbox \
      --disable-slash-commands \
      --output-format json \
      --print-timeout 15m \
  < "$CHECKPOINT/no_tools_review_prompt.md" \
  > "$CHECKPOINT/agy_review_no_tools.json" \
  2> "$CHECKPOINT/agy_review_no_tools.stderr"
```

## Validation checklist

- JSON `status` is `SUCCESS`.
- `response` length is nonzero.
- `response` contains `TRIAD_REVIEW`.
- Verdict is explicit (`approve_for_lake_reaffirmation` or `changes_required`).
- `denied_actions` is absent or null.
- The response names the exact hashes reviewed or otherwise ties back to the embedded packet.
- Any stderr warning is classified and does not change the verdict semantics.

## Pitfall

If the no-tools prompt embeds stale hashes or stale “hash gap” prose, reviewers may approve the wrong boundary. Recompute/pin current hashes and patch stale summary/reviewer text before building the no-tools prompt.
