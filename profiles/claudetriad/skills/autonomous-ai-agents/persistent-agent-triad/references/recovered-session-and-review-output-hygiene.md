# Recovered session and review-output hygiene

Use this when a persistent triad workstream resumes after context compression or CLI state loss.

## Recovered sessions can expire too

A `checkpoint_N_recovered_session_id` is not guaranteed durable. If Claude/Gemini/Codex later says the recovered session cannot be found:

1. Treat it as a relay/session-management issue, not a substantive model verdict.
2. Record the failed recovered ID and the stderr/error text in the checkpoint logs/state.
3. Prefer resuming any still-recoverable relevant session from the correct project/workdir.
4. If no relevant session is recoverable, start a checkpoint-specific recovery/fallback session only with a fully embedded packet, and label the output as recovered/fallback.
5. Route the recovered/fallback output through normal reviewer/closure flow; do not pretend original long-context continuity was preserved.

## Path normalization on Windows/Git Bash

When post-processing CLI JSON logs from Git Bash on Windows, avoid passing `/c/...` paths into Python `pathlib` running as native Windows Python. Convert to `C:/...` for Python-side parsing/writes, or keep parsing entirely in shell tools. A successful agent run can be followed by a local parser failure if paths are mixed; inspect raw/stdout/stderr files before retrying the model.

## Reviewer output hygiene

Gemini/Codex may include thinking/prose before the requested `TRIAD_REVIEW` block. Preserve raw logs, but for state summaries and Claude resolution packets extract the actual `TRIAD_REVIEW` block and ignore preamble/thought text. Do not treat a noisy preamble as a failed review if the verdict block is present.

## Reviewer closure discipline

If Claude + one reviewer approve but the second reviewer has not run because of tool/call/session limits, the checkpoint is not triad-closed. Report partial closure explicitly: e.g. "Claude + Gemini done; Codex and final Claude resolution pending."