# Git Branch, Worktree, and Fork/Repo Visibility Hygiene

Scope: dirty-worktree/WIP-branch discipline (including the git-diff-polarity footgun and residual-tree-diff re-triage technique), PR scope/ancestry cleanliness, branch retirement via tree-hash equality, commit-consent gates, and private/public fork/mirror/downstream-repo visibility gating and cross-repo import cleanliness.

## Git branch and worktree hygiene

### Dirty-worktree triage before starting the next slice (canonical; merges 3 prior variants)

Use when a worktree has just landed a narrow PR/commit but still contains unrelated modified/untracked files, and the user wants to continue working (not necessarily stash/discard).

**Step 1 — Snapshot, read-only:**
```bash
git status --short --branch
git diff --stat
git diff --numstat
git ls-files --others --exclude-standard
```

**Step 2 — Classify every dirty/untracked file into groups:**
- a coherent, compile-coupled feature batch (files that reference each other)
- package/dependency drift
- project/editor settings drift
- generated asset noise
- untracked reference/import directories (e.g. design handoff material — never sweep these into a commit)

**Step 3 — Prove compile-coupling before picking a "clean" slice.** For each untracked file, check whether tracked dirty files hard-reference it (e.g. `AddComponent<NewType>()`, field types, `git grep -n 'TypeName' HEAD -- <source-root>`). If yes, treat the whole set as one landing/review unit — do not try to land only part of it; a partial land risks a non-compiling branch. A file is only safe to treat as an isolated "next slice" if it does NOT reference the dirty/untracked batch.

**Step 4 — If proceeding requires a clean render/build/screenshot environment, make the environment choice explicit** (do not default silently):
- stash/park dirty WIP, then restore later — cleanest git state, but mutates user WIP and needs explicit consent;
- use a clean sibling worktree — clean git, but a bound tool (e.g. an editor/MCP integration) may not be attached to that path;
- work in the original dirty worktree with a strict path-scoped commit and explicit provenance — acceptable only when the dirty batch doesn't affect the target surface/output and the tool's own console/state is otherwise clean.
Route the environment decision through reviewers if they disagree; don't silently average away a "clean worktree required" objection.

**Guardrails:**
- Never `git add .`/`git add -A` from repo root when reference/import folders (e.g. `kit-import/`) are untracked — it can publish design handoff/source material that was never meant to ship.
- Don't include package manifest/lockfile drift in an unrelated UI/feature commit; route package changes through the proper dependency-management workflow.
- If proceeding in a dirty original worktree, checkpoint the provenance explicitly: base commit, edited paths, description of the unrelated dirty batch present, and why it doesn't affect the target output.
- Stage/commit by exact path only; prove PR scope afterward with `git show --name-status HEAD` and `gh pr diff --name-only`.

**Sub-procedure A — Preserving the dirty state as a WIP branch** (when the user wants to keep working from the current dirty state rather than stash/discard it):
1. Triage first as above (read-only) to prove whether the dirty set is one compile-coupled batch.
2. Get explicit user direction before creating any branch/commit — this is a side effect and may carry unreviewed/policy-sensitive drift.
3. Create the branch from the clean merge base with a name that signals it is not merge-ready, e.g. `wip/<project>-current-<area>-state-cpNNN`.
4. Stage deliberately — only the intended project subtree, excluding reference/import dirs or unrelated repo-root artifacts unless explicitly requested:
   ```bash
   git add -- <project-subdir>/
   git diff --cached --name-only | grep -v '^<project-subdir>/'   # must be empty
   ```
5. Commit with a body that explicitly says: preserves current compile-coupled state, may include drift, excludes reference dirs, **not PR-ready**.
6. Verify: `git show --name-status HEAD`, remaining untracked files, branch/HEAD.
7. Continue the next fix on a new feature branch created from this WIP commit, so live tool state matches the branch while future commits stay path-scoped. Distinguish the WIP base from the new fix diff for reviewers.

Verification checklist:
```bash
git branch --show-current
git show --name-status --oneline HEAD | sed -n '1,260p'
git show --name-only --format='' HEAD | sed '/^$/d' | grep -v '^<project-subdir>/' || true
git status --short --branch
```

**Sub-procedure B — Pre-push self-containment check** (before pushing/opening a PR out of a dirty worktree):
A branch can pass live smoke-testing in a dirty worktree and still not be PR-safe, because a committed file can silently depend on an untracked local file that only exists in the dirty worktree. Live verification of a dirty environment is not proof the committed diff compiles/works on a clean checkout.

1. Prove what the PR branch actually contains, independent of local dirt:
   ```bash
   git diff --name-status origin/main...HEAD
   git diff --stat origin/main...HEAD
   git show --name-status HEAD
   git diff --cached --name-status
   ```
