# Compaction Queue Spec Review Lessons

Session pattern: Claude-led architecture spec + Codex adversarial review for a cross-session compaction queue. The task was spec/plan only: no implementation, commit, merge, build, or push.

## Durable triad lessons

- **Spec-only branches still need tracked visibility for reviewers.** If Claude creates a new markdown artifact, use `git add -N <path>` before reviewer packets so `git diff` and review tooling see the full untracked doc while keeping it uncommitted.
- **Do not stop at `approve_with_notes` when the note affects ambiguity in the final artifact.** If the note is small and cheap to clarify, route a narrow Claude revision and a quick closure/sanity review so the final file exactly matches the reviewed state.
- **Repeated reviewer blockers can be valuable, not churn.** In this session Codex uncovered increasingly precise blockers: typed coordinator outcomes, false fairness claims, subscription-route gaps, exception propagation through broad handlers, and wrong source anchoring. Treat concrete source-cited `changes_required` as controlling until resolved.
- **Final reports in Claude-led mode should be authored by Claude from verified facts.** Hermes should provide branch/doc path, diff status, review verdicts, and exact verification outputs, then relay Claude’s user-facing report.

## Architecture-spec pitfalls surfaced

### Provider-name allowlists are often insufficient

When privacy constraints say “subscription-only,” do not equate provider name with route safety. A provider can have both subscription/OAuth and metered API-key routes. The spec must identify the actual runtime call path and the credential mode actually resolved.

For Hermes Anthropic compression, the relevant path was:

```text
agent/auxiliary_client.py::_try_anthropic
  -> agent/anthropic_adapter.py::resolve_anthropic_token()
```

`hermes_cli/auth.py::get_anthropic_key()` looked relevant but was not on the compaction path. Reviewer packets should ask explicitly whether source evidence is anchored to the runtime path being changed, not a similarly named setup/status helper.

### Broad exception handlers can defeat privacy aborts

If a spec introduces a privacy/security sentinel such as `CompressionRoutingRejected`, audit every broad `except Exception` and fallback path between the provider call and the top-level abort decision. In this session, the important requirement was not only “abort unchanged,” but also:

- re-raise/bypass the broad summary-failure handler;
- do not convert the sentinel into a generic summary failure;
- do not trigger static fallback summaries;
- do not drop the middle context window;
- do not retry on the main model or another route;
- keep behavior independent of user-facing summary-quality flags such as `compression.abort_on_summary_failure`.

### Queue fail-open and route fail-closed are different invariants

A cross-session coordinator failure should fail open to today’s per-session behavior to avoid deadlock. A privacy/subscription route failure should fail closed with messages unchanged to avoid egress or context loss. Specs should name both explicitly and prevent one “fail-open” rule from bleeding into the other.

### Gate 0 must prove the coordinator scope, not just the API shape

For a cross-profile compaction queue, profile-local `state.db` is not a safe coordination substrate by default. `hermes_state.DEFAULT_DB_PATH = get_hermes_home() / "state.db"` binds to the process/profile home, while desktop/gateway and kanban worker paths can intentionally switch `HERMES_HOME` per profile. The failure mode is silent: `max_concurrent=1` can become "one slot per profile" and every process logs a clean local acquire.

Before implementing queue/semaphore code, require source evidence that every participating surface resolves the **same coordinator path**:

- core `SessionDB` / state path helpers;
- desktop backend-pool or remote-profile worker launches;
- gateway session/slash-worker profile overrides;
- kanban dispatcher/worker assignee-profile launches;
- any `HERMES_HOME`, active-profile, `get_hermes_home`, and `get_default_hermes_root` path utilities.

If cross-profile coordination is required, prefer a root-anchored coordinator path following the kanban board precedent (`get_default_hermes_root()` / root-scoped DB or equivalent) unless a provider-account-scoped key exists that is stable, local, non-secret, and requires no egress. Add real multi-process tests with two profile homes under one temp root and assert the resolved coordinator paths are equal before asserting contention. Mock-only tests miss this class of bug.

### Fairness claims need mechanisms

Do not claim interactive priority or FIFO fairness unless the design includes a waiter table/scheduler or equivalent mechanism. A leased semaphore with opportunistic polling gives a concurrency cap and liveness via wait-cap/hard-wall bypass, not strict ordering.

