# Git, PR, and CI Hygiene for Triad Code Slices

Read this when packaging a reviewed code slice out of a real (often dirty) worktree, re-triaging an
old WIP branch, retiring branches, merging PRs, classifying red CI, or preparing a fork/mirror or
private outbound handoff. Generic GitHub mechanics live in `github-pr-workflow` (branch/commit/PR/
CI/merge basics), `triad-gated-delivery` (approval envelope, exact staging, PR readback,
`gh pr checks` field quirks, merge-wrapper failures), `github-ci-gate-management` (label/aggregate
gates) and `github-repo-management` (clone/fork/remotes). This file keeps the triad-specific and
hard-won pitfalls.

## Authorization boundaries (applies to everything below)

- Local, reversible work proceeds without asking once reviewers clear: read-only snapshots, a local
  WIP branch, local commits on a feature branch, patch bundles, cherry-picks onto a new local branch.
- Real boundaries need one plain yes/no from the user with a recommendation: push/merge to a shared
  branch, force-push, branch deletion (local or remote), discarding/resetting uncommitted work,
  creating a public fork/repo or changing visibility, sending anything outbound, and any merge that
  triggers a deploy. A plain go-ahead ("yes", "go", picking an option) covers the scope that was
  described; nobody recites SHAs or phrases. Use `--match-head-commit <sha>` yourself as the
  mechanical guard.
- A go-ahead for one scope does not stretch to the next: "commit/push/open PR" is not merge;
  merge is not deploy/restart; a fork branch is not fork `main`; a private mirror is not an upstream
  issue/PR. When the next step is outside the described scope, ask once.
- Reviewer lanes are not owner gates: a waived lane is recorded as `waived/no_verdict`, never as
  approval; a live `changes_required` blocks packaging until Claude resolves it.

### Hermes Desktop consent blocks are authoritative

- A chat message like "I approve Claude to commit" is not the same as accepting the Hermes Desktop
  UI consent prompt. If a `terminal` call returns
  `BLOCKED: Command timed out without user response. The user has NOT consented to this action.`
  and says not to retry or route around it: stop the whole commit/push/PR workflow, report the exact
  gated command, keep the prepared packet and staging as-is, and ask the user plainly.
- Do not reroute through raw `git`/`gh`, another agent, or a Hermes-side commit path; that defeats
  the gate. After a fresh "try again", retry once; it succeeds only if the visible desktop prompt
  was actually accepted. If it blocks again, say the prompt still was not accepted in the UI and
  wait for a visible approval or a genuinely different non-destructive path.
- If Claude Code's own approval walls block its `git`/`gh` after it edited content, and the user's
  go-ahead already covered the scope, the orchestrator may finish only the mechanical steps (verify,
  stage, commit, push, PR, readback), with no substantive edits, and reports that split.

## Packaging basics for reviewers and commits

- `git diff`/`--stat` omit untracked files; reviewer packets embed untracked files (full contents or
  `git diff --no-index -- /dev/null <file>`). Label every diff's polarity (`main:` / `WIP:`).
- Exact-path staging and commit readback: `triad-gated-delivery`. Triad additions: never
  `git add .`/`-A` with untracked reference/import dirs (design kits, `kit-import/`) present; scan
  staged text for secrets/private notes; never stage, revert or explain away local agent settings
  (`.claude/settings.local.json`); keep lockfile/package/project-settings drift out of unrelated
  feature commits unless source-grounded as required.
- Windows phantom Git-LFS dirt on image/binary paths: compare `git rev-parse HEAD:<path>` with
  `git hash-object --no-filters <path>` and `git hash-object <path>`; raw hash equal to HEAD but
  filtered hash different = filter noise, not a change.
- Hard-excluded class/file names can appear in explanatory comments and trip a literal forbidden-
  symbol grep; reword comments to describe the convention instead of naming the excluded thing.