2. Triage remaining dirty files into: unrelated broader feature work / package-settings drift / generated or line-ending noise / design-reference artifacts.
3. Check that committed files don't depend on untracked files:
   ```bash
   git grep -n 'TypeName' HEAD -- <source-root>
   git ls-tree -r --name-only HEAD -- <expected-file>
   ```
4. For UI/component wiring specifically: check that every new component class referenced (e.g. `AddComponent<T>()`, field types) is actually committed, and that every added source file has its companion generated file committed too (e.g. a `.meta`/generated stub).
5. If a committed file references an untracked type, pause before push — route a narrow packaging fix (add the missing source + companion files), then re-check the branch diff.
6. Only push/open the PR once `origin/main...HEAD` is self-contained.

Decision labels for the report:
- `safe_to_push_pr` — branch diff contains all source/dependency files; dirty files are unrelated and unstaged.
- `pause_for_cleanup` — branch needs a small packaging commit (missing dependency file, omitted file, etc.).
- `blocked` — required drift (e.g. package/project settings) violates repo policy or lacks verification.

### WIP-branch re-triage: residual tree diff vs merge-base diff (+ the diff-polarity footgun)

Use whenever an old local WIP branch survives after several PRs have already landed from it, and the question is "what's left / is it safe to reuse or delete."

**Why a plain merge-base diff lies**: `git diff main...old-branch` (triple-dot, merge-base diff) still makes an old branch look large because the merge-base predates many already-merged PRs. Always ALSO run the **residual tree-to-tree diff** against current `main` (two-dot), which shows what the branch would *actually* change relative to today:
```bash
git diff --stat main...old-branch
git diff --name-status main...old-branch

# The more important residual comparison:
git diff --stat main old-branch
git diff --name-status main old-branch
git diff --summary main old-branch
```

**Critical polarity footgun**: for `git diff main old-branch` (two-dot form), `-` lines are current `main` and `+` lines are the old WIP branch. Do not classify any hunk until each side is explicitly labeled `main:` / `WIP:` in the packet or notes — reading this backwards produces real classification errors. Concrete example: a WIP removal of a feature was initially read as "already rejected/removed on current main," when in fact `main` still had the code and the WIP branch was the one proposing to remove it (a legitimate unresolved design candidate, not a stale regression). For any surprising claim, verify the live file directly on current `main` with `git grep`/a direct file read, not just the diff. Also check whether `main` has touched the file since the WIP merge-base:
```bash
git log --oneline <merge-base>..main -- path/to/File
```
Route the triage through a second reviewer before presenting branch-archive/delete advice — a second, independent reviewer is specifically good at catching polarity errors and stale-vs-residual misclassification.

**Fuller evidence bundle** for a formal re-triage:
```bash
git status --short --branch
gh pr list --state open --limit 20 --json number,title,headRefName,baseRefName,url,isDraft,mergeStateStatus
git branch --list --verbose
git rev-parse main origin/main <wip-branch> <stale-branch>
git merge-base --is-ancestor <stale-branch> main && echo stale_is_ancestor=yes || echo stale_is_ancestor=no
git diff --name-status <stale-branch>..main
git merge-base main <wip-branch>
git log --oneline main..<wip-branch>
git log --oneline <wip-branch>..main | head -30
git diff --name-status main..<wip-branch> > cpNN-main-vs-wip-name-status.txt
git diff --stat main..<wip-branch> > cpNN-main-vs-wip-diffstat.txt
git diff --find-renames --find-copies main..<wip-branch> > cpNN-main-vs-wip-full-diff.patch
```
Do not let "diffstat unchanged since prior triage" stand as proof by itself — it can justify carrying forward a prior analysis only after checking intervening `main` history and spot-checking files touched since then.

**Classification discipline**: ask the implementing agent/reviewers for a read-only checkpoint classifying every residual into explicit buckets, e.g.: `obsolete_or_landed`, `residual_candidates` (still potentially valuable and reachable), `stale_or_reject` (would regress current main or introduces unrelated drift), `recommended_next_slice` (one narrow next branch from current main); or a variant taxonomy: `already landed/obsoleted`, `viable small next slice`, `needs design or playtest first`, `defer dead/unreachable`, `do not touch without explicit admin/dependency scope`, `needs more source discovery`.

**Wording precision for dead/unreachable code**: if setup constructs an inactive object or calls an `Ensure*`-style method, don't say "zero references" — say **"constructed but functionally unreachable — no user-facing call site exists."** This avoids overclaiming (the code technically compiles/is referenced) while preserving the real conclusion (nothing can actually reach it at runtime).

