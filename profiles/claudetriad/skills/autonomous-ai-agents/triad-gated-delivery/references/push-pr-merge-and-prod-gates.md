# Push/PR prep, merge, and production-deploy gates

Use this once a triad-reviewed change is ready to move from local commits toward push, PR, merge, and (eventually) production. Pairs with `dirty-worktree-and-hunk-staging.md` when the source branch itself is dirty or diverged, and with `reviewer-verdict-validation-and-transport.md` for how to validate the reviewer sign-off that gates each step.

## Prep evidence to capture before asking to execute

```text
git status --short --branch
git branch --show-current
git rev-parse HEAD
git log -1 --oneline --decorate
git remote -v
git fetch origin main
git rev-parse origin/main
git merge-base HEAD origin/main
git rev-list --left-right --count origin/main...HEAD
git log --oneline --decorate --no-merges origin/main..HEAD
git diff --name-status origin/main...HEAD
git diff --stat origin/main...HEAD
git diff --check origin/main...HEAD
git rev-parse --abbrev-ref --symbolic-full-name '@{u}' || echo no_upstream
git ls-remote --heads origin <branch>
gh pr list --repo <owner>/<repo> --head <branch> --state all --json number,state,title,headRefName,baseRefName,url,mergeStateStatus,isDraft,updatedAt
```

