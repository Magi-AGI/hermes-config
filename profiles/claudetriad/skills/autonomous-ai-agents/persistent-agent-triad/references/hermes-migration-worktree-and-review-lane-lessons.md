# Hermes migration worktree + review-lane lessons

Use this reference when migrating a live Hermes checkout to latest upstream while the current Hermes backend is launched from a different working copy that shares the same `.git` object store.

## Live-runtime worktree boundary

When the user names a dedicated migration worktree and says the main checkout is the live runtime, treat that as a hard safety boundary:

- Run all repo commands with `workdir` set to the migration worktree.
- Do not run `git checkout`, `git switch`, `git reset`, or exploratory commands in the live runtime checkout.
- It is acceptable that the worktrees share the same `.git`; branch/commit operations are safe only from the named worktree.
- Start with a source-of-truth gate: `git rev-parse --show-toplevel`, `git branch --show-current`, `git rev-parse HEAD`, `git status --short --branch`, and `git remote -v` from the named worktree.
- Record the boundary in every writer/reviewer packet so child agents do not inspect or mutate the live checkout by habit.

## Clean migration branch pattern

For “latest upstream + keeper features” migrations:

1. Verify the branch is exactly on the requested upstream base.
2. Re-apply keepers as fresh commits; do not cherry-pick divergent WIP history unless explicitly authorized.
3. Use one keeper per commit where practical.
4. For each keeper, produce a narrow Claude writer packet, run focused gates, route Codex/Gemini review, then commit only after review closure or explicit user waiver.
5. Keep superseded/drop decisions in a decision log separate from implementation commits.
6. Before commit, include both tracked and untracked keeper files in the final gate. `git diff --name-only` omits new test files, so pair it with `git ls-files --others --exclude-standard`; stage the untracked tests explicitly and rerun `git diff --cached --check`.
7. Add a simple added-line secret/public-hygiene scan before committing upstream-facing work. Reviewers may catch local username/path residue in comments/docstrings/tests; neutralize examples (`TestUser`, `testuser`) before committing.

## Claude max-turn partial diff handling

A Claude print-mode `error_max_turns` after file edits is not automatically failure:

- Inspect the JSON log subtype and session ID.
- Inspect `git status`/diff in the target worktree only.
- Run cheap gates against the actual diff.
- Try a same-session checkpoint-only resume, but if Claude asks for tools outside the allowed checkpoint scope or times out again, proceed from verified diff evidence and record the partial-exit recovery.
- Do not commit merely because the diff looks plausible; route reviewers the diff and gate evidence.

## Review-lane unavailable handling

If the user requires Codex + Gemini review but the Gemini reviewer lane fails before review due auth/tier/provider state (historically Gemini CLI; currently the agy-backed Gemini lane), do not silently replace it or count it as approval.

Record it as a review-lane blocker and present an explicit choice:

1. waive Gemini for this specific commit and proceed with Codex + Hermes verification;
2. substitute another allowed subscription reviewer such as Claude Max read-only;
3. hold until Gemini/Antigravity/auth is repaired.

If the user waives Gemini for the migration, keep saying so in later packets/checkpoints. Continue Codex review and Hermes verification; do not let the waived lane disappear from the audit trail.

Avoid capturing the transient provider failure as “Gemini does not work.” The durable lesson is the gating pattern: failed reviewer dispatch is not a review verdict.

## Dependency keeper gate example

For Python dependency keepers touching lazy-deps/extras/lockfile:

- Run `uv lock --check` after regeneration.
- Run the tests that prove the changed dependency surfaces directly.
- If a broader gate fails in an unrelated provider/backend test, isolate the failure and record it as baseline evidence instead of expanding the keeper commit.
- Reviewers should check declaration parity, install/refresh semantics, lockfile consistency, and whether comments overclaim runtime behavior beyond verified evidence.
- When old WIP contains a durable lazy-target constraint fix, do not mark it “dropped” merely because current upstream has a constraints writer. Specifically check whether `_core_constraints_file()` excludes distributions located under `HERMES_LAZY_INSTALL_TARGET`; otherwise a stale durable-target package can self-pin and block its own refresh.

