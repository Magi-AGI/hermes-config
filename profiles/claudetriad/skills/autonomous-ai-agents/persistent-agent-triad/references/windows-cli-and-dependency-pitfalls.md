# Windows CLI and Dependency Pitfalls

Scope: Windows-specific process cleanup (orphaned native processes surviving a higher-level "kill"), Python dependency/lockfile review, preserving local git work before a self-updater/installer runs, and Windows/MSYS `git`/`gh` CLI quirks.

## Windows process cleanup

### Orphaned native `claude.exe` writer survives a Hermes-level "kill"

On Windows/Git Bash, `terminal(background=true)` / `process.kill` at the Hermes/wrapper level can stop the MSYS wrapper process while leaving the **native** `claude.exe` child alive. That stale child can keep editing the repo after Hermes believes the writer lane is stopped — a silent multi-writer hazard (concurrent-writer corruption, file-content drift).

Trigger signs:
- Background process shows killed/stopped, but repo files keep changing.
- A follow-up run reports concurrent-writer conflicts or file-content drift.
- `ps -ef | grep -i '[c]laude'` still shows `C:\Users\...\.local\bin\claude.exe` processing old packet text.
- Stream/log files are empty/stale while staged/unmerged repo state keeps changing.

Recovery pattern:
1. Stop launching new writer packets immediately.
2. Inspect native Claude and shell-snapshot children directly, not just Hermes-level process handles:
   ```bash
   ps -ef | grep -E 'CPxxx|workstream-slug|triad-state-dir' \
     | grep -E 'claude\.exe|\.claude/shell-snapshots|pytest|npm run' \
     | grep -v grep
   ```
3. Kill every stale writer/test child for that checkpoint:
   ```bash
   taskkill.exe /PID <pid> /T /F || kill -9 <pid>
   ```
4. Re-check that no matching processes remain.
5. Capture stabilized repo state:
   ```bash
   git status --short --branch
   git diff --name-only --diff-filter=U
   git grep -nE '^(<{7}|={7}|>{7})( |$)' -- . ':!*.md' ':!uv.lock' || true
   git diff --check
   ```
6. Resume with exactly one writer process — prefer an observable `stream-json` invocation plus a wrapper `trap`/PID file so future kills also terminate the native child.

Safer launch shape (wrapper that guarantees the native child dies with it):
```bash
cleanup_child() {
  if [ -n "${child_pid:-}" ]; then
    taskkill.exe /PID "$child_pid" /T /F >/dev/null 2>&1 || kill -TERM "$child_pid" >/dev/null 2>&1 || true
  fi
}
trap cleanup_child TERM INT EXIT
claude -p --output-format stream-json --include-partial-messages --verbose ... > events.jsonl 2> stderr &
child_pid=$!
echo "$child_pid" > logs/cpXXX-claude-child.pid
wait "$child_pid"
rc=$?
trap - TERM INT EXIT
exit "$rc"
```

Reporting rule: do not treat test/build output produced during the orphan/concurrent-writer period as final acceptance evidence — it may be a useful clue, but rerun the relevant gates once single-writer state is restored.

## Python dependency and lockfile pitfalls

### Python dependency metadata + lockfile review

Trigger: any diff touching `pyproject.toml` dependency/optional-dependency entries, `uv.lock`/lockfiles, lazy-dependency maps (e.g. `tools/lazy_deps.py`), install/update paths that refresh dependencies, or provider/STT/TTS/MCP SDK pins.

Core lesson: a code/test patch can be logically correct while still breaking locked installs if the lockfile is stale. Example (Hermes STT durability pass): adding `ctranslate2==4.7.2` to both `tools/lazy_deps.py` and the `voice` extra was correct, but `uv.lock` still pinned `ctranslate2 4.7.1` and lacked the new direct `extra == 'voice'` edge — `uv sync --locked` / CI/release flows would fail or install the wrong runtime until the lockfile was regenerated.

