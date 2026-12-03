---
name: codex
description: "Delegate coding to OpenAI Codex CLI (features, PRs)."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Coding-Agent, Codex, OpenAI, Code-Review, Refactoring]
    related_skills: [claude-code, hermes-agent]
---

# Codex CLI

Delegate coding tasks to [Codex](https://github.com/openai/codex) via the Hermes terminal. Codex is OpenAI's autonomous coding agent CLI.

## When to use

- Building features
- Refactoring
- PR reviews
- Batch issue fixing

Requires the codex CLI. Codex normally expects a git repository for coding work,
but `codex exec --skip-git-repo-check` can be used for non-repo smoke tests.

## Prerequisites

- Codex installed: `npm install -g @openai/codex`
- OpenAI auth configured: either `OPENAI_API_KEY` or Codex OAuth credentials
  from the Codex CLI login flow
- Run inside a git repository for real coding/review work; for non-repo smoke
  tests use `codex exec --skip-git-repo-check`
- Use `pty=true` in terminal calls — Codex is an interactive terminal app

For Hermes itself, `model.provider: openai-codex` uses Hermes-managed Codex
OAuth from `~/.hermes/auth.json` after `hermes auth add openai-codex`. For the
standalone Codex CLI, a valid CLI OAuth session may live under
`~/.codex/auth.json`; do not treat a missing `OPENAI_API_KEY` alone as proof
that Codex auth is missing.

## One-Shot Tasks

```
terminal(command="codex exec 'Add dark mode toggle to settings'", workdir="~/project", pty=true)
```

For scratch work (Codex needs a git repo):
```
terminal(command="cd $(mktemp -d) && git init && codex exec 'Build a snake game in Python'", pty=true)
```

## Background Mode (Long Tasks)

```
# Start in background with PTY
terminal(command="codex exec -s workspace-write 'Refactor the auth module'", workdir="~/project", background=true, pty=true)
# Returns session_id

# Monitor progress
process(action="poll", session_id="<id>")
process(action="log", session_id="<id>")

# Send input if Codex asks a question
process(action="submit", session_id="<id>", data="yes")

# Kill if needed
process(action="kill", session_id="<id>")
```

## Key Flags

Observed on Codex CLI 0.141.0 (2026-06):

| Flag | Effect |
|------|--------|
| `exec "prompt"` | One-shot execution, exits when done |
| `exec resume <session-id> "prompt"` / `exec resume --last "prompt"` | Resume a persisted non-interactive session |
| `resume [SESSION_ID] [PROMPT]` / `resume --last` | Resume an interactive session |
| `-s, --sandbox read-only|workspace-write|danger-full-access` | Select sandbox policy for `codex exec`; **not accepted by `codex exec resume` in 0.141.0-0.167.0 — for resumed read-only review use `--config 'sandbox_mode="read-only"'` before the session id/prompt args. |
| `--skip-git-repo-check` | Allow `codex exec` outside a git repository |
| `--json` | Emit JSONL events from `codex exec` |
| `-o, --output-last-message <FILE>` | Write the final answer to a file |
| `-a, --ask-for-approval <policy>` | Interactive/resume approval policy; not accepted by `codex exec` in 0.141.0 |
| `--dangerously-bypass-approvals-and-sandbox` | No sandbox and no approvals; use only inside an external sandbox |

Older docs/examples may mention `--full-auto` or `--yolo`; those flags are not accepted by Codex CLI 0.141.0.

## Hermes Gateway Caveat

When invoking the Codex CLI from a Hermes gateway/service context (for example,
Telegram-driven agent sessions), Codex `workspace-write` sandboxing may fail even
when the same command works in the user's interactive shell. A typical symptom is
bubblewrap/user-namespace errors such as `setting up uid map: Permission denied`
or `loopback: Failed RTM_NEWADDR: Operation not permitted`.

In that context, prefer:

```
codex exec --sandbox danger-full-access "<task>"
```

Use process boundaries as the safety layer instead: explicit `workdir`, clean git
status before launch, narrow task prompts, `git diff` review, targeted tests, and
human/agent confirmation before committing broad changes.

## PR Reviews

Clone to a temp directory for safe review:

```
terminal(command="REVIEW=$(mktemp -d) && git clone https://github.com/user/repo.git $REVIEW && cd $REVIEW && gh pr checkout 42 && codex review --base origin/main", pty=true)
```

## Parallel Issue Fixing with Worktrees

```
# Create worktrees
terminal(command="git worktree add -b fix/issue-78 /tmp/issue-78 main", workdir="~/project")
terminal(command="git worktree add -b fix/issue-99 /tmp/issue-99 main", workdir="~/project")

# Launch Codex in each
terminal(command="codex exec -s workspace-write 'Fix issue #78: <description>. Commit when done.'", workdir="/tmp/issue-78", background=true, pty=true)
terminal(command="codex exec -s workspace-write 'Fix issue #99: <description>. Commit when done.'", workdir="/tmp/issue-99", background=true, pty=true)

# Monitor
process(action="list")

# After completion, push and create PRs
terminal(command="cd /tmp/issue-78 && git push -u origin fix/issue-78")
terminal(command="gh pr create --repo user/repo --head fix/issue-78 --title 'fix: ...' --body '...'")

# Cleanup
terminal(command="git worktree remove /tmp/issue-78", workdir="~/project")
```

## Batch PR Reviews

```
# Fetch all PR refs
terminal(command="git fetch origin '+refs/pull/*/head:refs/remotes/origin/pr/*'", workdir="~/project")

# Review multiple PRs in parallel
terminal(command="codex exec 'Review PR #86. git diff origin/main...origin/pr/86'", workdir="~/project", background=true, pty=true)
terminal(command="codex exec 'Review PR #87. git diff origin/main...origin/pr/87'", workdir="~/project", background=true, pty=true)

# Post results
terminal(command="gh pr comment 86 --body '<review>'", workdir="~/project")
```

## Rules

1. **Default to `pty=true` for interactive Codex** — Codex's interactive UI expects a terminal. For non-interactive `codex exec --json -o "$OUT" - < "$PACKET"` reviewer runs on Windows/Git Bash, a PTY can write the final answer and then remain stuck; if that happens, read the completed result/events, kill the stale PTY process, and run subsequent non-interactive rereviews without `pty=true`.
2. **Git repo preferred** — run real coding/review work inside a git directory. For non-repo smoke tests, use `codex exec --skip-git-repo-check`.
3. **Use `exec` for one-shots** — `codex exec "prompt"` runs and exits cleanly
4. **Use explicit sandbox modes** — use `-s read-only` for one-shot reviewers, `-s workspace-write` for builders, and `-s danger-full-access` only when an external sandbox is the safety boundary. For `codex exec resume`, `-s` is rejected; use `--config 'sandbox_mode="read-only"' --json -o "$OUT" "$SESSION_ID" - < "$PACKET"` for resumed read-only review.
5. **After a read-only reviewer mutates a live branch, stop using that live checkout for Codex.** Save the intended diff, reset/recreate the real branch from its base, and rerun Codex in an isolated local clone/worktree with `--ephemeral` plus the same packet. Treat the mutation as a blocker until fresh Git status proves the live branch is clean again.
6. **Background for long tasks** — use `background=true` and monitor with `process` tool
7. **Don't interfere** — monitor with `poll`/`log`, be patient with long-running tasks
8. **Parallel is fine** — run multiple Codex processes at once for batch work
9. **Verified resumed read-only reviewer invocation (0.167.0, Windows/Git Bash, no PTY):**
   `codex exec resume --config 'sandbox_mode="read-only"' --json -o "$OUT" "$SESSION_ID" - < "$PACKET"`.
   Confirm resume really attached by checking the raw log's first event is
   `{"type":"thread.started","thread_id":"<your session id>"}`; a mismatch means a fresh thread.
   `item.completed` events of `"type":"error"` naming ignored `~/.codex/config.toml` keys are benign
   config-typo warnings, not review failures — require `turn.completed` plus a nonempty `-o` file
   before classifying the run.
10. **For an untracked-file review, build a real diff base against an empty file, not `/dev/null`.**
   Under MSYS, `git diff --no-index -- /dev/null <file>` fails with
   `Could not access '/dev/null/<basename>'`, and a `/tmp`-based empty file fails too. Create the
   empty base under the native scratch path (`$LOCALAPPDATA/.../cache/scratch/...`) and pass that.
   Plain `git diff` shows untracked work as nothing, so reviewers would otherwise see an empty diff.