- If a packet allows Claude only `Bash,Read`, don't ask it to write the PR body with `Write`; allow
  `Write` for a temp file or have it use a heredoc / `gh pr create --body-file -`.
- A fixtures commit claiming synthetic data: scan the staged blobs (not the worktree) for the
  synthetic header and README statement.

## Dirty-worktree triage before starting a slice

1. Snapshot read-only: `git status --short --branch`, `git diff --stat`, `git diff --numstat`,
   `git ls-files --others --exclude-standard`.
2. Classify every dirty/untracked file: coherent compile-coupled feature batch; package/dependency
   drift; project/editor settings drift; generated asset noise; untracked reference/import dirs.
3. Prove compile-coupling before calling anything a clean slice: do tracked dirty files reference
   untracked types (`AddComponent<T>()`, field types, `git grep -n 'TypeName' HEAD -- <src>`)? If yes,
   the set is one landing/review unit; a partial land risks a non-compiling branch.
4. If the slice needs a clean build/render/screenshot environment, choose explicitly and say which:
   - commit the dirty state to a local WIP branch (nothing lost; preferred over stash);
   - a clean sibling worktree (clean git, but a bound editor/MCP tool may not be attached there);
   - stay in the dirty worktree with a path-scoped commit and recorded provenance (base commit,
     edited paths, what unrelated dirt exists, why it cannot affect the target output).
   Discarding or resetting the user's uncommitted work is destructive: one yes/no. If reviewers disagree
   about "clean worktree required", route it; don't silently average it away.

### Preserving dirty state as a WIP branch

- Branch from the clean base with a not-merge-ready name (`wip/<project>-<area>-state`), stage only
  the intended project subtree, and prove nothing else is staged:
  `git add -- <subdir>/` then `git diff --cached --name-only | grep -v '^<subdir>/'` (must be empty).
- Commit body says: preserves current compile-coupled state, may include drift, excludes reference
  dirs, **not PR-ready**. Verify with `git show --name-status HEAD` and `git status`.
- Build the next fix on a branch from that WIP commit (live tool state matches), but land it by
  cherry-picking just that commit onto a fresh branch from `origin/main`. Afterwards the WIP branch
  is provenance only.

### Pre-push self-containment

Live smoke in a dirty worktree does not prove the committed diff works on a clean checkout: a
committed file can depend on an untracked local file.
- Prove what the branch contains: `git diff --name-status origin/main...HEAD`, `git show
  --name-status HEAD`, `git diff --cached --name-status`.
- Check committed code doesn't reference untracked types (`git grep -n 'TypeName' HEAD -- <src>`,
  `git ls-tree -r --name-only HEAD -- <file>`), and that every new source file has its companion
  (`.meta`, generated stub) committed.
- Report one label: `safe_to_push_pr` / `pause_for_cleanup` (small packaging commit needed) /
  `blocked` (required drift violates policy or lacks verification).

### Dirty-WIP delta proof vs "forbidden files untouched"

On a branch with pre-existing dirty WIP and path exclusions, a forbidden file showing dirty after
the gate is not by itself a violation, and a clean-looking status proves nothing either. Make a
delta claim:
1. Before edits capture branch/HEAD, `git diff --cached --name-status`, full `git status --short`,
   target-file hashes, and a pre-edit diff of already-dirty files.
2. Compare pre/post status lines. Dirty before and after = pre-existing WIP, not a gate delta. If the
   only new line is an authorized new file, say exactly that.
3. Phrase it: "The repo still has pre-existing dirty WIP in `config.rb` and `server/tools/**`; they
   are not globally clean. The narrower claim: no delta from this gate relative to the pre-edit
   snapshots." Never "forbidden files are clean/untouched".
4. A post-review comment fix is a new final delta: smallest edit, rerun the affected checks,
   re-route to the blocking reviewer; grep helper-level docs for the same overbroad phrase.

## WIP-branch re-triage and the diff-polarity footgun

