# Full-fidelity relay and compression safety

Session-derived lesson from claudetriad profile/skills review.

## Failure pattern

In persistent triad workstreams, regressions can arise when Hermes or a downstream reviewer receives only a handoff summary rather than the complete authoritative source text. This is especially dangerous for deck, wiki, contract, or planning tasks where the latest user edits, locked decisions, narration files, or reviewer/design paste-backs govern future changes.

Common symptoms:

- A later packet says the right high-level thing but omits exact user wording or locked slide/card decisions.
- Claude, Codex, Gemini/agy, or Claude Design optimizes locally from a summary and accidentally reverses a prior Lake-approved change.
- Hermes starts sounding like the primary ChatGPT author instead of a thin control room relaying Claude-authored decisions.
- Context compaction replaces the middle of a long control-room session with a lossy summary, leaving agents with stale or incomplete authority.

## Durable rule

For claudetriad workflows, accuracy and completeness outrank token efficiency. A summary is only a navigation index. The authority is the complete raw source bundle: Lake's latest instructions, Claude checkpoints/resolutions, Codex/Gemini/agy reviews, Claude Design paste-backs, locked decision ledgers, current artifact text, diffs, and verification output.

## Packet shape

Use this pattern for reviewer and Claude continuation packets:

1. `NON-AUTHORITATIVE INDEX` — short navigation only.
2. `AUTHORITATIVE VERBATIM SOURCE BUNDLE` — full text or exact readable file paths in the child agent's allowed workspace.
3. Explicit conflict rule: latest Lake decision and verbatim source beat the index/summary.
4. Reviewer instruction: if the full source bundle is missing or unreadable, return `blocked` / `changes_required` rather than guessing.

When a packet is too large for inline prompt text, write the complete bundle into checkpoint files and copy or expose those files via the child agent's readable workspace (`--add-dir`, copied worktree packet directory, or equivalent). A path that the child agent cannot read is not a full relay.

## Compression/config safety

For full-fidelity relay profiles, prefer compression behavior that preserves the session unchanged if summary generation fails. A deterministic "summary unavailable" fallback that drops the middle window is acceptable for ordinary lightweight chat, but not for a control-room session where middle turns may contain authoritative decisions.

In claudetriad, set/verify:

```bash
hermes config set compression.abort_on_summary_failure true
```

This does not eliminate ordinary successful summarization, so full relay still requires packet discipline and checkpoint files. It only prevents a failed summarizer from degrading the session by replacing the middle with a fallback placeholder.

## Template hygiene

Avoid templates that use `<summary>` as the default for git status, changed files, tests, diffs, or governing decisions. Use `verbatim output`, `complete file list`, `complete diff excerpt`, or `exact readable paths` instead.

For deck/design lanes, the authoritative bundle should repeat locked slide order, slide jobs, exact narration source, banned/stale strings, pending Lake confirmations, and design-baseline status. Claude Design handoffs should include the complete current source bundle, not just a short prompt.