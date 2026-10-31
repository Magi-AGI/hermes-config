# Dirty/occupied worktrees: classification, hunk-only staging, and duplication checks

Use this when a repository already has pre-existing uncommitted work (yours or another agent's) and you need to make a narrow, approved change without disturbing the rest.

## Classify before touching anything

Treat a dirty worktree as occupied until proven otherwise. Do not branch-switch, stash, reset, clean, rebase, merge, push, or claim ownership of existing WIP while you're still figuring out what's there.

1. Build a mechanical evidence bundle first: `git status --short --branch`, HEAD/log, diff stat/numstat/name-status, a full patch artifact, and (for mixed files) a per-hunk inventory. Classify individual hunks, not just file paths, when a file mixes unrelated changes.
2. Separate the pending workstreams and name any hunk you can't confidently attribute to a workstream — surface those as an owner decision rather than guessing.
3. If a test suite is safe to run in the dirty tree, capture pre/post `git status` and report phases separately (e.g. a test suite can be green while a separate lint/build step is red — don't imply one clean phase means the whole gate is clean).
4. Keep the scope of any approved slice pure: don't fold in unrelated cleanup, config changes, or a broader implementation step just because you're already in the file.

## Preserving pre-existing WIP with a byte-identity manifest

When the dirty tree contains valuable work that must not be disturbed, don't just say "I didn't touch it" — prove it:

1. Before starting, capture branch, HEAD, the full `git status --short` listing, and file sizes/SHA-256 hashes for every dirty/untracked path.
2. Do all of your own work in a new worktree branched from the approved base, or via hunk-only staging (below) in place. Never run `git add -A`, `git add .`, `git commit -a`, `git stash`, `git reset`, `git clean`, `git checkout --`, `git rebase`, or `git merge` against the occupied tree.
3. At each checkpoint, recompute the manifest against the original checkout and report byte-identity (hashes still match) plus an unchanged status-list.

## Staging exact paths and ignored directories

Stage only the reviewed implementation/test/docs paths, never `git add .`/`-A` in a dirty tree. Exclude known unrelated binaries, generated artifacts, local settings, secrets, LFS/image dirt, and anything the user declared out of the package. Don't include a path merely because it is already tracked. For large packages, write a manifest of approved paths and stage from it:

```bash
git add path/to/file1 path/to/doc.md
# or: git add -A --pathspec-from-file=approved-stage-manifest.txt
git diff --cached --name-status   # assert no excluded or ignored-directory prefixes
```

An ignored directory is a packaging boundary, but git still stages tracked files inside it. Inventory it from both sides before staging, then exclude both tracked and untracked changes there unless the user put that directory in the package:

```bash
git check-ignore -v <candidate-path>
git diff --name-only -- <ignored-dir>/
git ls-files --others --exclude-standard -- <ignored-dir>/
```

If documentation inside an ignored directory should ship, move or summarize it into a non-ignored docs path first. After committing, check the commit with `git show --name-status --format='%H%n%s%n%b'`.

## Staging only the approved hunks

Never `git add <path>` when the approved change shares a file with unrelated dirty content — that stages the unrelated WIP too. Instead, use one of:

- carefully verified `git add -p`, hunk by hunk; or
- build an LF-only index patch from `HEAD` containing only the approved slice, `git apply --cached --check` it first, then `git apply --cached`; or
- for simple substitutions: read the `HEAD` blob, apply only the exact expected substitution, write it with `git hash-object -w`, and stage it with `git update-index --cacheinfo`.

Before committing, verify:
- `git diff --cached --name-only` matches exactly the approved file set;
- `git diff --cached --check` is clean;
- `git diff --cached --stat` / staged-diff excerpts show only the approved hunks;
- a grep confirms no forbidden files or added-line needles are staged.

After committing, verify `git diff --cached --name-status` is empty again and that `git status --short` still shows the original unrelated WIP as untouched/unstaged.

**Windows gotcha:** a patch file generated with CRLF line endings can fail `git apply --cached` against the (LF) index even when the same logical diff looks fine elsewhere. Write patch files with LF-only newlines.

**Testing in isolation:** when feasible, apply the same patch to a separate `HEAD`-based temp tree and run targeted tests there, so unrelated dirty-tree state can't mask or fake results. Run a clean-base baseline test too, so you can tell inherited failures from ones your change introduced.

## Reporting lint/test results honestly in a dirty or legacy tree

Scoped lint can be red even when the gate itself is acceptable — don't call it "clean" when it isn't. Parse machine-readable lint output and compare offense locations to your changed lines. Report three buckets separately:
- offenses on lines you actually changed;
- pre-existing offenses in files you touched but didn't change those lines;
- unrelated, off-scope offenses elsewhere in the repo.

Say plainly, e.g., "scoped RuboCop is red with one accepted line-ending caveat on the new file" rather than "lint clean."

## Investigation/design work doesn't imply permission to implement

When you're asked to investigate or design only, keep it non-mutating: collect evidence, propose the approach, and don't touch files. If the design concludes that implementation will necessarily require editing a file that's currently off-limits, say so plainly and ask for that file to be explicitly included before doing any implementation — don't treat "the design looks right" as authorization to start writing code.

## Verifying whether local commits already landed upstream (squashed PRs)

Don't rely on commit titles or a naive one-to-one mapping. A squashed PR can combine, split, or extend local commits so that tip file content differs from any single local commit.

1. Fetch read-only and identify the exact upstream squash/merge commits.
2. Compare collapsed `git patch-id` for your local commit range against the PR's squash range, not just commit subjects.
3. If an initial mapping looks off, widen or regroup the local range and recompute — a squash may bundle a small standalone commit with a larger follow-up lane.
4. Use file-content comparison at the PR tip as supporting evidence, but don't let later, unrelated upstream edits to a shared file invalidate an otherwise-exact patch-id match.
5. If asked to report before proceeding, do that — don't silently roll from "these are already upstream" into cherry-picking or re-deriving the rest.
6. Re-derive only what's genuinely missing, preserving any new upstream additions in the same region (e.g. keep both an upstream `require` and your own added `require` rather than picking one).