## Implementation/review lessons from Phase 0.5 route guard

After a spec is approved, the implementation slice can surface different classes of blockers than the architecture review. Preserve the same triad loop and treat implementation closure findings as controlling, even when the spec was previously approved.

### Async guard state must be task-local, not thread-local

If a privacy/security guard is activated around an async call and held across `await`, do not store guard state in `threading.local()`. In asyncio, unrelated coroutines interleave on the same event-loop thread, so a sibling non-guarded coroutine can observe the guard and be falsely screened. Use `contextvars.ContextVar` for task-local state, reset with the token returned by `set()`, and keep re-entrant sync semantics by reusing an existing state when present.

Regression test pattern:

1. Start an allowlisted guarded async call and suspend inside `await client.chat.completions.create(...)`.
2. While suspended, run a concurrent non-guarded async task on the same event loop using a route that would be rejected under the guard.
3. Assert the non-guarded task sees the guard inactive and completes normally.
4. Negative-control the test against `threading.local` if practical; it should fail by observing leaked guard state.

### Fail-closed means unchanged, even with no provider configured

For compression privacy guards, “no allowed route available” includes both “every candidate was rejected” and “no candidate was configured at all.” Do not carve out no-provider as a generic runtime failure if the generic path can insert a static fallback, drop the middle window, rotate/archive, or otherwise mutate context. No-provider compaction should raise the same privacy sentinel and return messages unchanged; preserve legacy no-provider behavior only for non-compression tasks.

### Distinct privacy-abort messages should not arm generic failure cooldowns

If the route rejection should be surfaced to the user, carry it on a dedicated field/state rather than `_last_summary_error` or another generic failure mechanism if those fields trigger summary-failure cooldowns, static placeholder reason lines, or fallback behavior. The user-facing warning can say “no allowed subscription route; conversation preserved unchanged” while still keeping the privacy sentinel out of ordinary summary-failure handling.

### Test fixtures must model constructed routes, not labels

When enforcement is on the constructed route, tests cannot make a metered `MagicMock` safe by labelling it `provider="openai-codex"`. Build source-faithful fixtures that satisfy the same route classifier production uses, such as a `CodexAuxiliaryClient` pointed at `chatgpt.com` for the ChatGPT/Codex subscription route, or an Anthropic wrapper on `api.anthropic.com` with OAuth mode. If broad auxiliary tests used `task="compression"` only as an incidental label while asserting task-agnostic retry/fallback machinery, relabel them to a non-compression task instead of weakening the guard.

### Save full patch bundles before risky continuations

Claude Code continuations can occasionally leave the worktree unexpectedly reset after timeout or partial failure. Before handing a dirty, uncommitted implementation back for continuation or cleanup, save a complete patch bundle that includes both tracked and untracked files. A good bundle is:

```bash
{
  git diff --no-ext-diff --binary -- <tracked-files>
  git diff --no-index -- /dev/null <untracked-file> || true
} > checkpoints/<id>-full-diff-including-untracked.patch
```

If the tree is later reset, run `git apply --check <bundle>` before recovery, then hand Claude a recovery packet that forbids destructive git operations (`reset`, `checkout`, `switch`, `clean`, `restore`) and starts with `git apply <bundle>`. Do not infer that a timed-out continuation failed completely; inspect state, saved bundles, logs, and stashes.

## Useful final-review checklist for similar specs

Ask reviewers to verify:

- Does the coordinator distinguish “cap full” from “coordinator broken” with typed outcomes?
- Does coordinator failure fail open, while privacy/provider rejection fails closed?
- Are untracked spec artifacts and untracked tests included in reviewer-visible diff packets?
- Is the provider/credential evidence anchored to the actual runtime path?
- Could a broad exception handler, fallback chain, main-model retry, async helper, or retry-same-provider path swallow or bypass the new abort signal?
- If async calls are guarded, is guard state task-local via `contextvars.ContextVar` rather than thread-local?
- Are no-provider and all-routes-rejected cases both fail-closed unchanged for privacy-sensitive compression?
- Are normal agent turns and background dispatch untouched, with only the compaction operation bounded?
- Does the config surface obey the project rule: behavioral knobs in YAML, no new user-facing `HERMES_*` env vars?
