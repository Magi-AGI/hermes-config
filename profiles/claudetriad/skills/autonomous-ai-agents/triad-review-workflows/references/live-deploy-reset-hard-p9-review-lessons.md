# Live deploy runbook review lessons: `reset --hard`, live-only files, and proof wording

Use this reference when reviewing or drafting live-server deploy runbooks that update an existing dirty worktree with a destructive Git operation.

## Trigger

A live deploy plan uses `git reset --hard <target>` or an equivalent destructive tree rewrite on a server that has:

- tracked local WIP;
- untracked live-only files;
- ignored live-only files (`.env*`, bundle/vendor dirs, runtime dirs, generated assets, secrets);
- service scripts or config files outside the repo's intended tracked set.

## Lessons

### 1. `reset --hard` clobber risk is not limited to tracked dirt

`git reset --hard TARGET` can overwrite an existing worktree file when `TARGET` tracks that path. This matters for files that are currently untracked or ignored on the live host.

Do not rely on `git status --porcelain -uall` alone:

- `-uall` expands untracked directories, which is necessary for untracked closed-set checks.
- But it excludes ignored files entirely.
- A plan that protects only untracked paths can miss `.env.production`, `.bundle/config`, `vendor/bundle`, `log/`, `tmp/`, generated assets, etc.

### 2. Model clobber risk using `NEW_TARGET_TRACKED`

For protected root checks, use:

```bash
NEW_TARGET_TRACKED=$(comm -13 \
  <(git ls-tree -r --name-only "$LIVE"   | sort) \
  <(git ls-tree -r --name-only "$TARGET" | sort))
```

Reasoning:

- Paths tracked at `LIVE` are normal source paths governed by the tracked-dirt guard (P2).
- Paths not tracked at `LIVE` but tracked at `TARGET` are the paths that can convert live-only untracked/ignored material into tracked content.
- Checking raw `TARGET` paths under protected roots can false-HALT on files tracked at both commits (example: `tmp/.keep`).

Use boundary-safe matching for protected roots:

```bash
under_root() {
  printf '%s\n' "$NEW_TARGET_TRACKED" \
    | awk -v r="$1" 'BEGIN{n=length(r)} NF && ($0==r || substr($0,1,n+1)==r"/")'
}
```

This avoids prefix false positives such as root `log` matching `logger/foo.rb`.

### 3. Closed-set P9 pattern

A robust destructive-reset guard should have three layers:

1. **Untracked closed set**: `(live untracked paths) ∩ NEW_TARGET_TRACKED` must equal the exact allowlist.
2. **Ignored roots**: for every live ignored root, `under_root(root)` with the allowlist subtracted must be empty.
3. **Explicit protected roots**: for known sensitive/live-only roots (`.env.production`, JWT PEMs, service scripts, `.bundle`, `vendor`, generated public assets, `log`, `tmp`, etc.), `under_root(root)` with the allowlist subtracted must be empty.

Keep allowlists literal and tiny. If anything unexpected appears, HALT and route a decision packet rather than relaxing live.

### 4. Separate advisory precheck from authoritative execution guard

If the live server does not yet have the target commit, a server-side P9 dry run requires `git fetch`, which writes `.git` metadata and is not read-only.

Safer pre-approval pattern:

- Live side: collect only read-only server metadata (`git status --porcelain -uall`, `git status --porcelain --ignored`, `git rev-parse HEAD`, hostname).
- Target side: use a trusted local clean worktree that already has the target commit to compute target/live tracked path sets.
- Compute the advisory intersection in the control room.

Make clear that this is advisory only. The authoritative P9 must rerun on the server after the approved fetch and immediately before `reset --hard`.

### 5. Name metadata-writing fetch as a mutation

If `git fetch` is required on the live server, do not call the step read-only. Put it inside the explicit mutating approval gate and name it in the user approval text.

### 6. Do not overclaim database immutability from `schema_migrations`

`schema_migrations_count == <baseline>` proves no migration was applied. It does not prove no database writes occurred. Web boot or background workers can write incidentally (job locks, session/cache rows, app bookkeeping).

Use wording like:

- “no intentional DB writes and no migrations”;
- “schema migration count proves no migration applied”;
- “strict zero DB writes requires a separate writer-control/read-only-DB/audit gate.”

### 7. Rollback with newly tracked former-live-only files

If a live-only file becomes tracked at `TARGET` but was absent from `LIVE`, then rolling back via `git reset --hard LIVE` deletes it. If the old live behavior still needs it, rollback must explicitly restore it from backup.

Mark that restore as mandatory in the rollback steps.
