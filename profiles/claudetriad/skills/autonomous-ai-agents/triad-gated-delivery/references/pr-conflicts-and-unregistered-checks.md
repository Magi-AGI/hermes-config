# PR conflicts and unregistered checks

Use this when an agent-authored commit has been pushed and the PR is open, but `gh pr checks` says
`no checks reported`, `statusCheckRollup` is empty, or the PR shows `mergeable: CONFLICTING`.

## Lesson

An open PR with no checks reported is not green, and it is not proof that deploy jobs were skipped.
Treat it as unresolved until you have read back the PR's exact head OID, mergeability, and any
Actions runs for that head. A conflicting PR commonly registers no checks at all.

## Readback

```bash
BRANCH=$(git rev-parse --abbrev-ref HEAD)
PR=<number-or-url>

git ls-remote origin "refs/heads/$BRANCH"
gh pr view "$PR" \
  --json number,url,state,isDraft,baseRefName,headRefName,headRefOid,mergeable,statusCheckRollup \
  --jq '{number,url,state,isDraft,baseRefName,headRefName,headRefOid,mergeable,statusCheckRollup}'
gh pr checks "$PR" || true
gh run list --branch "$BRANCH" --limit 8 \
  --json databaseId,displayTitle,event,status,conclusion,headSha,url,createdAt,workflowName
```

Then compare:

- `headRefOid` equals the exact pushed commit, and `git ls-remote` shows the remote branch at it.
- Only count runs whose `headSha` is that same commit.

## What to do

- If `statusCheckRollup` is empty and no run appears for the exact head after a bounded poll, report
  `checks not registered`; do not imply pass, skip, or fail.
- If `mergeable` is `CONFLICTING`, stop and ask. Resolving it means fetch, a merge/rebase/cherry-pick
  choice, conflict edits, a new commit, test reruns and another push, none of which the push/open-PR
  go-ahead described. Propose the resolution plainly and ask one yes/no.

## Workflow trigger nuance

Read the workflow before speculating. With a trigger like:

```yaml
on:
  push:
    branches: [main, dev]
  pull_request:
    branches: [main, dev]
```

a feature-branch push alone does not start the push workflow; the PR event is the expected trigger.
If the PR stays conflicting and no checks register, the PR is open but blocked and unverified.

## Closeout wording

```text
PR #N is open at <sha>, but GitHub reports mergeable=CONFLICTING and no checks registered for that
head after bounded polling. No merge, rebase or conflict resolution was done. Recommend <plan>;
go ahead?
```