Use when an old WIP branch survives several PRs that already landed from it.
- The merge-base diff lies: `git diff main...old` (three dots) looks large because the merge-base
  predates the landed PRs. Always also run the residual tree-to-tree diff against today's main:
  `git diff --stat main old`, `--name-status`, `--summary` (two-dot form).
- **Polarity footgun:** in `git diff main old`, `-` lines are current `main`, `+` lines are the WIP
  branch. Label both sides `main:` / `WIP:` before classifying a single hunk. Real misread: a WIP
  removal was taken as "already removed on main" when main still had the code and the WIP branch was
  proposing the removal (an open design candidate, not a stale regression). Verify surprising claims
  by reading the live file on `main` (`git grep`, direct read) and check
  `git log --oneline <merge-base>..main -- <file>`. Have a second reviewer check the triage before
  any archive/delete advice; independent reviewers catch polarity and stale-vs-residual errors.
- Evidence bundle: open PRs, `git merge-base --is-ancestor <stale> main`, `git log --oneline` both
  ways, and saved `--name-status`/`--stat`/`--find-renames` patch of `main..<wip>`. "Diffstat
  unchanged since last triage" carries analysis forward only after checking intervening main history.
- Ask for a read-only classification of every residual: `obsolete_or_landed`,
  `residual_candidates`, `stale_or_reject` (would regress main or is unrelated drift),
  `recommended_next_slice`; or `needs design/playtest first`, `defer dead/unreachable`,
  `needs admin/dependency scope`, `needs more source discovery`.
- Dead code wording: not "zero references" but "constructed but functionally unreachable; no
  user-facing call site exists".
- **Main is authoritative** for already-merged fixes: a WIP file can hold a useful new hunk and a
  stale hunk that reverts a merged fix. Never restore or exclude the whole file; keep main's fix
  and re-derive only the new functional hunks on top of main.
- **Slice by hunk, not file** when several features share one orchestrator file: map orchestrator
  references to each new class first; each slice carries only the orchestrator hunks for its own
  classes; compile right after hunk staging, before visual/manual QA; require per-hunk attribution
  for mixed files.
- Disposition: a stale branch may be deleted only after a fresh ancestor/tree check. A WIP branch
  whose only value is future scaffold gets explicit options: (1) export a patch + tracking note
  (commit, paths) then delete; (2) keep with a sunset condition; (3) keep indefinitely with bit-rot
  disclosed. Deletion is the user's plain yes/no.

## PR scope: unrelated ancestry

A clean working tree and a reviewed staged diff can still ride an unrelated ancestor commit into
the PR. Before push, prove both scopes:
- working tree: `git status --short --branch --untracked-files=all`, `git diff --cached
  --name-status`, `git diff --name-status`, `git diff --check` (plus app/editor safe state if
  relevant: not compiling, no errors, no dirty scene, out of play mode);
- branch range: `git rev-list --left-right --count origin/main...HEAD` (first = behind, second =
  ahead), `git log --oneline origin/main..HEAD`, `git diff --name-status origin/main..HEAD`.
