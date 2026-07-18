# Magi Assistant mobile/coordinator triad lessons

Session: Magi assistant coordinator + smart-glasses/mobile direction + Hermes integration bootstrap.

## When resuming a stale non-Hermes handoff

1. Re-ground the handoff against live source before routing packets:
   - `git status --short --branch` and `git log -1 --oneline` for each sibling repo.
   - Run cheap build/test gates that match the handoff claims.
   - Read the relevant wiki/card plan if the task names one.
2. Treat handoff statements like "uncommitted fix" or "repo clean" as stale until verified. In this session the Android fix had already been committed and synced, while a different sibling repo had unrelated untracked files.
3. If hardware is required, separate code plausibility from empirical sign-off. A passing APK build does not close a blank-HUD bug until the HUD is observed on device.

## RC/hardware verification loop

- Keep temporary debug logs when the RC plan explicitly needs them for evidence (e.g. first full frame, delta frame, resync). Strip them only after hardware evidence, preferably in a separate logging-only commit.
- Start the coordinator under a tracked Hermes background process and redirect output to a triad log file when the process tool does not capture child watch output reliably:
  ```bash
  STATE=/c/Users/Lake/AppData/Local/hermes/profiles/claudetriad/triads/<workstream>
  mkdir -p "$STATE/logs"
  exec npm run dev > "$STATE/logs/coordinator-dev-YYYYMMDD.log" 2>&1
  ```
- Verify readiness three ways before asking the user to interact with hardware:
  1. process is still running,
  2. port is listening,
  3. log shows the expected ready line.
- Do a local protocol smoke if safe: connect as a WebSocket client with the existing token, expect `hello.ok` and initial `session.screen`, then disconnect.
- If a stale coordinator already owns the port, stop the known process before restarting. On Git Bash/MSYS, use `MSYS_NO_PATHCONV=1 taskkill.exe /PID <pid> /F` so `/PID` is not path-converted.

## Build-vs-dev triage

Do not let a type-check-only failure block hardware RC if the dev runner is transpile-only and runtime smoke passes. Still route a narrow follow-up fix and require the real build gate before merge/readiness.

Concrete example: `@xterm/headless` v6 exposes a default CommonJS runtime shape while its declarations expose `Terminal`. A TypeScript annotation like `private terminal: Terminal` can fail under `tsc` even though `tsx` dev works. Prefer a minimal type-only fix (`InstanceType<typeof Terminal>` or a type-only alias) while preserving the runtime default import/destructure. Do not switch to a runtime named import unless a runtime smoke proves Node ESM accepts it.

## Android event-stream caveat

For WebSocket message streams, `MutableSharedFlow(extraBufferCapacity=N)` is better event semantics than `MutableStateFlow` for rapid frames, but `tryEmit` can still drop on buffer overflow. Before treating that as blocking, inspect the protocol recovery path:
- If deltas carry `baseSeq`, clients can request resync on mismatch; dropped deltas may self-heal.
- A dropped initial full frame is more serious because there may be no later delta to trigger mismatch; verify first-frame handling on hardware.
- Consider temporary `tryEmit == false` logs during RC, and defer heavier Channel/backpressure redesign until after the RC unless evidence shows loss.

## Reviewer CLI/path pitfalls observed

- Reviewer Windows paths should use Windows-style paths (`C:/...`, `E:/...`) for agy/Gemini-lane packets and `--add-dir` values; avoid relying on MSYS `/c/...` when a Windows-native CLI may resolve it relative to the current drive. If using the agy wrapper's `AGY_EXTRA_ADD_DIRS`, separate multiple dirs with semicolons or newlines, not colons, because `C:/...` contains a colon.
- Codex `exec` may require `--skip-git-repo-check` when the chosen `-C` directory is a coordination root or otherwise not trusted as a git repo, even if subdirectories are repos.
- Keep reviewer packets self-contained; do not rely on reviewers being able to read Hermes state directories unless explicitly included in their workspace.