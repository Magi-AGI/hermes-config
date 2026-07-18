# Python dependency metadata + lockfile review lesson

Use this when a triad/control-room task changes Python dependency declarations, lazy-dependency maps, extras, or package pins.

## Trigger

Any diff touching one or more of:

- `pyproject.toml` dependency or optional-dependency entries
- `uv.lock` / lockfiles
- lazy dependency maps such as `tools/lazy_deps.py`
- install/update paths that refresh dependencies
- provider/STT/TTS/MCP SDK pins

## Lesson

A code/test patch can be logically correct while still breaking locked installs if the lockfile is stale. In the Hermes STT durability pass, adding `ctranslate2==4.7.2` to both `tools/lazy_deps.py` and the `voice` extra was correct, but Codex review caught a P1 blocker: `uv.lock` still had `ctranslate2 4.7.1` and lacked the new direct `extra == 'voice'` edge. `uv sync --locked` / CI/release flows would have failed or installed the wrong runtime until the lockfile was regenerated.

## Required review step

After dependency metadata changes, run a lock consistency check before commit:

```bash
uv lock --check
```

If the global uv cache is permission-blocked on Windows, use a temporary cache path outside the repo rather than treating uv as unusable:

```bash
UV_CACHE_DIR=/tmp/hermes-uv-cache-check uv lock --check
```

If stale, regenerate narrowly:

```bash
UV_CACHE_DIR=/tmp/hermes-uv-cache-check uv lock --upgrade-package <package>
```

Then rerun focused tests and inspect the lockfile diff to ensure only the intended package/metadata changed.

## Durable lazy-target constraint pitfall

If a repo has an immutable-image/durable lazy-install mode such as `HERMES_LAZY_INSTALL_TARGET`, dependency pin bumps can also break refresh paths even when `uv.lock` is correct. A constraints file built from `importlib.metadata.distributions()` may see packages from the durable target after that target has been appended to `sys.path`. If the target already contains stale `ctranslate2==4.9.0`, the generated constraints can accidentally include `ctranslate2==4.9.0` while the new lazy spec asks for `ctranslate2==4.7.2`, making the repair unsatisfiable.

Review and test that constraints describe the core environment only, not the lazy target being refreshed. A good test fabricates distributions rooted in both the core venv and the durable target, then asserts target-rooted packages are excluded while core pins remain.

## Review packet guidance

Ask reviewers explicitly:

- Does every dependency declaration path agree? (`pyproject.toml`, lazy-deps map, extras, lockfile)
- Does the lockfile include the intended direct dependency edge and exact specifier?
- Did the lock regeneration churn unrelated packages?
- Are large optional CUDA/GPU wheels being added to default paths inadvertently?
- If durable lazy-install targets exist, can stale target packages block their own refresh through generated constraints?

## Commit gate

Do not commit a dependency-pin change until:

1. `uv lock --check` passes.
2. The lockfile diff is scoped to intended package(s).
3. Focused metadata/package tests pass.
4. Added-line secret scan is clean.
