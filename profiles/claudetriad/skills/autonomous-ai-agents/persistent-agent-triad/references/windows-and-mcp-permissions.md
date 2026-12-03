# Windows Host and MCP Permission Pitfalls

Host-level gotchas when running triad lanes on the user's Windows 11 / Git Bash machine, and when a lane
needs MCP connectors (browser control, Gmail/Drive/Composio source pulls). Read before launching lanes
from Git Bash into native Windows tools, reviewing dependency/lockfile diffs, running an installer or
self-update over a repo with local work, or when an MCP-backed lane fails, stalls, or gets permission-gated.
Orphaned native `claude.exe` cleanup lives in `references/claude-print-mode-recovery.md`. Generic Windows
search safety is owned by `windows-safe-file-search`; generic desktop/browser driving by `computer-use`.

## Paths: POSIX vs native Windows

- In the Hermes terminal's Git Bash shell, use POSIX paths (`/c/...`, `/e/...`) for shell commands.
- Inside native Windows Python/Node code launched from that shell, use native or slash-normalized
  Windows paths (`C:/Users/...`, `E:/...`). MSYS path conversion does not apply inside string literals:
  `pathlib.Path('/c/...')` becomes `\c\...` and fails.
- Don't use `/tmp/...` as a handoff path between bash redirection and Windows Python `pathlib`; they
  resolve to different places. Use repo-local or profile-local paths (or parse the value directly, e.g.
  the PR URL `gh pr create` prints).
- Codex on Git Bash: stdin redirection from an MSYS `/c/...` path works, but `codex exec -o /c/...` can
  fail because the Windows Codex binary takes the MSYS path literally. Keep the JSONL event log; if `-o`
  fails, extract the final `agent_message` holding the review block from the JSONL and write it to the
  Windows path from Python.
- Claude Code session resume is scoped to the project directory the session was created in (stored under
  `~/.claude/projects/<escaped-path>/`). A session made in a nested project dir (e.g. a Unity project
  inside its repo root) gives `No conversation found with session ID` when resumed from the parent root,
  even though the JSONL exists. Resume from the same nested workdir; `git` works fine from there. If the
  resume handle is truly unusable at a final commit step, don't block landing: send a self-contained
  commit packet (exact stage paths, prohibited paths, message/body, verification commands) to a fresh
  Claude invocation and record the lost handle in closure notes. Hermes still never does the tracked
  repo write itself.
- Never recursively search `C:/Users/<user>` / `$HOME` to find repos or context files: OneDrive/Dropbox
  placeholders hydrate during traversal and can lock the machine. Use explicit repo, project, and triad
  state paths, or clone known repos into `C:/Users/<user>/repos/`. A broad home scan needs the user's okay
  first (one plain yes/no). Load `windows-safe-file-search`.

## Launching CLIs from Python and the shell

- Node CLI shims (`claude`, `agy`, `codex` wrappers and similar) can appear to Python `subprocess` as
  `.CMD` files; a raw argv list may fail. Invoke via `cmd.exe /c ...` or a shell command, or resolve the
  real executable first.
- For large prompts, feed the packet file through stdin (where the CLI supports it) to avoid Windows
  command-line length limits.
- Shell section headers: `printf '%s\n' '--- section ---'`. A bare `printf '--- section ---\n'` can be
  parsed as an option.
- `gh pr create` prints the URL but does not accept `--json`. Create first, then
  `gh pr view <n-or-branch> --json number,url,state,title,mergeStateStatus,headRefName,baseRefName`.
  After a merge, check `gh pr view <n> --json state,mergedAt,mergeCommit`, then
  `git checkout main && git pull --ff-only origin main` and `git show --name-status --oneline HEAD`
  before starting the next slice. Wider PR/CI practice: `triad-review-workflows/references/git-pr-and-ci-hygiene.md`.

## Hard read-only tool surfaces and completed-output recovery