## Search/filesystem keeper review pitfall

For Windows cloud-root search guards, reviewers should distinguish filtering output from pruning traversal:

- `find ... -not -path '*/OneDrive*'` or similar output filters are not enough for cloud-placeholder safety, because `find` still descends/stats the placeholder tree before discarding matches.
- The fallback `find` path needs a `-prune -o` expression before the file/content match branch. The match branch must carry an explicit action (`-printf` or `-print`) so pruned directories are not emitted by default printing.
- For broad Windows home-root searches, gate before the existence/traversal probe when the path is explicitly inside a cloud-sync root, and add warnings/excludes only for broad home-root searches where skipping known cloud dirs is intended.
- Treat pre-existing Windows `cmd.exe` vs POSIX/GNU `find` test-shell failures as baseline only after proving the failing path uses `exclude_windows_cloud_dirs=False` and the new cloud-prune tests pass.

## Old keeper branch reconciliation

When reconciling old keeper branches after several fresh commits:

1. Identify old keepers by their tip commits and direct parent ranges, not by `git diff base..old-branch` when the old branch was based on a moving upstream or a grafted/shallow history.
2. Use `git show --no-patch --format='parents/subject/body' <commit>` and `git diff-tree --name-status -r <commit>` to classify the old keeper before comparing to current files.
3. For each old keeper, write one of: `ported`, `superseded_by_upstream`, `drop_requested`, `unresolved_followup`, or `needs_user_decision`.
4. Do not force an old keeper into “drop” just to finish the migration. If static evidence suggests a residual gap (for example durable-target constraints), mark it unresolved and stop before push if the user expected a complete reconciliation.

## Desktop/session-window keeper reconciliation

Old desktop pop-out/session-window fixes are often superseded by larger upstream rewrites. Verify by behavior, not file names:

- secondary-window URL builder has `?win=secondary` before the hash route;
- compact secondary windows suppress sidebar/overlays/header affordances where appropriate;
- session window registry focuses an existing chat instead of duplicating it;
- new-session scratch windows are not registry-keyed;
- watch windows lazy-resume/live-mirror instead of building an agent just to observe;
- stored-session resume uses stored IDs/profile-aware paths and has fallback/self-heal for stuck loaders;
- primary boot refresh/config/model refresh paths are suppressed or harmless in secondary windows.

If any sub-behavior is not proven, record the keeper as partially reconciled rather than dropped.

## Config-key honor notes during migration

When the user asks for “live config key read/honor notes,” do a static source-backed table and avoid editing `config.yaml`:

- `agent.max_turns` is honored when CLI/gateway bridge config into `HERMES_MAX_ITERATIONS` and CLI initialization prefers `agent.max_turns` over the env fallback.
- `auxiliary.compression.*` is honored through the runtime readers, not only through `DEFAULT_CONFIG`: `agent.auxiliary_client._resolve_task_provider_model('compression')`, `_get_task_timeout('compression')`, and `ContextCompressor` passing `task='compression'` into `call_llm()`. Do not mark a key unhonored merely because it is not seeded in the default schema. In particular, `auxiliary.compression.api_mode` is honored dynamically by the auxiliary client resolver, and `auxiliary.compression.context_length` is read by `agent_init` / `conversation_compression` for auxiliary compression context-length feasibility. Note timeout floors separately: a very low configured compression timeout may be raised by the compression-specific minimum.
- `kanban.dispatch_in_gateway` is honored only if both notifier and dispatcher check it before opening boards/spawning work.
- New STT local config is honored only if the transcribe path reads `stt.local.initial_prompt`, `stt.local.hotwords`, and `stt.local.cuda_dll_dirs` from config and tests prove the values reach faster-whisper / CUDA preload helpers.
- Desktop backend-pool YAML keys are not honored just because a pool exists. Check whether Electron reads config, or only environment variables such as `HERMES_DESKTOP_POOL_IDLE_MS` / `HERMES_DESKTOP_POOL_MAX`. Mark env-only knobs separately from YAML keys.
