# Desktop session-backend isolation: implementation recovery + review loop

Use this as a concrete pattern when Hermes is acting as control room for a Claude/Codex/agy-backed Gemini triad and code has already been changed.

## Control-room mode

When the user wants Claude driving the effort, Hermes should not patch repo files directly. Hermes may:

- write triad packet/checkpoint/log files under the triad state directory;
- launch Claude/Codex/agy-backed Gemini reviewer runs;
- extract JSON/text outputs into checkpoint files;
- run verification commands requested by Claude or needed to verify a checkpoint;
- update `state.json`.

Hermes should not implement repo changes, continue to the next milestone, or relaunch live Desktop/Hermes processes unless Claude explicitly owns that writer step or the user explicitly overrides.

## Recovery when Hermes already implemented

1. Pause implementation and ask Claude for an ownership checkpoint over the current diff.
2. Include both tracked and untracked files. `git diff` alone omits new files; package untracked file contents with `git diff --no-index -- /dev/null <file>` or equivalent.
3. Route Claude's checkpoint plus the full artifact bundle to Codex and Gemini in read-only mode.
4. Relay all reviewer feedback back to Claude for `TRIAD_RESOLUTION` before more repo writes.
5. If any reviewer returns `changes_required` or `blocked`, do not advance to the next milestone; ask Claude to order focused revision passes.

## Focused writer packets

For each revision pass:

- scope the packet to one revision ID (for example R8 only);
- state explicit non-goals and live-process boundaries;
- allow Claude repo writes only for that packet;
- require a single `TRIAD_CHECKPOINT` block;
- have Hermes independently rerun the reported targeted checks;
- update `state.json` after verification.

If Claude exits with `error_max_turns` but has partial edits, send a continuation packet to the same Claude session with only: current situation, unchanged scope, acceptance criteria, and required checkpoint schema.

## Reviewer routing pitfalls

- Codex read-only resume pattern that worked: `codex exec --sandbox read-only --json -o <result.md> resume <thread-id> - < <packet.md>`.
- agy may refuse to read triad files outside its workspace/sandbox. Prefer packets that name Windows-style `C:/...` file paths and expose external state/checkpoint directories with `--add-dir <dir>`; keep packets self-contained because agy has no MCP allowlist.
- If an agy model has capacity errors, retry later or use a verified model override such as `AGY_MODEL='Gemini 3.5 Flash (High)'` / `--model`, rather than treating the review as impossible.
- Historical Gemini CLI note: the old workaround copied bundles into `~/.gemini/tmp/...` and used `--include-directories <bundle-dir>` plus `--approval-mode plan`. Do not use that as current agy guidance.

## Decision gate pattern

When Claude identifies a real user/product decision, pause and ask before implementing. Example: whether to assume one Desktop instance per `HERMES_HOME` for MVP or require cross-process registry locking before M4. Low-level implementation fixes can continue only after that assumption is clear.
