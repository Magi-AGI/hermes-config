# MCP tool bridge for weekly summary / wiki-maintenance tasks

Use this when Hermes' native MCP namespace does not expose a dedicated tool, but Claude Code / Gemini / Codex have the relevant local MCP server configured.

## Pattern

1. **Prefer the dedicated MCP tool first.** For weekly-summary cards, look for and use `create_weekly_summary` before falling back to generic `search_cards`, `run_query`, or manual pagination.
2. **Route through an existing agent with MCP access.** Claude Code can call configured local MCP servers even when Hermes does not expose the same tool directly. Use a narrow print-mode packet with an explicit MCP tool allowlist.
3. **Specify local vs remote server names.** If both hosted and local connectors exist, explicitly require local server names such as `magi-archive` and `hyperon-wiki`, and explicitly forbid remote `claude.ai ...` connectors when the user asks for local tools.
4. **Preview before writing.** For `create_weekly_summary`, pass `create_card: false` unless the user has explicitly approved publication. Capture the returned metadata: `card_updates_total`, `card_updates_shown`, `card_updates_truncated`, `repo_scan_warning`, `card_name`, and `content`.
5. **Persist raw outputs before curating.** Agent responses may compact or summarize long MCP results. Ask the bridge agent to write the complete structured result JSON and markdown content to files under the active profile's drafts/logs directory, then verify those files before using counts in the user-facing summary.
6. **Use the MCP baseline as audit truth.** Manual repo/wiki review can add curated highlights and WIP notes, but counts and basic card-update lists should come from the dedicated tool when available.

## Example Claude Code bridge prompt

```text
Use ONLY the local MCP servers named `magi-archive` and `hyperon-wiki`; do not use remote `claude.ai ...` connectors.

Call `create_weekly_summary` on both local servers with:
- base_path: `E:/GitHub/Magi-AGI`
- days: 7
- date: `YYYY MM DD`
- username: `Nemquae`
- create_card: false

Do not create or update any wiki card. Do not call create_card/update_card/find_and_replace.
Write the COMPLETE structured result JSON from each tool, without truncating `content`, to profile-local draft files. Then return only compact status metadata.
```

## Pitfalls

- Do not conclude a tool is unavailable just because Hermes' own MCP namespace lacks it; check whether Claude/Gemini/Codex expose it.
- Do not rely on a bridge agent's abbreviated final answer for full card lists. Have it write raw result files.
- Do not convert preview mode into publication mode unless the user explicitly authorizes card creation and TOC updates.
- Do not hard-code one run's counts as a durable fact; only preserve the workflow.