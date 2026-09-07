# Antigravity `agy` no-tools stdin review fallback

Session pattern: an `agy --mode plan --sandbox --add-dir <checkpoint>` review returned JSON `status: SUCCESS` with an empty `response` and `denied_actions` containing a command permission denial. The prompt had asked agy to read packet files; in headless mode it could not ask for permission and produced no verdict. A working fallback was to embed the complete packet text into stdin and explicitly instruct agy not to use tools.

## Durable pattern

1. Treat `status: SUCCESS` + empty `response` + non-empty `denied_actions` as a **transport failure/no verdict**, not approval.
2. If file-reading commands are denied in headless plan/sandbox mode, build a self-contained prompt file that includes every artifact needed for review in fenced blocks.
3. Invoke agy with stdin, not a huge argv:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --conversation "$CONVERSATION_ID" \
      --mode plan \
      --sandbox \
      --output-format json \
      --print-timeout 300s \
  < "$CHECKPOINT/full_stdin_review_prompt.md" \
  > "$CHECKPOINT/agy_review.json" \
  2> "$CHECKPOINT/agy_review.stderr.txt"
```

4. Start the prompt with an explicit no-tools instruction such as:

```text
Do not use tools. Everything needed is embedded below. Review the source text only. Do not execute code.
```

5. Preserve the existing `--conversation <id>` when possible. If the lane was only transport-blocked, a self-contained stdin prompt can still produce a valid verdict in the same conversation.
6. Only count the verdict if `response` contains a complete review. Save the raw JSON and extract the response to markdown for auditability.

## Avoid overgeneralizing

- Do not record this as "agy cannot read files" or "agy sandbox is broken"; it is a headless permission/transport shape that may depend on settings.
- Do not use `--dangerously-skip-permissions` merely to obtain a review verdict for a packet that can be embedded as text.
- Do not present `--input-format stream-json` as the reliable fallback unless the NDJSON event envelope is separately verified for the current agy version. Plain stdin with `--output-format json` was the working path for a moderate review packet.