**Branch disposition**: a stale feature branch is safe to delete only after confirming it is an ancestor of `main` with no unique content — re-run the ancestor check immediately before deletion. For a preserved WIP branch whose only remaining value is future scaffold code, don't keep it indefinitely by default; present explicit options: (1) export a patch/durable tracking note with commit SHA + relevant paths, then delete the branch; (2) keep with an explicit sunset condition tied to a future milestone; (3) keep indefinitely with bit-rot/clutter risk disclosed. Branch deletion always requires explicit user authorization.

**Slicing compile-coupled features by hunk, not by file**: when a large WIP batch adds several features through one shared orchestrator/entry-point file, map hard references from the orchestrator to each new class *before* proposing slices; slice by compile-coherent feature hunks (each slice includes only the orchestrator hunks referencing classes included in that same slice); run a compile check right after hunk staging, before any visual/manual QA; treat package/project-settings drift as excluded by default unless source-grounded as required; require per-hunk attribution for files with mixed unattributed hunks.

**Main-is-authoritative re-derivation rule**: a WIP file can contain both useful new hunks and stale hunks that would regress an already-merged PR. Never restore a whole WIP file wholesale as "still needed" or exclude it wholesale as "already landed" — the rule is *main is authoritative for the already-merged fix; re-derive only the needed WIP hunks on top of main*. Concrete example: a WIP UI file had a useful new subscription/layout hunk but also reverted an already-merged layout-control fix back to its old (broken) value — correct handling was neither "exclude the file" nor "restore the file," but "preserve the fix from main, and selectively re-derive only the new functional delta."

**Preserving dirty current state before continuing**: if the user wants the current working state kept, create a clearly-named local WIP branch from the current base and commit the *whole intended project subtree* there (e.g. `git add -- <project-subdir>/`, explicitly excluding root-level reference/import dirs). Label the commit WIP/not-PR-ready. Branch the next narrow fix from this WIP commit so the working state reflects the real current environment — but land the narrow fix by cherry-picking that one commit onto a fresh branch from `origin/main` for a clean one-file PR, keeping the WIP preservation branch separate. After the clean PR merges, treat the WIP branch as historical/provenance only unless the user explicitly wants to keep building on its runtime state.

### PR-scope gate: unrelated ancestry (distinct failure mode — clean working tree, dirty branch *range*)

Reviewer consensus over the current diff is not enough to prove PR scope — a branch can have a fully clean working tree and staged diff, yet still carry an unrelated ancestor commit in its history that would ride along into the PR.

Gate checklist before push/PR:
1. If relevant, prove the live app/editor is in a safe state (not compiling, no script errors, no dirty scene, out of play mode).
2. Prove working-tree scope:
   ```bash
   git status --short --branch --untracked-files=all
   git diff --cached --name-status
   git diff --name-status
   git diff --check
   ```
3. Prove branch-*range* scope (this is the check that catches unrelated ancestry that a clean working tree hides):
   ```bash
   git rev-list --left-right --count origin/main...HEAD
   git log --oneline origin/main..HEAD
   git diff --name-status origin/main..HEAD
   ```
4. If unrelated commits show up in `origin/main..HEAD`, stop and ask for the intended PR shape rather than silently pushing: either a disclosed mixed-scope PR, or a clean branch containing only the reviewed commit(s).
5. Clean-branch recipe:
   ```bash
   # commit the reviewed work first if not already committed
   git switch -c <clean-branch> origin/main
   git cherry-pick <reviewed-commit>
   # re-run branch-range, changed-file, diff-check, and app-safety gates
   ```
6. Reporting language: "working tree scoped" = local dirty set is scoped; "PR range scoped" = base-to-head commit/file range is scoped. If a clean branch deliberately excludes an unrelated commit, name that exclusion explicitly in the report.

### Import-graph gate before splitting a commit into "concerns"

A concern-based commit split (e.g. "fixtures / ingestion / retrieval / answers / export / smoke-eval") is not automatically a green, bisectable split. If tests import a top-level application/bootstrap object (`app.main`, a Rails environment, an Electron main process, a game-engine bootstrap, etc.), module-level imports can force several nominally separate concerns to land together. Do **not** create red intermediate commits, and do **not** rewrite source purely to make history look cleaner.

Required preflight before staging any split commits:
1. Build an import graph for changed + untracked files.
2. Identify which tests import top-level app/service/bootstrap modules.
3. Identify broad module-level imports reachable from that bootstrap path.
4. Decide which commits are genuinely behavior-tested vs. only leaf-module additions.
5. If the requested split fails the graph (i.e., tests exercising the "separate" concerns all transitively import one bootstrap module), stop before staging and get a revised split.

