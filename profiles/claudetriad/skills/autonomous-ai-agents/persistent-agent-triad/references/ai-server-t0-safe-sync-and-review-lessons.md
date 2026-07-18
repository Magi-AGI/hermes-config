# ai-server T0 safe-sync + scaffold lessons

Use this as a reusable reference for narrow T0 / bootstrap checkpoints in a Claude-led triad when a repo has a dirty local settings file and needs a safe fast-forward before scaffolding.

## Safe sync with a local settings file

Pattern:

1. Capture `git status --short --branch`, `git log -1 --oneline`, and the hash of the known local settings file before touching anything.
2. Treat `.claude/settings.local.json` and equivalent local settings files as user-local unless explicitly told otherwise: never stage or commit them during a feature checkpoint.
3. Abort on any unexpected dirty file before sync.
4. `git fetch origin`; if `HEAD` is an ancestor of `origin/main`, prefer `git merge --ff-only origin/main` over rebase.
5. If incoming commits modify the same local settings file, protect it first with a stash or exact byte backup, fast-forward, then restore the user-local version unstaged.
6. Verify the restored settings file hash matches the pre-sync hash when the goal is preservation.
7. Report that the settings file may remain dirty against the new upstream baseline by design.

## Stale `.git/index.lock` remediation

If `git stash`, `merge --ff-only`, or other index-writing git operations fail on an old `.git/index.lock`:

1. Inspect the lock: size, timestamp, and repo path.
2. Check for active `git`/`git.exe` processes, but avoid matching the current shell command text as a false positive. Prefer process executable checks over grepping the full command line.
3. If the lock is zero bytes, old, and no active git process owns the repo, copy it to the triad checkpoint directory before removing it.
4. Re-run `git status --short --branch` immediately after removal.
5. Continue the same Claude session with a narrow continuation packet; do not let Hermes take over implementation.

## Reviewer packet verification hygiene

When building reviewer packets from Hermes verification commands, ensure the packet contains the actual successful command output. Avoid constructing nested shell heredocs inside Python `subprocess(..., shell=True)` where Windows/Git Bash/cmd quoting can corrupt `<<` redirections or append `; echo EXIT:$?` as a git argument. If a packet accidentally includes malformed verification output, rerun the verification with shell-safe commands and route the corrected evidence through Claude resolution before reporting closure.

Reviewer agents may still misread POSIX/Git-Bash commands like `PYTHONPATH=. pytest ...` as failed Windows `cmd.exe` syntax even when Hermes' packet includes exit-0 output. Record the active shell, the raw exit/output, and (when useful) a PowerShell equivalent; treat the reviewer claim as an environment-note to verify, not as a code blocker, when Hermes has independently rerun the command successfully.

## Gemini reviewer lane in Hermes terminal

**Current transport: Antigravity (`agy`).** The Gemini CLI is dead for this profile; the lane is still conceptually "Gemini" but dispatches through `agy --mode plan --sandbox --output-format json`. Current lane rules:

- Pass packets by **file path**, never stdin. Piping a packet into agy returns `status: ERROR` / "timeout waiting for response".
- Resume with `--conversation <conversation_id>` from a prior run's JSON. There is no list-sessions equivalent; if the ID is lost or rejected, run a fallback review with a fully embedded packet and record the loss explicitly.
- There is no MCP allowlist flag, so keep packets self-contained rather than MCP-dependent.

The reviewer-trust lesson below is transport-independent and still applies: if the reviewer returns malformed/empty output on a very large closure packet, retry with a compact closure packet containing only the disputed findings, fixes, and verification evidence. If the reviewer reports an impossible source corruption (for example `@dataclass` replaced by a local cache path) while Hermes `read_file`/`compileall`/pytest disproves it, record the finding literally, verify primary source directly, and route the disproval through Claude resolution/closure instead of either fabricating acceptance or silently ignoring the reviewer.

### Historical — Gemini CLI behavior (dead transport)

Gemini CLI could produce no captured output in non-PTY/headless mode on this Windows Git Bash surface even when it exited 0; the fix was to rerun with `terminal(..., pty=true)`. Persistent-session recovery meant listing sessions in both the repo and triad state workdirs. Its malformed-stream failures were associated with loading noisy MCP tool schemas. Kept for context; do not dispatch these commands.

## RuntimeStateStore / append-only review lessons

For append-only in-memory event logs, a tuple `events` property is not enough if the event objects or nested patch payloads are mutable. Reviewers should ask for tests proving: mutating the original event after `append()` does not rewrite history; mutating objects returned by `store.events` does not rewrite history; mutating a returned projection or nested patch list/dict does not affect later projections. Low-risk T2 fix: deep-copy on append, deep-copy event snapshots on `events`, and deep-copy patch values during projection fold. Treat this as correctness-first; later cached projections belong in the cache/context checkpoint, not by relaxing immutability.

AST import-boundary guards need narrow allowlists. A broad DI-internal carveout for alias names ending `_pb2` can allow smuggling generated bindings via `from di.adapter import client_messages_pb2` or `from di.foo import bar_pb2`. Prefer an exact helper allowlist (e.g. `module_looks_like_pb2` from `di.contracts.validators`) plus positive tests for DI-internal smuggling vectors and false-positive tests for comments/docstrings/helper imports.

## T0 scaffold acceptance

For a bootstrap/scaffold checkpoint, reviewers should confirm:

- scope stayed narrow;
- local settings remained unstaged;
- test placement was read from repo config;
- import smoke proves no optional heavy dependency is required at import time;
- no schema/generated imports or future subsystem logic slipped into T0.
