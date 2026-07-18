# GAIA DI ai-server packaging, PR, and inherited CI lessons

Use this reference when a triad-reviewed scaffold has been committed locally and the next step is to push/open a PR from a dirty worktree.

## Packaging gate pattern

- Treat packaging as its own checkpoint when multiple untracked reviewed files have accumulated.
- Create a feature branch before committing; stage exactly the reviewed paths.
- Explicitly exclude local agent settings such as `.claude/settings.local.json`.
- Verify before and after commit:
  - `git diff --cached --name-status`
  - `git diff --cached --name-only -- .claude/settings.local.json` returns empty
  - `git ls-files --others --exclude-standard` is empty after commit
  - local focused tests and `compileall` pass
- If `git diff --check` only reports the already-known local settings file, record that as local dirt rather than changing it.

## Push/PR gate pattern

- User saying “continue to the next recommended steps” after being shown “push/open PR” as the recommendation can be treated as approval for push/PR, but not merge.
- Before push:
  - confirm current branch and HEAD SHA;
  - confirm remote branch does not already exist;
  - confirm no PR already exists for the branch;
  - confirm excluded local files are absent from HEAD.
- Push non-force and create a normal PR. Do not enable auto-merge or merge.
- Verify PR head/base, PR URL, remote branch SHA, local status, and checks.
- If a worktree shows image/binary dirt due `.gitattributes` LFS filters while committed files are real blobs, do not use `git add .`, `git add -A`, or `git commit -a`. Spot-check with `git rev-parse HEAD:<path>`, `git hash-object --no-filters <path>`, and `git hash-object <path>`; if raw hashes match HEAD but filtered hashes differ, treat it as phantom LFS-filter dirt. Stage only the intended paths and verify `git diff --cached --name-status` before commit.

## Inherited CI debt classification

When PR CI fails after a narrow additive PR:

1. Capture PR run/job IDs and failing test names.
2. Inspect the base branch/base commit CI run for the same workflow.
3. Compare exact failing tests and assertions.
4. Compare pass/fail counts. In this session, base was `3 failed, 1200 passed`; PR was `3 failed, 1345 passed`; the +145 passes exactly matched the new DI test suite.
5. Confirm the branch diff did not touch the failing test/source paths.
6. If the same failures existed on base, classify as `pre_existing_ci_debt`, not a current-slice regression.
7. Report carefully: “PR check is red from inherited trunk debt; DI slice did not add failures.” Never say “CI passed.”
8. User choices after classification:
   - post a PR comment documenting inherited debt;
   - open a separate trunk-CI repair checkpoint/PR;
   - proceed locally while leaving PR red;
   - merge only with explicit user approval and awareness of branch-protection policy.

## Stacked PR retarget after squash-merge

- When a lower stacked PR is squash-merged, do not simply retarget the next stacked PR to `main`: the merge-base can fall back behind the squash and bloat the diff with already-merged files. First update the upper branch so `origin/main` is in its ancestry, then verify `git diff --name-only origin/main...HEAD` matches the intended slice before retargeting.
- If the workflow only triggers `pull_request` on base branches `[main, dev]`, ordering matters: push/update the branch **after** the PR base is `main`, or the `synchronize` event may not match and no CI run will fire. A later `gh pr edit --base main` is an `edited` event and may not trigger default pull_request workflows. To recover without deploying, prefer a user-approved close/reopen over `workflow_dispatch` when dispatch inputs are deploy targets, or use an explicit owner-approved empty commit if timeline cleanliness matters less than avoiding close/reopen.
- After retargeting a stacked PR to `main` and/or pushing closure fixes, re-read the PR body before undraft. Remove stale stack/dependency text (e.g. `Depends on #4`), old test counts, and inherited-red-CI warnings; update current base/head SHA, green PR CI run, deploy-skipped context, Gemini/no-verdict disclosure, and merge/deploy warning. Treat stale PR body metadata as an undraft blocker until refreshed and grep-verified.

## Merge gate / deploy disclosure

- Before merging anything to `main`, inspect `.github/workflows/*` for `push` deploy jobs. In this repo, `ci-and-deploy.yml` documents and enforces: push to `main` runs tests, then deploys to BOTH dev and prod via SSM if configured.
- Treat merge-to-main as a deployment-authorizing action, not just a PR close. Stop and get explicit user approval after stating the deploy consequence in normal chat text.
- After an authorized main merge, verify PR state, new `origin/main` SHA, and the resulting `push` Actions run. Report test/dev/prod jobs separately, and never claim deploy success until the deploy jobs reach terminal `success`.
- For PR branch updates after trunk repair, prefer non-force merge of `origin/main` into the PR branch, then watch the new pull_request run. Pull-request deploy jobs should be skipped by workflow conditions; verify that rather than assuming.
- In stacked PRs, do **not** blindly pass `gh pr merge --delete-branch` when the merged PR's head branch is still the base branch of another open PR. Deleting that branch can force GitHub to retarget or close the stacked PR. Leave the base branch until the stacked PR retarget/undraft gate is explicitly authorized, then delete it as part of cleanup.

## Reviewer lane caveat

If Gemini/agy hits quota during a follow-up classification review, record it as a reviewer-dispatch blocker/no-verdict, not as approval. Codex approval plus primary-source CI evidence can support a report, but disclose Gemini quota blockage explicitly.
