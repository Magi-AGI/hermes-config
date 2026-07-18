# Desktop Session Backend Isolation — Tasks 11–14 Verification and Config Lessons

Use this reference when continuing a persistent triad implementation after the core backend pool/routing work is in place and the remaining work is tests, manual harnesses, config schema, and docs.

## Task slicing pattern

For late-phase implementation tasks, keep packets narrow and let Claude own repo writes:

1. **Task 11: real DB/process stress** — add a Python integration test with real OS subprocesses sharing one profile `SessionDB`, not threads. Parent should capture child stdout/stderr, assert no `database is locked`, verify sessions/messages/titles/model metadata, and exercise FTS search. Use temp `HERMES_HOME`/DB and bounded timeouts.
2. **Task 12: Electron process-isolation simulation** — add focused backend-pool tests proving failure/restart of session A does not mutate sibling session B or the profile backend. Assert strict object identity for survivors and only killed-scope respawn.
3. **Task 13: manual stress harness** — prefer a safe simulated local script by default if live Desktop/model calls would risk paid usage or flaky E2E behavior. Make `--mode real` fail closed until deliberately implemented. Simulate prompts locally; verify killed backend, survivor health, survivor identity, and respawn-only-killed invariants.
4. **Task 14: config schema/docs** — reconcile plan drift explicitly. If prior accepted work establishes a cap/default (e.g. 10 same-profile sessions), do not regress to a stale plan value. Preserve legacy aliases while documenting the canonical path.

## Config schema reconciliation lessons

When moving a setting to a canonical user-facing path:

- Keep old nested aliases as input compatibility, but choose one canonical output path.
- Top-level/canonical path should win over legacy alias when both are present.
- Treat explicit YAML `null` sections as unset/default for config sections that would otherwise wipe nested defaults via deep merge.
- Invalid enum values should fail safe to a known default and warn where the config loader owns validation.
- Add the new root section to config structure validators (e.g. `_KNOWN_ROOT_KEYS`) in the same task.
- Update both Python config loading and any direct Electron/Node config parser; Desktop may read `config.yaml` directly rather than consuming Python-normalized config.
- If managed config is merged after normalizers, call it out in review. Canonical managed values may still work, but legacy aliases/null/invalid values can bypass normalization; decide whether this is a blocker or follow-up based on whether managed policy is expected to use the setting.

## Verification pattern

For this class of late-phase task, Hermes should independently run:

```bash
# Python config/integration selectors
uv run pytest <focused test selectors> -q --tb=short

# Electron backend pool tests
cd apps/desktop && node --test electron/backend-pool.test.cjs

# Desktop typecheck when TS/Electron-adjacent code changed
cd apps/desktop && npm run typecheck

# Always after docs/code edits
git diff --check
```

If a broad existing suite has an unrelated environmental failure, document it precisely and rerun a selector that excludes only that known failure. Do not claim a full suite is green when it is not.

## Reviewer approve-with-notes handling

An `approve_with_notes` verdict with no blockers can be accepted, but first check whether any note is a cheap quality fix:

- If reviewers point out incomplete docs or mismatched examples, patch docs immediately and rerun `git diff --check` before acceptance.
- If reviewers flag a structural hygiene follow-up that is not part of the current task (e.g. managed-config normalization), carry it forward explicitly in the acceptance checkpoint rather than silently expanding scope.
- If a reviewer notes a live-vs-simulated coverage distinction, preserve that wording so future agents do not count the simulated harness as real E2E coverage.

## Manual stress harness safety

For scripts intended to reproduce multi-backend behavior:

- Default to simulation if live mode could launch Desktop, open sockets, or call paid model/provider APIs.
- Make any unsupported real mode fail closed with a clear message.
- Provide `--json` for machine-readable results and normal human output for manual runs.
- Validate CLI args with clear nonzero exits.
- Assert no accidental primary/profile backend creation when testing session-scoped behavior.