Worked example (QCellect RAG CP022): the desired 6-way split (fixtures, ingestion, retrieval, answers, export, smoke-eval) failed because most tests imported `app.main`/`app.service`, which pulled in the whole feature graph:
```text
app.main -> app.api.routes
routes.py -> app.export.markdown
routes.py -> app.service
service.py -> app.answers.*
service.py -> app.retrieval.vector_store
vector_store.py -> app.retrieval.bm25/fusion
bm25.py -> app.answers.tokens
```
Safe revised shape: (1) corpus/fixtures first, (2) leaf ingestion helpers, (3) leaf answer helpers incl. shared token utilities, (4) leaf retrieval helpers, (5) leaf export renderer, (6) one atomic wiring+behavior-tests commit for the broad top-level app/service/API import surface, (7) independent smoke/eval runner.

Reporting language: call leaf-only commits **vacuously green** if they pass only because nothing exercises them yet; say behavioral proof lands in the wiring/test commit; if a granular split stays contorted, recommend fewer larger green commits over many small red ones. Keep commit authorization local-only unless push/PR/remote/cloud is separately authorized.

### Branch retirement: prove tree-equality, not just ancestry

`git branch -d` and `git rev-list --left-right --count` are ancestry/history checks — they can warn even when the branch's *file tree* is already fully represented on `main` after a merge/cherry-pick/squash. Conversely, never delete a branch just because it "was probably merged" — require explicit tree/content proof.

Safe proof sequence:
```bash
git fetch origin --prune
git status --short --branch

git show-ref --verify refs/remotes/origin/<branch>
git show-ref --verify refs/remotes/origin/main

git rev-list --left-right --count origin/main...origin/<branch>
git diff --stat origin/main..origin/<branch>

if [ "$(git rev-parse origin/main^{tree})" = "$(git rev-parse origin/<branch>^{tree})" ]; then
  echo "tree_equal=yes"
else
  echo "tree_equal=no"
fi

git log --oneline origin/main..origin/<branch>
```
Interpretation: nonzero `rev-list --left-right --count` means history differs but is not automatically a content blocker; empty `git diff --stat` plus identical tree hashes (`^{tree}`) means there is no remaining file-content delta. Identify each unique branch commit and state where its content now lives on `main` (e.g. an equivalent cherry-pick/hygiene commit).

Deletion sequence after proof:
```bash
git push origin --delete <branch>
git branch -d <branch> || git branch -D <branch>
git fetch origin --prune
```
Only use `-D` after the tree-equality proof; in the report, say the deletion bypassed a non-ancestry (history-only) warning, not a real content warning.

Post-checks:
```bash
if git show-ref --verify --quiet refs/remotes/origin/<branch>; then echo remote_branch_present=yes; else echo remote_branch_present=no; fi
if git show-ref --verify --quiet refs/heads/<branch>; then echo local_branch_present=yes; else echo local_branch_present=no; fi
git status --short --branch
git rev-parse HEAD origin/main
```
If `gh run list` returns `[]`, report "no runs reported," not "CI passed."

### Sequential PR squash-merges with checked-out worktree branches

Lesson from an ai-server session merging two already-reviewed, green, mergeable PRs in sequence under explicit approval:

- `gh pr merge <A> --squash --delete-branch` can exit **nonzero purely because it can't delete the local branch** when that branch is checked out in a separate `git worktree` — the remote squash-merge itself still succeeds.
- After such a nonzero exit, do NOT retry and do NOT assume failure. Read back authoritative state first:
  ```bash
  gh pr view <n> --json state,mergedAt,mergeCommit,headRefName,baseRefName,headRefOid
  git fetch origin --prune && git rev-parse origin/main && git log --oneline --decorate -5 origin/main
  ```
- If the PR shows `MERGED` and `origin/main` advanced, classify the error as a branch-cleanup failure, not a merge failure.
- If branch deletion was approved, delete only the **remote** branch: `git push origin --delete <headRefName>`, verify with `git ls-remote --heads origin <headRefName>` (expect empty). Do not delete or touch the local worktree/branch unless separately authorized — that's a distinct filesystem mutation.
- After PR A lands, PR B can briefly report `mergeable: UNKNOWN` while GitHub recomputes mergeability against the new base — wait briefly and re-check; proceed only once it returns `MERGEABLE` with terminal/green checks.

Full procedure:
```bash
# 1. Re-verify each PR with authoritative state before merging
gh pr view <n> --json number,url,state,headRefName,baseRefName,headRefOid,mergeable,isDraft,statusCheckRollup
gh pr checks <n>

# 2. For related sequential PRs, check file-overlap/conflict risk
comm -12 <(git diff --name-only origin/main...origin/<branch-a> | sort) <(git diff --name-only origin/main...origin/<branch-b> | sort)

# 3. Execute the approved merge; on nonzero exit, read back state per above.

# 8. Watch the main-branch workflow to terminal state before the next merge
gh run list --workflow '<workflow name>' --commit <merge-sha> --json databaseId,status,conclusion,event,headBranch,headSha,url
gh run watch <run-id> --exit-status
```
Reporting distinction: a prod-deploy job can conclude `success` while its actual deploy steps were skipped after a config check — report that as "prod job completed; deploy steps skipped after config check," not "prod deployed."