- Treat `--allowedTools` as insufficient evidence of a restricted tool surface: resumed sessions can still expose workflow, scheduling, messaging and tool-loading helpers. Check the installed Claude CLI's help for the documented `--tools` hard whitelist; when supported, use `--tools Read,Grep,Glob` alongside permission restrictions and an empty strict MCP config. Verify the actual initialized tools are exactly the approved set before source work. Stop on unexpected tools rather than relying on a prompt promising not to use them. Restrict the invocation without changing Hermes configuration or persistent user permissions.
- After a restart, distinguish unfinished authoring from a missing relay file. If the raw CLI JSON contains a complete successful answer, verify `subtype`, `is_error`, permission denials and closed output markers, then extract the authored blocks verbatim into the missing relay artifacts. Do not relaunch a completed writer or reviewer merely because the relay died before saving its response.
- Keep process completion separate from reviewer clearance: an exit-zero subprocess notice does not establish an approval verdict, and a finished monitor can still report that the real authoring process is running.

## Git evidence on this host

- **CRLF after external agents.** Claude/Gemini/Codex edits on Windows can put CRLF back into TS/JS
  files, so `git diff --check` flags every added line as trailing whitespace. If that is the only
  failure after otherwise green tests, do a mechanical byte-level LF normalization of the touched text
  files and rerun `git diff --check`. It is not a semantic change. When writing the normalizer, avoid
  Python f-strings with backslashes inside expressions.
- **Nested Git Bash false "all files modified".** A native Python process that runs
  `bash -lc 'git status/diff ...'` can take a different line-ending path and report a clean repo as
  entirely modified (equal insertions/deletions on every file). For checkpoint evidence, call native
  `git` directly from Python (`subprocess.run(['git', ...])`) or run top-level terminal `git`. Treat
  nested-shell mass-modified output as suspect until cross-checked.

## Python dependencies, `uv.lock`, and lazy installs

Trigger: a diff touching `pyproject.toml` deps/extras, `uv.lock`, lazy-dependency maps (e.g.
`tools/lazy_deps.py`), install/update refresh paths, or provider/STT/TTS/MCP SDK pins.

- A correct code/test patch can still break locked installs if the lockfile is stale. For example, a
  pin added to both the lazy-deps map and an extra while `uv.lock` still pins the old version and lacks
  the new `extra == '<name>'` edge makes `uv sync --locked` and CI/release fail or install the wrong runtime.
