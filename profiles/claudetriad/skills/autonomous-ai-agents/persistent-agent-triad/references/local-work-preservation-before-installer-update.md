# Local work preservation before installer/update jobs

Use this when a self-updater, installer, bootstrap script, or auto-reclone process may rewrite a local Git repository that contains valuable unpushed work.

## Goal

Get every local-only change onto a remote controlled by the user before running the updater. A disk backup is useful but not enough; the durable target is a fork/private remote plus named branches.

## Safe sequence

1. **Inspect without mutating**
   - `git status --short --branch`
   - `git remote -v`
   - `git branch --list '<prefix>/*' 'preserve/*' -vv`
   - `git stash list --date=local`
   - `git log --oneline --decorate --max-count=12`

2. **Fetch, do not merge**
   - `git fetch origin --prune`
   - This normalizes stale ahead/behind counts without changing the worktree.
   - Re-check `git rev-list --left-right --count origin/main...HEAD` and local commits.

3. **Create a pre-preserve branch**
   - `git branch backup/pre-preserve-$(date +%Y%m%d-%H%M%S) HEAD`
   - This gives a named local pointer to the pre-preservation base.

4. **Secret-oriented scan before committing**
   - Scan modified + untracked files for obvious secrets: private keys, GitHub tokens, API-key literals, URL credentials, high-entropy long strings.
   - Expect false positives in tests/docs (`sk-ant...`, `sk-or...`, placeholder tokens, function names). Inspect and classify; do not publish live secrets.

5. **Commit the dirty worktree as preservation WIP**
   - `git add -A`
   - `git diff --cached --check`
   - `git commit -m "wip: preserve <scope> work" -m "Local preservation commit before installer/update risk. Not PR-ready; preserve first, split/review later."`
   - A preservation commit is allowed to be broad; it is not the eventual PR shape.

6. **Preserve important stashes as branches without dropping them**
   - Prefer `git branch preserve/<name> stash@{N}` over `git stash branch` when the goal is preservation, because `stash branch` may drop the stash on success.
   - Keep existing stash entries until remote branch push is verified.

7. **Fork/add remote and push named branches**
   - `gh repo fork OWNER/REPO --remote --remote-name fork` may create/confirm a fork without adding the remote in some flows. Verify with `git remote get-url fork`; if absent, add it explicitly.
   - `git remote add fork https://github.com/<user>/<repo>.git`
   - Push current WIP, local-only feature branches, and stash-preserve branches:
     `git push -u fork branch-a branch-b preserve/name`

8. **Verify remote heads**
   - `git ls-remote --heads fork branch-a branch-b preserve/name`
   - `git status --short --branch`
   - `git fsck --connectivity-only --no-dangling`

## Config outside the repo

If the session also changed user config outside the Git repository, note it separately. Do not push such config to a public fork; it may contain secrets. If the user wants versioning, use a private config repository or encrypted backup.

## Reporting checklist

Report:

- local preservation commit SHA;
- fork remote URL;
- pushed branch names and remote head SHAs;
- stash-preserve branch SHA;
- whether the worktree is clean;
- config files that remain outside repo coverage;
- any remaining reason not to run the installer/update.
