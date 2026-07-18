# Dirty WIP branch before the next Unity UI slice

Use this when a Unity UI/control-room worktree contains a large dirty gameplay/HUD batch, but the user wants to continue from the current working state rather than stash or discard it.

## Pattern

1. **Triage first, read-only.** Prove whether the dirty files are one compile-coupled batch or independent noise. In the LedgeBoardGame case, `GameController.cs` hard-referenced untracked UI/board types, so a partial HUD fix could not be isolated from the batch.
2. **Ask/obtain explicit user direction before preserving WIP.** A branch+commit is a side effect and may include unreviewed or policy-sensitive drift.
3. **Create a WIP/current-state branch from the clean merge base.** Use a branch name that clearly says it is not merge-ready, e.g. `wip/<project>-current-<area>-state-cpNNN`.
4. **Stage deliberately.** If the user says to commit the dirty working state, stage the intended project subtree only, and exclude reference/import directories or unrelated repo-root artifacts unless explicitly requested.
   - Example: `git add -- LedgeBoardGame/`
   - Then verify: `git diff --cached --name-only | grep -v '^LedgeBoardGame/'` should be empty.
5. **Commit as WIP, not review-ready.** Commit body should say it preserves the current compile-coupled state, may include drift, excludes reference dirs, and is not PR-ready.
6. **Verify post-commit.** Check changed-file count, `git show --name-status HEAD`, remaining untracked files, and branch/HEAD.
7. **Continue next work from the WIP branch.** Create a feature branch from that WIP commit for the next fix, so the runtime state matches the Unity editor/MCP state while future commits remain path-scoped.

## Pitfalls

- Do not use `git add .` from repo root when reference folders like `kit-import/` are untracked; it can accidentally publish design handoff/source material.
- Do not describe the WIP commit as reviewed or merge-ready. It is a parking/current-state base.
- If package/ProjectSettings drift is included because the user asked to commit current state, label it as preservation, not dependency-manager approval.
- For the follow-up fix branch, still path-scope the actual fix commit and reviewers should distinguish base WIP from the new fix diff.

## Verification checklist

```bash
git branch --show-current
git show --name-status --oneline HEAD | sed -n '1,260p'
git show --name-only --format='' HEAD | sed '/^$/d' | grep -v '^<project-subdir>/' || true
git status --short --branch
```

If the only remaining untracked items are explicitly excluded reference/import directories, record that in the checkpoint.