If unrelated commits appear, don't push silently: recommend a clean branch (`git switch -c <clean>
origin/main && git cherry-pick <reviewed>`, rerun both gates) over a disclosed mixed-scope PR, and
name any deliberately excluded commit. Report "working tree scoped" and "PR range scoped"
separately. Verify the opened PR with `gh pr diff --name-only`.

- Re-check ancestry against the actual delivery base when resuming a deferred slice; do not carry an
  earlier unrelated-commit count forward after other branches merge. Measure head-only commits with
  `git log <base>..HEAD`, verify ancestry, and separately inspect the tree delta. A preservation branch
  is not automatically a delivery branch, but shared ancestors are not newly introduced work.
- Audit reverted prerequisites before recommending a transplant: a base can contain the prerequisite
  commit in history while a later revert removed its helpers and tests. Inspect required symbols and
  blobs on the destination tree; replaying only recent modifying commits can leave undefined globals.
  Preserve the original tip and map candidate commits, prerequisite content, and evidence before choosing
  merge-resolution or a clean-base transplant; neither strategy is automatically safe.
- Inventory required tests as well as source paths in the prospective merge. When the destination
  deleted a file and the deferred branch left it unchanged since the common ancestor, Git can silently
  retain the deletion without a conflict. Use a non-checkout merge simulation and inspect its tree for
  every required path; bind any explicit restoration to the approved deferral scope and rerun tests on
  the actual resolved tree, because a conflict-free merge is not proof of feature or test preservation.
- Distinguish content classification from literal history after subtractive splits. A revert removes
  changes, not ancestor commits: report retained-family counts separately from `git rev-list --count
  <base>..HEAD`, and bind each receipt to its actual capture tip. An anchor preserves receipt ancestry;
  it does not make every earlier receipt a run against the anchor tip.

## Import-graph gate before concern-split commits

A concern split (fixtures / ingestion / retrieval / answers / export / eval) is not automatically
green or bisectable: if tests import a top-level bootstrap (`app.main`, Rails env, Electron main,
engine bootstrap), module-level imports force nominally separate concerns to land together.
- Before staging: build the import graph of changed + untracked files; find which tests import the
  bootstrap and what it pulls in; place each shared helper in the first commit that imports it. If
  the requested split fails the graph, stop and propose a revised split before staging.
- Shape that worked for a RAG app (`main -> routes -> {export, service}`, `service -> answers,
  vector_store`, `vector_store -> bm25/fusion -> answers.tokens`): fixtures; leaf ingestion; leaf
  answer helpers incl. shared tokens; leaf retrieval; leaf export; one atomic wiring + behavioral
  tests commit; independent smoke/eval runner.
- Call leaf-only commits **vacuously green**; behavioral proof lands in the wiring commit. Never
  create red intermediate commits or rewrite imports just to make history look granular; prefer
  fewer larger green commits.
- Run tests before and after packaging with the project venv and Hermes `PYTHONPATH` cleared
  (`env -u PYTHONPATH ./.venv/Scripts/python.exe -m pytest -q`). A validation worktree failing on
  Windows path length is disclosed and the checks rerun in the main worktree.
- A pre-existing tracked tree with real-looking data doesn't block closing a local commit range
  that never touched it, but it is a provenance blocker before any push/PR: audit the whole tracked
  tree and push target, not just the new commits. Log unrelated hardening finds as a separate slice.

## Branch retirement by tree-hash equality

`git branch -d` and `rev-list --left-right --count` are ancestry checks; they warn after squash or
cherry-pick even when the content is fully on main. Conversely, never delete because it "was
probably merged".
```bash
git fetch origin --prune
git rev-list --left-right --count origin/main...origin/<branch>
git diff --stat origin/main..origin/<branch>
[ "$(git rev-parse origin/main^{tree})" = "$(git rev-parse origin/<branch>^{tree})" ] \
  && echo tree_equal=yes || echo tree_equal=no