- After any dependency metadata change run `uv lock --check`. If the global uv cache is
  permission-blocked on Windows, point it elsewhere rather than concluding uv is unusable:
  `UV_CACHE_DIR=<scratch>/uv-cache uv lock --check`. If stale, regenerate narrowly with
  `uv lock --upgrade-package <pkg>` (don't rebuild the whole lock), rerun focused tests, and confirm the
  lock diff touches only the intended package/metadata.
- **Durable lazy-install target trap.** With an immutable-image/durable lazy-install mode (e.g.
  `HERMES_LAZY_INSTALL_TARGET`), constraints built from `importlib.metadata.distributions()` can pick up
  packages from the durable target once it is on `sys.path`. A stale version already in the target then
  becomes a constraint that contradicts the new lazy spec, so the repair becomes unsatisfiable. Fix:
  constraints describe only the core environment. Regression test: fabricate distributions rooted in both
  the core venv and the durable target, assert target-rooted ones are excluded and core pins kept.
- Review-packet questions: do all declaration paths agree (pyproject, lazy map, extras, lock)? Does the
  lock have the intended direct edge and exact specifier? Did regeneration churn unrelated packages? Are
  big optional CUDA/GPU wheels leaking into default installs? Can stale durable-target packages block
  their own refresh?
- Before committing a pin change, check: `uv lock --check` passes, the lock diff is scoped, focused
  metadata/package tests pass, and an added-line secret scan is clean.

## Preserve local git work before an installer or self-update

Use when an updater, installer, bootstrap, or auto-reclone might rewrite a repo that holds unpushed
work. A disk copy is not enough. The durable target is named branches on a remote the user controls.

1. Inspect read-only: `git status --short --branch`, `git remote -v`, `git branch --list '<prefix>/*' 'preserve/*' -vv`,
   `git stash list --date=local`, `git log --oneline --decorate -12`.
2. `git fetch origin --prune` (no merge), then `git rev-list --left-right --count origin/main...HEAD`.
3. Pointer to the base: `git branch backup/pre-preserve-$(date +%Y%m%d-%H%M%S) HEAD`.
4. Secret-scan modified and untracked files (private keys, GitHub tokens, API-key literals, URL
   credentials, high-entropy strings). Classify hits. Tests/docs have placeholders like `sk-ant...`,
   so don't assume every hit is real or fake.
5. Broad WIP preservation commit (not the PR shape): `git add -A && git diff --cached --check && git commit -m "wip: preserve <scope> work"`.
6. Stashes to branches without dropping: `git branch preserve/<name> stash@{N}` (not `git stash branch`,
   which drops the stash on success). Keep the stashes until the remote push is verified.
7. `gh repo fork OWNER/REPO --remote --remote-name fork`, then confirm with `git remote get-url fork`
   (the remote isn't always added; `git remote add fork <url>` if absent). Then `git push -u fork <branches...>`.
8. Verify: `git ls-remote --heads fork <branches...>`, `git status --short --branch`,
   `git fsck --connectivity-only --no-dangling`.

- User config changed outside the repo: list it separately. Never push it to a public fork (it may
  contain secrets). Use a private repo or an encrypted backup.
- Report: preservation commit SHA, fork URL, pushed branches with remote head SHAs, stash-preserve
  branch SHA, whether the worktree is clean, config left outside repo coverage, and any remaining reason
  not to run the updater yet.

## MCP: connection vs tool permission are separate gates

- "Connected" (OAuth done, `claude mcp list` shows the server) proves only the server side. Whether
  this run may call the tools is Claude Code's per-run permission layer, a separate gate. For the
  Firefox-extension Browser Control MCP there is a third gate: the extension's WebSocket must actually
  be open. All three fail independently:
  1. MCP server connected (`claude mcp list`).
  2. Tool permission granted for this run (`mcp__browser-control__*` or the specific tools).
  3. Extension WebSocket open. Installed is not enough.
- Headless/print modes show missing permission as an invisible denial: `Claude requested permissions ...
  but you haven't granted it yet`, `a tool required the "mcp" permission that headless mode cannot
  prompt for`, or a silent Hermes consent-gate timeout. Retrying the same headless command won't fix it.
- **agy has no MCP allowlist** (no `--allowed-mcp-server-names` equivalent). Don't build a reviewer lane
  on MCP tools unless the user wants that connector lane and can approve prompts interactively. Keep reviewer
  packets self-contained with filesystem-readable bundles.

### Headless launch shape (browser-control example)

```bash
claude -p --max-turns 40 --output-format json \
  --allowedTools 'Read,Write,Bash(sleep *),mcp__browser-control__*' \
  --add-dir "<triad-checkpoint-dir>" -- \
  "Read <packet.md> and execute the scoped Browser Control MCP test. Wait at least 20 seconds before the first MCP call. Do not use --chrome or launch Chrome."
```
- Every flag goes before `--`; everything after it is prompt text. If the wildcard is rejected,
  list the exact tools (e.g. `mcp__browser-control__get-list-of-open-tabs`,
  `mcp__browser-control__open-browser-tab`). Pass any dir with packet/report files via `--add-dir`.
- `--chrome` enables Claude Code's own Chrome integration. It is a different lane and does not
  grant a Firefox-based MCP server's tools. Omit it for the Firefox path.

### Recovery when permission-gated

1. If a tool or Hermes says not to retry/reroute, stop and ask the user plainly. Otherwise don't loop on
   the same command either way.
2. Find which layer failed: connected-but-not-permitted, WebSocket not open, or capacity/quota (429 /
   session limit before any tool call).
3. Distinguish ordinary approval prompts from command-safety refusals; report the exact blocker.
   `--tools` controls availability; `--allowedTools` can auto-approve tools. Never broaden Bash rules,
   change permission mode, rephrase to evade safety checks, or switch actors after refusal. Repair cwd
   or path grants only within existing permission boundaries; do not bundle repairs with wider approval.
4. If headless approval cannot render, resume the same session from its recorded project directory in
   the user's existing terminal with normal interactive consent. Do not open/reveal a window unasked,
   accept prompts for the user, or launch from `/` or `C:\`. Name the packet path rather than piping
   stdin. Once interactive execution is required, closing the terminal does not authorize headless
   recovery. Preserve tested deltas and incident records; do not revert or rerun solely to clean up
   procedural provenance.
5. Approvals for a read-only source pull: read/search tools one-time. Use "always allow in this
   conversation" if the same tool repeats. Never pick a persist-to-`settings.json` option unless the user
   authorizes it. Deny shell/remote-bash/write/side-effecting tools (bash-exec, send, label, share,
   trash...) and tell the agent to produce a `partial`/`no_verdict` block from what it already collected.
6. No broad bypass permissions just to clear an MCP prompt unless the user okays that risk (one plain yes/no).
7. Capture the final structured block and the raw JSON/log path. If the run stops at a TUI prompt,
   capture the pane/log before summarizing.
8. Background-watcher regex hits ("MCP", "approve", "Do you trust") are hints, not live prompts. Poll the
   real session/process status first. If it has already exited or been killed, report it as stale rather
   than approving a dead lane. `verdict: approve_with_notes` inside a finished review body is not a prompt.

### Extension-layer fixes and capability gaps

- `WebSocket is not open`: fix the extension, not the MCP config. Open Firefox, enable the Browser
  Control MCP extension, check `EXTENSION_SECRET`, make sure its Ports field covers the server's port or
  range (commonly `8089-8098`), wait about 20 s, then retry the same packet.
- Browser Control MCP may offer only tab/content/script tools, with no screenshots. If screenshots are
  required, ask the user before switching lanes. Otherwise collect DOM/text/JSON evidence and state the
  screenshot gap explicitly.

### Reporting vocabulary

Name the failing layer. Don't write a vague "browser unavailable" or "Chrome unavailable":
- `connected`: connector configured/authenticated.
- `permission-gated`: connector exists, but this run lacks tool approval ("browser-control MCP connected
  but tool permission not granted").
- `WebSocket is not open`: Firefox extension/secret/port problem.
- `session limit` / 429 before any tool call: capacity, unrelated to the connector.
- `partial`: some results collected, but content/search was blocked or denied.
- `no_verdict`: the lane did not produce a complete result block. Never counts as approval.
- A run that stopped before navigation says so: no tab opened, no dev/prod/site state touched.

## Browser routing (the user uses Firefox)

- Never launch or attach to Chrome, or trigger Chrome remote-debugging setup, just because a generic
  automation tool defaults to it. Use Chrome only if the user asks for it. If a `browser_exec`-style tool
  starts launching Chrome or asking for remote debugging, drop that path for routine lookups. If a task
  truly can't run without Chrome, say so and offer a Firefox/Claude/manual alternative.
- Routing order:
  1. Docs or current-page lookups: terminal HTTP fetch or local files/logs, no browser.
  2. A triad task needing real browser interaction: the lead model's browser-control lane (Claude).
  3. Desktop UI on the user's machine: Firefox via desktop control (see `computer-use`).
  4. OAuth/admin/security prompts: never automate blindly. Tell the user what prompt to expect, use the
     browser/app already in the workflow, and wait for the user. Granting credentials or scope is the user's call.
- **Playwright vs browser-control MCP.** Running a checked-in repo test suite that uses Playwright is fine
  when that suite is the requested verification. Live web-app access, UI dogfooding, and browser inspection
  go through the browser-control MCP lane. Don't substitute your own Playwright automation. If the user
  corrects a Playwright use, stop and check whether it was only meant as CI-style tests. Don't resume it
  unless asked. Packet wording:
  ```text
  If browser/UI access is needed, use Claude's browser-control tools; do not use Playwright as the live
  dogfood path unless the user explicitly approves. Existing repo Playwright tests may be run only as CI-style
  regression tests when they are part of the requested verification set.
  ```