### Git commit consent gate (Hermes Desktop)

A chat message like "I approve Claude to commit" is **not** the same as accepting the Hermes Desktop UI consent prompt. If a `terminal` call returns:
```text
BLOCKED: Command timed out without user response. The user has NOT consented to this action.
```
and the user says not to retry/route around it — stop immediately. Report the exact gated command and preserve the prepared commit packet/staging scope as-is.

If the user later sends a fresh "try again," retry **only once**, and expect success only if the visible desktop approval prompt was actually accepted. If the retry hits the same gate again, do not keep resubmitting the destructive command and do not fall back to a different (e.g. Hermes-side) commit path as a bypass — that defeats the gate. Tell the user the prompt still wasn't accepted in the UI, keep the packet available, and wait for either a visible UI approval or a genuinely different non-destructive path.

Commit-packet hygiene:
- Put the exact staged-file list in the packet handed to the committing agent.
- Stage with exact paths (`git add <exact paths>`), never broad `git add .`, especially in dirty repos with binary artifacts/local checkpoints.
- `git diff --cached --name-only` and `git diff --cached --check` before commit.
- Scan staged text files for secrets/private notes; skip binary workbook contents unless a dedicated privacy scan is in scope.
- After any claimed commit, verify: `git log -1 --stat --oneline`, `git show --name-only --no-renames HEAD -- <scope>`, `git status --short --branch -- <scope>`.

### Agent-led commit/push/PR with consent gates and "no checks" reporting