git log --oneline origin/main..origin/<branch>   # say where each unique commit's content lives now
```
Empty diffstat + equal tree hashes = no content delta. With the user's yes:
`git push origin --delete <branch>`, `git branch -d <branch> || git branch -D <branch>` (use `-D`
only after tree proof; report it bypassed a history-only warning), `git fetch origin --prune`, then
confirm both refs are gone with `git show-ref --verify --quiet`. `gh run list` returning `[]` is
"no runs reported", not "CI passed".

## Sequential PR merges and merge closure

- Readback and merge mechanics (including `gh pr merge` exiting nonzero only because the branch is
  checked out in another worktree) are in `triad-gated-delivery`. Triad additions: check file
  overlap between sequential PRs (`comm -12` of each `git diff --name-only origin/main...<b>`); on
  that cleanup failure delete only the remote ref (if okayed) and leave the other worktree alone.
- After PR A lands, PR B may show `mergeable: UNKNOWN` briefly; re-check. Watch each merge
  commit's main run to terminal (`gh run watch <id> --exit-status`) before the next merge.
- Verify post-merge from GitHub: merge commit's diff-tree equals the allowed files, main at the
  merge, feature refs gone if okayed. Claude writes the user-facing report from Hermes-verified facts.
- Claude `error_max_turns` after commit/push/PR is partial state: read back git and PR state before
  rerunning (see `persistent-agent-triad/references/claude-print-mode-recovery.md`).
- Tiny comment-only reviewer notes: no-tools Claude checkpoint + quick closure pass; no wider diff.

### Merge to main can be a deploy

- Read the workflow file for `push`-triggered deploy jobs before merging to a default branch. If a
  merge deploys, state that consequence plainly in the one yes/no.
- Report test/dev/prod jobs separately. A green deploy job may have taken a "not configured, skip"
  path: read its steps/log (for SSM, the command status and the script's fast-forward output) and
  say "job success, deploy steps skipped", never "deployed". PR-run deploy skips are expected.

### Stacked PRs

- After a lower PR squash-merges, merge `origin/main` into the upper branch and confirm its diff is
  only its slice before retargeting. Editing the base may not fire CI; push after retargeting (never
  dispatch a workflow with deploy-target inputs to force a run).
- Refresh the PR body before undrafting (stale "depends on #N", test counts, CI-red warnings).
- Don't delete a merged head branch that is still the base of another open PR.

## CI failure classification (no fake green)

Once GitHub CI fails, the failed log is the active red loop; a green local focused run does not
override it. Pull the exact signal (`gh pr checks`, `gh run view <id> --log-failed`), reproduce the
exact failing test locally, then classify before patching:
1. **Current-slice regression** -> narrow Claude writer packet, verify locally, review, push, watch
   the replacement run (`gh run list --branch <b>` finds it before `gh pr checks` attaches).
   Common shape: legacy tests rebind a method onto a stub lacking a class constant; fix with
   `getattr(self, "CONST", RealClass.CONST)`.
2. **Pre-existing trunk debt** -> compare against the base branch's run of the same workflow: same
   failing tests/assertions, PR diff doesn't touch their source, honest arithmetic (base
   `3 failed, 1200 passed`; PR `3 failed, 1345 passed` = unchanged debt plus 145 new passes from the
   PR's suite). Report "PR is mechanically red from inherited trunk debt; this slice added no
   failures", never "CI passed". Get a Claude checkpoint and reviewer pass, then the user picks: PR
   comment, separate trunk-repair PR, leave red, or merge knowing branch protection.
3. **Base drift / merge incompatibility** (often a schema/pin check) -> branch and base each green
   but the merge pairs the branch's old pin with trunk's newer files. Diagnose with `git merge-base
   HEAD origin/main`, `git log HEAD..origin/main`, and a scoped diff of the pinned files (protos,
   generated bindings, pin + its test). Treat it as a useful stop sign; confirm the required schema
   symbols still exist before promising a re-pin. Recommend merging `origin/main` into the branch +
   reconcile/re-pin commit; rebase + force-push on a reviewed branch is a boundary. One yes/no.
4. **Unvalidated infrastructure/bootstrap** -> `blocked` beats guessed workflow edits.
   For intermittent local failures, compare identical selections on base and candidate sequentially
   before attributing the differential to code or machine load. Count concurrent processes from the
   runner's actual scheduling unit, not its requested parallelism: a single-file run may occupy only
   one worker. A later green rerun establishes a subsequent pass, not the cause of the earlier failure;
   keep causal labels provisional unless independently reproduced.
5. **Approved descope** -> route the workflow change through Claude and reviewers, keep the real
   slice signal, add TODO/follow-up issue for skipped debt, rerun, and fix the PR body/test plan so
   it no longer claims disabled coverage.
- Never use `continue-on-error`, `|| true` or broad skips as fake-green substitutes for an
  owner-approved scope change; ask the user before disabling or removing jobs.
- A no-server smoke that imports the app can inherit an ambient `DATABASE_URL`; force a temp SQLite
  URL first. Restore tracked fixtures/databases dirtied by local runs before packaging.

### GitHub Actions polling and reporting

- `IN_PROGRESS`/`QUEUED`/`PENDING` with an empty conclusion is still active; complete only when
  every required check is terminal. `no checks reported` plus `statusCheckRollup: []` = "no checks
  configured/reported", neither failure nor pass.
- Packaging report (beyond the `triad-gated-delivery` PR-body checklist): remaining unrelated
  dirt named, per-job CI conclusions, each reviewer's actual verdict. PR bodies stay public-safe: no
  local paths, secrets, `.env` values, tokens, admin hostnames.

## PR regression salvage and dev-only rollback

When a PR mixes one valuable fix with a regression already deployed to a dev host:
1. Separate git state from deployed state (default-branch SHA, PR head/state). If main was never
   touched, only the dev deployment needs rolling back. "Roll it back" covers that, not closing the PR.
2. Before the host reset, block on unexpected tracked dirt; leave non-conflicting untracked files.
   A failed `git fetch` is survivable only if the target ref already sits at the approved SHA
   (report as a warning). Post-verify HEAD, dirty count, service state, health; save the evidence.
3. Salvage in a follow-up commit: revert only the regressed files to main's version, drop their
   tests/docs, keep the salvaged tests. Prove it: expected-empty diffstat for reverted files, grep of
   the PR diff for the removed concept, focused tests, `git diff --check`.
4. Push, wait for CI, refresh the PR title/body; state no main/prod mutation beyond the dev rollback.

## Patch bundles before risky continuations

- Before a risky continuation on dirty uncommitted work (broad writer packet, likely max-turns,
  out-of-band edits under review), save a full bundle of tracked and untracked changes:
  `git diff --binary > wip.patch` plus `git diff --no-index --binary /dev/null <untracked>` per new
  file (or a WIP commit on a local branch).
- Do not reset a green implementation merely to manufacture separate red-test and green-fix commits
  near a worker's turn limit. Preserve the pre-fix receipt as red-first evidence; use one coherent
  commit when commit separation is optional. If separate commits are required, first checkpoint the
  exact HEAD, staged/untracked inventory and restore sequence, save byte-preserving implementation
  copies outside temporary storage, and hash-verify them before reverting any source. Re-verify the
  restored committed blobs and focused tests before calling recovery complete, because interruption
  between the two commits can otherwise strand the only working implementation in scratch storage.
- If a timeout/partial run leaves the tree unexpectedly reset: check `git stash list` first, test
  with `git apply --check`, then send Claude a recovery packet that forbids destructive git
  operations and applies the bundle.

## Picking up a dirty patch from a handoff

When a handoff says an implementation draft sits uncommitted in a dirty repo, treat it as a patch
candidate, not shipped work:

- Read the handoff card/doc as the task source; record whether it says unstaged/uncommitted/undeployed.
- Inventory `git status --short --branch`, branch and HEAD; separate target files from unrelated dirty
  or untracked work. Size the patch from the target files, not whole-tree `git diff --stat`.
- Build the review artifact from tracked diffs plus `git diff --no-index -- /dev/null <file>` per
  untracked target file. Compare against a prior reviewed artifact by changed hunks, not headers.
- Spot-check the invariants the handoff names (safety checks, schema forwarding, client-only field
  stripping, logging privacy, every write path), rerun the focused specs, and call full-suite failures
  "inherited" only when prior evidence supports it.
- Claude authors the keep/revise/reset recommendation. "Keep" means the candidate may continue; any
  push, deploy or live smoke write beyond what the user okayed still needs their plain yes.
- If a validator strips lines before matching, check the exact rule before repeating reviewer shorthand
  such as "indent the examples".

## Disposable before/after patches for external bug reports

- From a clean tracked tree, capture the unpatched failure with only a temporary probe test, apply
  only the candidate fix, rerun the identical test. Any harness-only workaround is applied to both
  runs and never presented as part of the fix; stale build corruption (Windows PDB) is noise, rerun
  in a fresh target dir. Save logs, restore tracked files, confirm `git diff --stat` is empty.
- Say "same-harness before/after" only when the same test fails then passes; never claim an
  installed CLI is fixed unless that binary was rebuilt and retested.

## Private/public fork and mirror visibility

- Keep three scopes distinct in plans and reports: (a) hold / no outward action, (b) private or
  internal fork/mirror, (c) public upstream issue/PR. When told to hold, record it and stop; don't
  create a fork, remote, branch, mirror, issue or PR as an implied next step. Read-only preflight
  (remotes, branch status, upstream metadata, candidate repo existence, `gh` auth identity) is fine.
- A GitHub fork of a public repo is itself public and listed on upstream's fork list; for
  private-first preservation, a private mirror / clone-and-push repo fits better (loses some fork/PR
  convenience). Creating a public fork is a disclosure boundary even under a permissive license.
- Remote topology: `origin` = our repo (fetch + push); `upstream` = source, fetch only
  (`git remote set-url --push upstream DISABLED`); disable push on any other retained source remote;
  check `git remote -v` before every push. Never push while `origin` still points at upstream.
- Fork with `gh repo fork owner/repo --org ORG --remote=false --clone=false` so an existing upstream
  checkout is untouched, then clone deliberately. A post-push "create a pull request" hint is not a PR; confirm with
  `gh pr list --repo ORG/repo --head <b>` and `gh pr list --repo owner/repo --head ORG:<b>`.
- Promote fork `main` only if the user's go-ahead described the fork's main as the changed version;
  otherwise ask once. Verify fork HEAD/main/branch at the expected commit and upstream unchanged.
- Before the first push to a private downstream repo: confirm it is private with the intended
  permission, clean worktree, remotes; scan the tracked tree AND reachable history for dumps,
  backups, archives, large artifacts and credential-shaped literals; `git push --dry-run`. Unsafe
  history is never pushed, even privately: import the current tree only (`git archive HEAD | tar -x`
  into a fresh repo, one commit, rescan) and keep derivation as fetch-only `upstream`.
- Scan output never prints matched values: path, line, match class, length. `password` in source is
  a warning; private keys, API keys, DB URLs, dumps and backup histories are blockers.
- Report what did not happen (no upstream issue/PR, fork PR, upstream push, maintainer contact).

## Private outbound handoffs

Treat a developer handoff, defect note, issue draft or partner question as a reviewed artifact:
Claude authors, Codex/Gemini review, Claude resolves, Hermes verifies mechanically and saves, and
the user chooses recipient/channel before anything is sent.
- Author packet marked `LOCAL ONLY / UNSENT` (no sending, filing, public writes, repo edits,
  network or credential access) with evidence-class wording (`paper-reported`,
  `not independently reproduced`, `current status question`). Draft carries `status:
  draft_local_only_unsent`, `send_gate`, `source_ledger`, `not_included`; the resolution adds
  per-reviewer verdicts and `user_send_options: send as-is | edit recipient/tone | reproduce first
  | hold`. Reviewer packets carry enough anchors to review without chat history.
- Mechanical checks run on the send-ready message itself: local paths, secret patterns, long copied
  source text, unearned reproduction or "current release" claims, lane leakage, missing anchors.
  Scans flag good disclaimers ("we have not reproduced this"); inspect, don't delete them.
- Wording: evidence class in the subject; private-peer tone; attribute workarounds and figures to
  the source author; don't infer author motive.