Required review step after any dependency metadata change:
```bash
uv lock --check
```
If the global uv cache is permission-blocked on Windows, don't conclude uv is unusable — point the cache outside the repo:
```bash
UV_CACHE_DIR=/tmp/hermes-uv-cache-check uv lock --check
```
If stale, regenerate narrowly (don't blow away the whole lockfile):
```bash
UV_CACHE_DIR=/tmp/hermes-uv-cache-check uv lock --upgrade-package <package>
```
Then rerun focused tests and inspect the lockfile diff to confirm only the intended package/metadata changed.

Durable lazy-install-target pitfall: if a repo has an immutable-image/durable lazy-install mode (e.g. `HERMES_LAZY_INSTALL_TARGET`), a dependency pin bump can break its own refresh path even when `uv.lock` is correct. A constraints file built from `importlib.metadata.distributions()` can pick up packages from the durable target once that target has been appended to `sys.path` — if the target already has a stale `ctranslate2==4.9.0` installed, generated constraints can end up requiring `ctranslate2==4.9.0` while the new lazy spec asks for `ctranslate2==4.7.2`, making the repair unsatisfiable. Fix/test approach: ensure constraints describe only the core environment, not the lazy target being refreshed; a good regression test fabricates distributions rooted in both the core venv and the durable target, then asserts target-rooted packages are excluded while core pins are kept.

Review-packet questions to ask explicitly: Does every dependency declaration path agree (`pyproject.toml`, lazy-deps map, extras, lockfile)? Does the lockfile include the intended direct dependency edge and exact specifier? Did lock regeneration churn unrelated packages? Are large optional CUDA/GPU wheels being added to default (non-optional) install paths inadvertently? If durable lazy-install targets exist, can stale target packages block their own refresh through generated constraints?

Commit gate — do not commit a dependency-pin change until: (1) `uv lock --check` passes, (2) the lockfile diff is scoped to the intended package(s), (3) focused metadata/package tests pass, (4) an added-line secret scan is clean.

## Local-work preservation before installer/update

### Preserving local git work before a self-updater/installer runs

Use whenever a self-updater, installer, bootstrap script, or auto-reclone process might rewrite a local git repo that holds valuable unpushed work. Goal: get every local-only change onto a remote the user controls before running the updater — a disk backup alone is not enough; the durable target is a fork/private remote plus named branches.

Safe sequence:
1. **Inspect without mutating:**
   ```bash
   git status --short --branch
   git remote -v
   git branch --list '<prefix>/*' 'preserve/*' -vv
   git stash list --date=local
   git log --oneline --decorate --max-count=12
   ```
2. **Fetch, don't merge** — normalizes stale ahead/behind counts without touching the worktree:
   ```bash
   git fetch origin --prune
   git rev-list --left-right --count origin/main...HEAD
   ```
3. **Create a pre-preserve branch** as a named local pointer to the pre-preservation base:
   ```bash
   git branch backup/pre-preserve-$(date +%Y%m%d-%H%M%S) HEAD
   ```
4. **Secret-oriented scan** of modified + untracked files before committing anything: private keys, GitHub tokens, API-key literals, URL credentials, high-entropy long strings. Expect false positives in tests/docs (`sk-ant...`, `sk-or...`, placeholder tokens, function names) — inspect and classify rather than assuming they're real.
5. **Commit the dirty worktree as a preservation WIP commit** (this one is allowed to be broad — it is not the eventual PR shape):
   ```bash
   git add -A
   git diff --cached --check
   git commit -m "wip: preserve <scope> work" -m "Local preservation commit before installer/update risk. Not PR-ready; preserve first, split/review later."
   ```
6. **Preserve important stashes as branches without dropping them** — prefer `git branch preserve/<name> stash@{N}` over `git stash branch` for preservation purposes, because `stash branch` can drop the stash on success. Keep existing stash entries until the remote branch push is verified.
7. **Fork/add a remote and push named branches:**
   ```bash
   gh repo fork OWNER/REPO --remote --remote-name fork   # may not always add the remote — verify
   git remote get-url fork                                # confirm; if absent:
   git remote add fork https://github.com/<user>/<repo>.git
   git push -u fork branch-a branch-b preserve/name
   ```
8. **Verify remote heads:**
   ```bash
   git ls-remote --heads fork branch-a branch-b preserve/name
   git status --short --branch
   git fsck --connectivity-only --no-dangling
   ```

Config outside the repo: if the session also changed user config outside the git repo, note it separately — do not push such config to a public fork (it may contain secrets); use a private config repo or encrypted backup if versioning is wanted.

Report: local preservation commit SHA; fork remote URL; pushed branch names + remote head SHAs; stash-preserve branch SHA; whether the worktree is clean; which config files remain outside repo coverage; any remaining reason not to run the installer/update yet.

## Windows/MSYS `git`/`gh` CLI quirks

- `gh pr create` prints the PR URL but does not accept `--json` — create first, then run `gh pr view <number-or-branch> --json number,url,state,title,mergeStateStatus,headRefName,baseRefName` for structured state.
- On Windows/MSYS, avoid `/tmp/...` as a cross-tool handoff path between bash redirection and Windows Python `pathlib` — use repo-local/profile-local paths, or parse the `gh pr create` URL directly.
- Use `printf '%s\n' '--- section ---'` for shell section headers; a bare `printf '--- section ---\n'` can be parsed as an option in some environments.
- After merge, independently verify: `gh pr view <n> --json state,mergedAt,mergeCommit`, `git checkout main && git pull --ff-only origin main`, `git show --name-status --oneline HEAD` before starting the next slice.
- On Windows/Git Bash, Codex stdin redirection works with MSYS `/c/...` paths, but `codex exec -o /c/...` can fail because the Windows Codex binary treats the MSYS path literally. Preserve the JSONL event log and, if `-o` fails, extract the final `agent_message` containing the review block from the JSONL and write it to the desired Windows path from Hermes/Python instead.
- **Claude Code session-resume is project-directory scoped.** For a project nested under a repo root (e.g. `E:/GitHub/Magi-AGI/LedgeBoardGame/LedgeBoardGame`), a long-lived Claude session tied to the nested path won't resume from the parent repo root — `claude --resume <session-id>` can return `No conversation found with session ID` even though the JSONL genuinely exists (under `~/.claude/projects/<escaped-nested-path>/`). Resume from the same nested working directory used to create the session; `git` commands still work fine from that subdirectory. If a self-contained commit packet must run from the repo root instead, either intentionally start a fresh Claude session there, or keep the resume in the nested workdir and let it run `git` normally from there.
- If the persistent resume session is genuinely unavailable at the final commit step, don't block landing — send a self-contained commit packet to a fresh Claude Code invocation with exact stage paths, prohibited paths, commit message/body, and verification commands, and record the lost resume handle in closure notes. Hermes still never performs the tracked repo write itself.
