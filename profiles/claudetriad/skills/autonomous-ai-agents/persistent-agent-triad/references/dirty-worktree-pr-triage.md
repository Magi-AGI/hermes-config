# Dirty worktree PR triage before push

Session pattern: a focused UI branch was locally committed while the Unity worktree still had unrelated modified/untracked files. The first commit looked scoped, but a pre-push triage found it was not self-contained because a committed file referenced classes that only existed in untracked local files.

## Trigger

Use this before pushing or opening a PR when:

- `git status` is dirty after the intended commit;
- the user wants unrelated local work left untouched;
- the branch includes Unity/C# UI wiring, `AddComponent<NewType>()`, new scripts, or generated `.meta` files.

## Control-room checklist

1. Prove what the PR branch contains, independent of local dirt:
   - `git diff --name-status origin/main...HEAD`
   - `git diff --stat origin/main...HEAD`
   - `git show --name-status HEAD`
   - `git diff --cached --name-status`
2. Triage remaining dirty files into explicit groups:
   - broader unrelated feature work;
   - package/project settings drift;
   - generated or line-ending noise;
   - design/reference artifacts.
3. Check that committed files do not depend on untracked files:
   - `git grep -n 'TypeName' HEAD -- <source-root>`
   - `git ls-tree -r --name-only HEAD -- <expected-file>`
4. For Unity/C# branches, specifically check:
   - new panel/component classes referenced by `AddComponent<T>()` or fields;
   - `.cs.meta` files for every added script;
   - whether package changes belong in a project dependency manager rather than `Packages/manifest.json`.
5. If a committed file references an untracked type, pause before push and route a narrow packaging fix through Claude: add only the missing source and `.meta` files, then re-check the branch diff.
6. Only push/open the PR after `origin/main...HEAD` is self-contained. A dirty local worktree can mask clean-checkout compile failures.

## Decision labels

- `safe_to_push_pr`: branch diff contains all source/meta dependencies; dirty files are unrelated and unstaged.
- `pause_for_cleanup`: branch needs a small packaging commit (missing source/meta dependency, omitted file, etc.).
- `blocked`: package/project settings drift is required for the branch but violates repo policy or lacks verification.

## Lesson from the session

A branch that passed live Unity smoke tests still was not PR-safe because the editor/worktree contained untracked panel files. Live verification is not enough; pre-push triage must verify a clean checkout of the committed diff.
