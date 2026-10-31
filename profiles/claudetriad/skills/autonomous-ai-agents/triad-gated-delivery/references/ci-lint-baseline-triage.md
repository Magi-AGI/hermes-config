# CI red-but-narrow triage: default tasks and lint baseline debt

Use this when a reviewed, narrow PR fixes exactly what it set out to fix, but the repository's CI still shows red because of unrelated, pre-existing debt (commonly a `rake`/CI default task that chains lint across the whole repo).

## Check the actual CI command, not just your own targeted run

Before claiming CI readiness, look at the real workflow/default task path (`.github/workflows/*`, `Rakefile`, package scripts) and either run that exact command locally or say plainly that only a narrower check was run. Touched-file lint tells you "did this diff add new style debt," but it does not predict a repo-wide CI gate that runs lint across every file — those are different questions.

After a PR is open, classify check failures by their actual final-job cause, not by noisy intermediate log lines. For example, a test runner can print many "skip" lines that look like failures in a raw log, while the final summary shows zero real failures — read the summary, not just grep hits.

## Triage sequence for a red-but-narrow PR

```bash
gh pr view <PR> --repo OWNER/REPO --json number,url,state,isDraft,mergeable,mergeStateStatus,headRefName,baseRefName,headRefOid,statusCheckRollup,labels
gh pr checks <PR> --repo OWNER/REPO || true
```

1. Fetch the failed job's log and separate it into phases (e.g. test summary vs. lint summary vs. process exit code).
2. Inspect the `Rakefile`/workflow/lint config to understand exactly why the check fails (e.g. `task default: %i[spec rubocop]` means a passing spec run can still fail the overall task on repo-wide lint).
3. Run local no-cache lint both repo-wide and touched-files-only, and diff the touched-file offenses against your actual changed lines (`git diff --unified=0 origin/main..HEAD`). Don't claim your PR introduced an offense that already existed on the base commit.
4. Check branch protection read-only (`gh api repos/OWNER/REPO/branches/main/protection`) — "not protected" plus an "unstable"/non-blocking PR state means the red check is a visible policy concern, not a technical merge block.
5. While you're in the workflow files, note (but don't silently "fix") any workflow trigger drift, e.g. a push trigger still pointing at an old default-branch name.

## Recommendation shape when the PR itself is clean

If the PR achieves its narrow purpose and introduces no new lint debt:

- Don't broaden the reviewed PR to fix repo-wide lint as a drive-by.
- Don't run an autocorrect pass (`-a`/`-A`) on a behavior-sensitive repo just to turn CI green — autocorrect can change behavior.
- If a lint baseline is wanted, that's a separate follow-up: generate a baseline/todo config (e.g. `rubocop --auto-gen-config`), inherit it from the main config as a shrinking debt ledger (not a hand-extended allowlist), and only adjust workflow triggers (like a stale default-branch reference) once the baseline exists, so the branch doesn't go immediately red for a different reason.
- Expect small platform-specific offense-count drift (e.g. Windows vs. Linux line endings) to be normal; treat the CI platform's result as authoritative and handle residual platform-only offenses in a narrow follow-up rather than guessing at fixes locally.

## Surface the ordering choice, don't decide it silently

When a red-but-non-blocking check exists, there are two legitimate orders:
1. Merge the narrow, real fix now and land the baseline/lint cleanup afterward — gets the fix in sooner but leaves a red badge in history that should be explained.
2. Land the baseline cleanup first, then re-check the narrow PR for a green badge before merging it — cleaner optics, delays the real fix.

Recommend an order (usually option 1, with the badge explained in the PR). If the user already said to merge, proceed on the recommendation; otherwise ask once, plain yes/no.

## Report language

A good status line makes the distinction explicit, e.g.:

> "PR created and pushed. The RSpec failures it targets are fixed and green. The required check is still red because the default CI task also runs repo-wide lint, which has pre-existing debt unrelated to this change. Not merge-ready until that's handled separately (or the ordering choice above is made)."
