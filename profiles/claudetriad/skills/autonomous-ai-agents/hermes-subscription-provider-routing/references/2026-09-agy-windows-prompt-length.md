# Antigravity `agy` reviewer packets on Windows — prompt-length and no-tools lessons

Use this reference when sending large triad review packets to Gemini through Antigravity `agy` from Windows/Git Bash.

## Working pattern

- For large review packets, prefer **file-path prompts** plus `--add-dir` scope where the lane can read the artifact, or send a compact self-contained closure summary.
- Keep `-p/--print` command-line prompts short. Windows `CreateProcess` can fail with `WinError 206` when the prompt is embedded as a long argv string.
- For no-tools reviewer calls, `--disable-slash-commands` can produce clean text/JSON responses for compact prompts. Pair it with explicit API-key env unsets when the goal is OAuth/subscription-backed agy use:

```bash
env -u GOOGLE_API_KEY -u GEMINI_API_KEY -u GOOGLE_GENAI_API_KEY \
  agy -p 'Reply with exactly OK. Do not use tools or commands.' \
  --disable-slash-commands --output-format json --print-timeout 90s
```

## Closure-review pattern

When an initial review has already been completed and only closure is needed, avoid resending the entire plan if it would exceed command-line limits. Instead send:

1. the prior blocking issues;
2. the exact revised clauses that address each blocker;
3. the remaining closure questions;
4. the required verdict shape.

This preserves reviewer continuity while avoiding Windows argv limits.

## Pitfalls

- Do not paste secrets or raw config excerpts into agy prompts. Use `[REDACTED]` and refer to artifact paths when possible.
- Do not treat a previous quota-saturated `--conversation` as proof that agy/OAuth itself is broken. Fresh self-contained lanes may still work; record continuity loss if you switch.
- Do not present unresolved stdin/stream-json experiments as a recommended path unless the event envelope has been verified in the current agy version. The reliable fallback is file-path prompting or compact argv prompts.