Workflow when a lead agent (e.g. Claude Code) is delegated the commit/push/PR step after review, and one reviewer lane is explicitly waived (e.g. for quota):
1. Read back current state before staging: `git status --short --branch`, `git diff --check`, `git diff --stat`, `git remote -v`, `gh repo view --json nameWithOwner,url,defaultBranchRef`.
2. Re-run the full reviewed merge gate immediately before commit (don't rely on an earlier review pass).
3. Stage exact reviewed paths only — avoid `git add .` in multi-repo/triad sessions.
4. Commit, push, open the PR, then independently verify:
   ```bash
   git status --short --branch
   git log -1 --oneline --decorate
   git branch -vv
   gh pr view --json number,url,title,state,isDraft,mergeable,statusCheckRollup,headRefName,baseRefName
   gh pr checks <number>
   ```
5. If `gh pr checks` exits nonzero with `no checks reported on the '<branch>' branch`, do **not** call that a failing CI run — treat it as "no checks configured/reported," and corroborate with `statusCheckRollup: []` from `gh pr view`.
6. Same Hermes Desktop consent-gate pitfall as above applies to commit/push/PR actions: on a hard `BLOCKED` terminal response, stop the whole workflow — do not reroute through raw `git`/`gh`, another agent, or a different command. Ask for fresh approval; retry only after a new approval message, and only continue if the retry itself returns success.
7. Reporting rules: say "no checks reported / no CI configured," never "CI passed," on an empty check rollup. Keep PR bodies public-safe — no local absolute paths, secrets, `.env` values, tokens, or admin hostnames. Record waived reviewer lanes explicitly as `waived_by_user`, never as an implicit approval.

### Disposable before/after patches for external bug reports

Use when a local audit already has enough evidence for an external maintainer report, and a small reversible patch/test can cheaply strengthen a plausible root-cause reading into a real before/after.

1. Start from a clean tracked tree — record `git status --short --branch`, `git diff --stat`, and the target commit. Leave pre-existing untracked context files alone (out of scope, don't delete).
2. Capture the unpatched control in the **same harness**: add only the temporary regression/probe needed to exercise the suspected failure, leave the suspected production line unchanged, run the narrow test, save the exact failing site/exit code/output.
3. Apply only the substantive candidate fix, keep the temporary test identical, rerun the same narrow test plus the broadest genuinely-available local suite. Don't claim more scope than was actually run.
4. If a local build dependency blocks the harness, a symmetric, explicit, harness-only workaround (e.g. removing an unrelated dev-dependency that pulls unavailable tooling) is acceptable **only if applied identically to both the unpatched and patched runs**, and recorded as local procedure only — never as part of the proposed fix.
5. Treat build-artifact corruption (e.g. a Windows linker/PDB error on stale incremental build state) as retryable toolchain noise, not code evidence — rerun in a fresh target/cache directory and don't count the first failure as a failing test.
6. Restore immediately: save logs/diffs/hashes first, then restore all tracked files touched by the disposable patch/test/workaround; verify `git diff --stat` is empty afterward.
7. Have the lead agent author the outward-facing update from the evidence; a separate verifier (e.g. Hermes) checks mechanically: no local paths in send-ready text, no credential-like strings, no cross-lane leakage, no overclaiming.

Wording guardrails for the external report:
- Say "same-harness crate-level before/after" only when the exact same temporary test fails before and passes after.
- Never say an installed CLI or end-to-end runtime is fixed unless that specific binary/path was rebuilt and re-tested.
- If a wider suite was blocked by local setup, say so explicitly and why — don't describe a blocked command as a product test failure.
- If a workaround was necessary for local compilation, state whether any passing tests actually depend on the removed/changed dependency.
- For external filing, attach only the clean reproduction, backtrace, substantive diff, temporary regression test, and scrubbed before/after logs. Exclude local workaround diffs and local toolchain-noise logs unless a maintainer specifically asks for them.

### PR CI failure: stub-bound-method regression (Python)

A focused local test suite can be valid for the implementation slice and still miss broader/legacy tests that exercise the same code through different object shapes. Once GitHub CI fails, **the failed CI log is the active red loop** until a replacement run is green — a green local focused run does not override it.

1. Pull the exact failing signal:
   ```bash
   gh pr checks <PR>
   gh run view <RUN_ID> --log-failed
   ```
   Record failing test path, test name, stack frame, exception.
2. Reproduce the exact failing test locally before editing:
   ```bash
   python -m pytest tests/path_to_failed_test.py::test_name -q
   ```
3. Check whether the failing test calls production code through a stub/fake object rather than a real instance. Common Python failure shape:
   - a production method gets rebound onto `_StubServer`, `_FakeApp`, or similar lightweight object;
   - the method reads `self.CLASS_CONSTANT` (or similar class attribute);
   - the real class has the attribute, the stub does not;
   - focused tests using real instances pass, broad CI raises `AttributeError` through the stub.
4. Fix with a source-compatible fallback rather than making the stub mirror every production attribute:
   ```python
   max_length = getattr(
       self,
       "ARCHIVED_RAG_MAX_LENGTH",
       WebChatServer.ARCHIVED_RAG_MAX_LENGTH,
   )
   ```
   This preserves per-instance override behavior on real objects while staying compatible with bound-method stubs.
5. Verify and package: exact failed test, nearest related focused tests, compile/diff checks, restore any tracked fixtures/databases dirtied by local runs, commit only intended files, push, watch the replacement GitHub run.

Pitfalls:
- Don't claim the PR is green from local focused tests once GitHub CI has failed.
- Local full-suite runs can carry OS/database/service noise — useful, but don't let unrelated local-environment failures obscure a clean targeted reproduction of the actual CI failure.
- After pushing a follow-up commit, GitHub may briefly show the old failed check or none at all — use `gh run list --branch <branch>` to find the replacement run, then `gh pr checks --watch` once it attaches.
- Deploy jobs skipped on PRs (vs. main) are not failures — report separately from test status.

## Fork, mirror, and downstream-repo visibility gating

### Private downstream repos derived from a public/source repo (not formal GitHub forks)

A private downstream repo is the right shape — instead of a formal GitHub fork object — when: the downstream project will diverge materially from upstream; the downstream repo must stay private; the source/upstream history may contain old dumps/credentials/operational artifacts; and the team still wants a fetch-only path back to upstream for future cherry-picks/comparison.

Recommended remote topology per downstream repo:
```text
origin   -> private downstream GitHub repo, fetch + push
upstream -> public/source GitHub repo, fetch only
upstream push URL -> DISABLED
```
Disable push URLs on any other retained local source remotes too. Verify with `git remote -v` before any push.

Pre-push gate before pushing to an empty private downstream repo:
1. Verify the GitHub repo exists, is private, and the authenticated actor has the intended permission.
2. Verify the local working tree is clean.
3. Verify `origin`/`upstream` remote assertions exactly.
4. Scan the **current tracked tree** for secret-like filenames, dumps/archives, generated upload paths, large artifacts, credential-shaped literals.
5. Scan **reachable history**, not just the current tree — old `database/backup.*`, `.sql`, dump, or credential-bearing commits can be absent from HEAD's tree but still upload on a normal first push.
6. Dry-run the push and confirm nothing would move: `git push --dry-run origin main:main` (record that no refs were updated).
7. Only ask for push approval once scans are clean or remaining warnings are understood and non-blocking.

If reachable history contains unsafe material, do **not** push full history even to a private repo — do a history-free clean initial import instead:
1. Create a fresh temporary/import repo.
2. Populate it from the current tracked tree only, e.g. `git archive HEAD | tar -x` (or an equivalent tracked-file copy).
3. Initialize a fresh `main` commit containing only the current tree.
4. Re-run the current-tree scans on the clean import.
5. Push the fresh `main` to the private `origin` only after explicit approval.
6. Preserve derivation by keeping/documenting the source repo as a fetch-only `upstream`, not by uploading the unsafe old commits.

Output hygiene for pre-push scan reports — never print matched secret values or raw matched lines; emit only: path, line number, match class, match length, optionally a hash of the matched bytes, and a context classification (source/doc/test/template). Treat a weak term like `password` appearing in source as a triage warning unless a real credential-shaped literal is present; treat private keys, API keys, database URLs, AWS keys, dump files, and backup histories as hard blockers until cleaned or replaced by a clean import.

### Hold / private-mirror / public-upstream: three separate gates

Use when a local audit/bug packet is complete but the decision to go public hasn't been made.

1. Default to hold-only when told to hold: record the decision in workstream state and stop — do not create a fork, issue, PR, branch, remote, mirror, or push as an "implied" next step.
2. Keep three gates explicitly separate in any plan/report: (a) hold-only/no outward action, (b) private/internal fork or mirror for preservation/experimentation, (c) public upstream issue or PR.
3. Only read-only preflight is safe before approval: inspect current remotes, branch status, upstream repo metadata, candidate org-repo existence, GitHub auth identity/scope. Do not run `gh repo fork`, `gh repo create`, `git remote add`, `git push`, or any issue/PR command until explicitly approved.
4. Explain the fork-vs-mirror visibility trade-off: a GitHub fork of a public upstream repo can itself be public/visible and may appear on upstream's fork list. If the intent is private-first preservation, a private/internal mirror or plain clone-and-push repo is usually the better fit (when org policy/permissions allow it), at the cost of losing some fork/PR convenience.
5. Keep upstream push-risk explicit — if `origin` still points at upstream with push configured, do not push there. A later fork/mirror should use a distinctly named remote (e.g. `magi`, `magi-agi`) and only after approval.
6. Scrub portable artifacts before any fork/mirror commit — the public/send-ready body should omit local absolute paths, credentials, and unrelated lane details, even if session-local packets kept them for internal use.

What to record: current decision status (e.g. `local_only_unsent_hold`); whether a candidate repo exists (phrase as a visibility observation, not proof of absence, since the authenticated context may simply lack visibility); whether the checkout has tracked diffs; the exact future approvals still needed before fork/mirror creation or upstream filing.

### Public org fork carrying local/downstream changes (fork → branch → optional main-promotion)

Use when explicit approval covers making a public/org-owned fork "our version of upstream with changes," while explicitly withholding approval for any upstream issue/PR.

Treat every step as its own gate — approval for one does not imply approval for the next: create fork/clone fork → commit changes in the fork → push fork branch → open fork PR → promote fork `main` → open upstream issue/PR.

1. Preflight source/target with read-only commands first:
   ```bash
   gh repo view owner/repo --json nameWithOwner,url,visibility,isFork,defaultBranchRef,licenseInfo,parent,pushedAt
   gh repo view org/repo --json ... || true
   ```
   Treat public fork visibility as an explicit disclosure gate even when the upstream license is permissive.
2. Create the fork without mutating an existing upstream-reference checkout — run from a neutral directory and avoid clone/remote side effects:
   ```bash
   gh repo fork owner/repo --org ORG --fork-name repo --remote=false --clone=false
   ```
   Verify with `gh repo view ORG/repo` and `git ls-remote`.
3. Clone the fork explicitly into a deliberate org-scoped path (e.g. `E:/GitHub/ORG/repo`). `origin` = the fork. Add `upstream` fetch-only and disable its push URL:
   ```bash
   git remote add upstream https://github.com/owner/repo.git
   git remote set-url --push upstream DISABLED
   ```
   Verify `git remote -v` before any push.
4. Apply changes on a named branch first, push only to fork `origin`, verify with `git ls-remote`. GitHub's post-push "create a pull request" hint is **not** proof a PR exists — verify explicitly:
   ```bash
   gh pr list --repo ORG/repo --head <branch> --json number,title,state,url          # expect []
   gh pr list --repo owner/repo --head ORG:<branch> --json number,title,state,url    # expect []
   ```
5. Only promote the fork's `main` (fast-forward local `main` to the verified branch, push only `origin main`) after a **second, separate** explicit approval — a branch existing on the fork does not itself make the fork "the changed public version." Verify fork `HEAD`, `refs/heads/main`, and the fix branch all match the expected commit, and that upstream `HEAD`/`main` is unchanged.
6. Record boundaries explicitly in the report: clone path, branch, commit, remote URLs, upstream-push-disabled state, test evidence, and — just as important — what did *not* happen: no upstream issue, no upstream PR, no fork PR (unless one was opened), no wiki/archive write, no author/maintainer contact, no push to upstream.

Full verification checklist:
```bash
git status --short --branch
git remote -v
git rev-parse HEAD origin/main
git show --stat --patch HEAD
git ls-remote https://github.com/ORG/repo.git HEAD refs/heads/main refs/heads/<branch>
git ls-remote https://github.com/owner/repo.git HEAD refs/heads/main
gh pr list --repo ORG/repo --head <branch> --json number,title,state,url
gh pr list --repo owner/repo --head ORG:<branch> --json number,title,state,url
```
If a crate/test workaround was needed to run tests locally, record it only as a verification caveat and confirm it was restored/excluded from the committed diff.

**Claude `error_max_turns` closure pitfall:** a coding agent can hit its max-turn limit after leaving the repo in a useful — or even fully complete — state. Do not blindly rerun the writer. Recovery sequence:
1. Inspect actual git state: `git status --short --branch`, `git log -1 --oneline --decorate`, `git diff --stat`, `git diff --cached --stat`.
2. If a commit landed, verify `git show --stat --patch HEAD` and rerun the relevant tests independently (from the orchestrator, not by trusting the agent's claim).
3. If temporary workaround files are still dirty, resume the same agent session with a cleanup-only continuation rather than restarting the whole task.
4. If the repo state is already correct and verified, ask the agent for a closure/checkpoint message rather than redoing the implementation.
5. If invoking a no-tools agent mode (e.g. `claude -p --tools ""`), do not ask it to read a packet path — no tools means no `Read`, so inline the verified evidence directly in the prompt instead. If file access is actually wanted, allow `Read` and pass the packet path.

(Narrower variant, same underlying mechanics — e.g. an AGI-26 Lane 1 Hyperon investigation with a small library precedence fix: frames the same fork/clone/branch/push work as five separate, non-implying gates — create fork/clone fork; commit changes in fork; push fork branch; open fork PR; open upstream issue/PR — worth keeping as an explicit checklist framing even though the mechanics are identical to the procedure above.)

### Private outbound handoff (external bug report / developer note) — triad review loop

Treat a private outbound message (developer handoff, defect note, issue-filing draft, partner-facing technical question) as a gated artifact, not a casual summary — like a mini release: one agent authors the substantive message, one or more independent reviewers check it, the author resolves review notes into a final local draft, a verifier checks it mechanically and saves the artifact, and the user must explicitly choose the recipient/channel (or a reproduce-first/hold option) before anything is sent.

Packet sequence:
1. **Source packet to the author agent** — include source metadata, exact anchors, current boundaries, desired marker schema; mark `LOCAL ONLY / UNSENT` at the top; explicitly forbid sending, public/card writes, issue filing, repo edits, network access, and credential inspection unless specifically approved; require evidence-class wording such as `paper-reported`, `not independently reproduced`, or `current status question`.
2. **Draft marker** — a structured block (`status: draft_local_only_unsent`, `send_gate: ... approval required before any send`, plus `draft_message`, `source_ledger`, `review_focus_for_...`, `not_included` sections).
3. **Reviewer packet** — give reviewers the draft plus enough source anchors to check it without relying on chat history; ask for exact review-verdict blocks; focus review on evidence attribution, tone, lane isolation, privacy, current-version overclaims, and whether technical identifiers survived intact.
4. **Final resolution marker** — records `reviewer_verdicts` per reviewer, restates the send gate, and offers explicit `lake_send_options: send as-is | edit recipient/tone | reproduce first | hold`.
5. **Finalizer step** — save a clean artifact with the send-ready message, source ledger, review resolution, and options; update state with reviewer verdicts and the explicit send gate; verify the repo status if a repo was supposed to remain untouched during drafting.

Mechanical safety checks — run these on the **send-ready message itself**, not only the internal bundle (the internal bundle may intentionally reference local artifacts): local absolute paths and extraction-artifact filenames; secret-value patterns and credential words implying real values; copied long body/source paragraphs (attribution risk); claims of independent reproduction when none occurred; assertions about current HEAD/current release that weren't actually checked; unrelated lane leakage; missing source section/page/DOI anchors; missing an explicit send gate. Note: naive scans can false-positive on *desirable* disclaimers like "we have not reproduced this" — inspect those hits manually rather than deleting the disclaimer.

Wording lessons (from a conference-runtime-defect handoff):
- Put the evidence class in the subject line itself, e.g. "paper-reported `<version>` runtime issues, current status question."
- Use a private-peer tone — "passing along a pointer" rather than "filing a bug report at you."
- Attribute workarounds to the source author unless maintainers confirm they're current practice.
- Preserve implementation-qualification order: source/artifact exists → reported results came from the stated validation tier → native/current execution remains ongoing or unverified.
- Avoid over-inferring author motive — prefer "the runtime-status section identifies these issues as affecting native execution" over "the author cites this as the reason," unless the source explicitly says that.
- Keep artifact-size or similar context only when reviewers agree it helps, and label it as the source author's figure, not your own measurement.
