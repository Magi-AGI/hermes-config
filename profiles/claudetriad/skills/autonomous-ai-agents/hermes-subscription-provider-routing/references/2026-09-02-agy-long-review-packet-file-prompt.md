# Antigravity `agy` long review packets: use file-path prompts

Session context: During a Hyperon Wiki triad review, a full CP084 reviewer packet was embedded into `agy -p="$(cat prompt)"`. The shell/OS rejected the invocation with `env: 'agy': Argument list too long`, producing no usable review. REV2 succeeded by writing the full packet to a local file and sending agy a short prompt that pointed to that file while granting the checkpoint directory with `--add-dir`.

## Durable pattern

For large Gemini/Antigravity reviewer packets:

1. Write the complete self-contained review packet to a file in the checkpoint directory, e.g. `NNN_full_reviewer_prompt.md`.
2. Write a short agy prompt that says exactly which file to read and includes the required response schema.
3. Invoke agy with `--add-dir <checkpoint-dir>` and `-p="$(< short_prompt.md)"`, not the full packet in argv.
4. Keep the normal read-only reviewer posture: `env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY agy --mode plan --sandbox --conversation <id> --output-format json --print-timeout 15m ...`.
5. Treat argv-length failures as dispatch failures, not review verdicts; rerun with the file-path prompt shape before counting agy closure.

## Example wrapper shape

```bash
FULL_PACKET="$CKPT/084_rev2_full_reviewer_prompt.md"
SHORT_PROMPT="$CKPT/084_agy_review_rev2_prompt.md"
cat > "$SHORT_PROMPT" <<EOF
TRIAD_REVIEW_REQUEST: <checkpoint>
Read the complete review packet from this local file path, then answer in the required format inside it. Do not execute live commands; review only.

File: $FULL_PACKET
EOF

env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy --mode plan --sandbox \
      --add-dir "$CKPT" \
      --conversation "$CONV" \
      --output-format json \
      --print-timeout 15m \
      -p="$(< "$SHORT_PROMPT")" > "$OUT" 2> "$ERR"
```

This refines the older rule “pass long packets by file path” with the concrete failure mode and working wrapper shape.