Label both diff conventions when reporting: `origin/main..HEAD` (tip-to-tip net diff) vs `origin/main...HEAD` (GitHub's PR-style merge-base diff). If either view shows unrelated commits mixed in, the branch isn't a clean, narrow delivery candidate yet — say so before proposing a push/PR.

A prep step only inspects local state and refreshes remote-tracking metadata. It does not push, open a PR, merge, deploy, restart, or touch wikis/MCP/other repos. State that scope plainly before starting; a plain "go ahead" authorizes exactly that stated scope.

## Packet content to ask the implementing agent for

- Whether the branch is structurally ready (clean range, no mixed-in unrelated lanes).
- Intended PR scope and whether commits should be bundled or split.
- Draft PR title/body (see "keep PR bodies public-safe" below).
- Test evidence, with fresh-vs-carried-over test runs clearly separated.
- Any tests that must be rerun immediately before push.
- What the next step will and won't do.

## Execution: re-check the base immediately before mutating

The first step of any push/PR/merge execution is to re-fetch and compare the exact base SHA against what was reviewed. If it moved, abort before running expensive tests, before `git push`, and before `gh pr create` or `gh pr merge` — don't spend an expensive test run "for the record" against a base that's already stale. After aborting:

- verify no side effects (local status/HEAD unchanged, no new remote branch, no new PR);
- report which steps were skipped and why ("the DB-backed suite was not run because the base-moved abort fired" beats silence);
- ask for a fresh, separate go-ahead for a rebase/refresh step rather than reusing the original push/PR approval.

### Refreshing a reviewed branch onto a moved base

1. Compare the upstream delta and the branch's own delta against the old base; check for path/subsystem overlap.
2. If there's overlap, treat it as a scope question to report, not something to resolve unilaterally.
3. `git merge-tree --write-tree origin/main HEAD` (or the reviewed branch) to check for conflicts before touching anything; a nonzero result or conflict markers is a stop condition.
4. If clean, make a backup ref of the pre-rebase HEAD, rebase locally, rerun the relevant tests against the new HEAD, and route the refreshed diff back to reviewers — the base changed, so the reviewed diff changed.
5. Push/PR still needs its own fresh execution gate afterward.

## Skipped checks are not passing checks

A workflow run with overall conclusion `success` can still contain skipped jobs or skipped steps (path filters, label gates, `if: false`, a missing config variable). Before treating CI as green:

- `gh pr view <PR> --json statusCheckRollup,mergeStateStatus,mergeable`
- `gh run view <RUN> --json jobs` and read individual job/step conclusions, not just the run conclusion
- check both repo-level and org-level Actions variable *names* (never print values) when a workflow's behavior depends on one being present/absent

Report configured skips as skips, not as pass evidence, and keep local/manual test evidence clearly labeled separately.

## Merging

Before merging, re-check remote `main` and the branch head against expected SHAs; verify the PR is open (not draft), has the expected head/base, is mergeable, and has no failing/pending required checks (classify any skipped ones as above). Merge with only the approved method — don't pass a branch-deletion flag unless deleting the branch was itself approved.

After merging: fetch and read back `origin/main`; confirm the merge SHA is now an ancestor; read back PR state, merge commit, and the post-merge CI run; and state plainly that no deploy, restart, or other mutation happened as a side effect of the merge itself.

### Merging more than one PR in sequence

- Simulate merge order first with `git merge-tree --write-tree` (optionally chained through a scratch `git commit-tree`) to prove PRs don't conflict with each other, without touching `main`.
- Merge one at a time. After each merge, wait for that exact merge commit's CI/deploy run to finish before merging the next one, so failures are attributable.
- Clean up any scratch worktrees afterward so later status output doesn't show misleading staged merges.

```bash
MERGE_SHA=$(gh pr view <pr> --json mergeCommit --jq '.mergeCommit.oid')
RUN_ID=$(gh run list --branch main --limit 20 --json databaseId,headSha,event,workflowName \
  --jq ".[] | select(.headSha == \"$MERGE_SHA\" and .event == \"push\") | .databaseId" | head -n1)
gh run watch "$RUN_ID" --exit-status
gh run view "$RUN_ID" --json jobs,databaseId,url,status,conclusion,headSha
```

## "Continue" after opening a PR is not merge approval

Treat a generic "continue" or "go ahead" after a PR is created as a request to refresh readiness state, not as merge authorization — merging changes `main` and can trigger deploys. Before asking for that separate go-ahead:

- refresh PR state, head/base SHA, merge-base, `mergeStateStatus`, `mergeable`, check rollup, and any deploy-relevant config variable's presence/absence (names only);
- state plainly what merging to this branch actually triggers (e.g. "merging to main here also kicks off a dev deploy; the prod path is coded but should no-op because `<VAR>` is absent — I'll re-check that immediately before merging and stop if it's present");
- describe the abort conditions in plain language rather than requiring a magic phrase: e.g. "I'll stop if the base moved, if checks regressed, or if that deploy variable shows up — otherwise this only merges the PR, nothing else."

Only merge, deploy, restart, or force-push actually warrant asking the user to confirm back the specific action in their own words — routine prep/push/PR-open steps do not.

## Packaging commits from a dirty worktree for delivery

When the reviewed commits live in a worktree that also has unrelated dirty content, stage and commit only the reviewed paths (see hunk-staging file for mechanics), then verify `git diff --cached --name-status` equals exactly the expected file set before committing. Keep unrelated dirt (build artifacts, unrelated WIP, large binaries) out of every status/diff/check command you run and out of the eventual commit.

## Keep PR bodies public-safe

Before `gh pr create`, scan the generated body for local absolute paths (`C:/Users/...`, `E:/GitHub/...`, `file:///`) and strip them. It's fine to mention commit hashes, test counts, and known inherited failures.

## Production is a separate, later gate

Opening or merging a PR does not put anything on production. If the user wants a fix confirmed on production, check all three layers separately and don't assume one implies another:

1. Local branch/source state.
2. `origin/main` on GitHub.
3. The live production host's actual source.

Read-only production checks are usually enough — `git status --short --branch`, `git rev-parse HEAD`, `git log -5 --oneline --decorate`, `git cat-file -e <commit>^{commit}` for a candidate fix commit, `git cat-file -e HEAD:<path>` for a new file, and scoped marker greps. Don't read secret-looking files just because `git status` surfaces them — listing names is enough. If the repair isn't on production, runtime/DB probes aren't needed to answer "is it on prod" — just report that merge and deploy are separate states, and flag if deploying current `main` would carry along other, unrelated PRs.

Production deploy/readback prep should start with a read-only inventory (how far behind is prod, what would this deploy actually bring). If prod is behind by more than the intended fix, report the full jump and ask whether to deploy current `main` or work out a narrower path — don't jump straight to a deploy approval ask.

## Post-merge / post-deploy readback

```bash
gh pr view <PR> --json state,mergedAt,mergeCommit,statusCheckRollup,headRefOid
git ls-remote origin refs/heads/main
gh pr checks <PR>
gh run view <run> --job <job> --log-failed   # only if something failed
```

When comparing failures, use exact failure headers/spec locations rather than noisy trace lines, and compare against a clean-base baseline run so you can tell "already broken before this change" apart from "this change broke it." A run with many skip-style log lines (e.g. `INTEGRATION_TEST` skips) is not the same as an actual failure — check the final summary line count.
