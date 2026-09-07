# 2026-09-03 — Agy long review packets: file-path prompt, not argv expansion

## Lesson

For Antigravity `agy` review packets, do not expand a long prompt file into the `-p` argument. This shape is still argv-heavy and can fail before the CLI starts:

```bash
agy ... -p="$(< "$PROMPT")"
```

Use a short prompt that names the file path, and expose the directory with `--add-dir`:

```bash
agy --mode plan --sandbox \
  --add-dir "$CHECKPOINT_DIR" \
  --conversation "$CONVERSATION_ID" \
  --output-format json \
  --print-timeout 15m \
  -p "Read and follow this review prompt file exactly: $CHECKPOINT_DIR/review_prompt.md"
```

This preserves persistent reviewer context, avoids Windows command-line length errors, and keeps the packet self-contained for review. It also avoids stdin timeouts observed with older Gemini/agy transports.

## Applicability

Use this pattern for large triad review bundles, exact command packets, full diffs, and multi-artifact reviewer prompts. It is a transport fix, not a reviewer waiver: still parse the JSON/status, require a complete verdict, and treat quota/errors without a complete `TRIAD_REVIEW` as no verdict.
