# Desktop Session Backend Isolation — M4/Task 9a Lessons

Reusable lessons from the Hermes Desktop same-profile session isolation triad run. This is not a task log; it captures patterns to apply in future long-running implementation/review loops.

## Session backend routing must be end-to-end

When adding session-scoped desktop backends, thread the same backend identity through **every** connection/recovery surface, not just initial boot:

- initial `getConnection(profile, opts)`
- WS URL mint/remint `getGatewayWsUrl(profile, opts)` / `resolveGatewayWsUrl(..., opts)`
- socket reconnect/backoff paths
- request-level transport recovery (`not connected` / `connection closed` retry paths)
- keepalive/touch paths (`touchBackend(profile, opts)`)

A reviewer caught a real gap where boot/reconnect/keepalive preserved `{ sessionId, isolation: 'auto' }`, but `useGatewayRequest` request-level recovery reconnected with bare `profile`. That could silently move a pop-out from its session backend to the profile backend after a transport failure. Future packets should explicitly ask reviewers to look for *all* reconnect/recovery paths, including helper hooks that are not in the main boot hook.

## Do not equate profile identity with backend identity

In hybrid/session isolation, a profile backend and a session backend can share the same profile string. Matching `profile` is not proof that a request targets the right backend. Tests and reviewer prompts should assert the **profile plus session backend options** or a deterministic backend scope key.

## Route resume invariants

For stored-session routes/pop-outs:

- route resume sends the durable stored session id, never active/cached runtime ids
- `session.resume` should use `{ session_id: storedId }`; stale runtime ids may be used for probes like `session.usage`, but on failure must be deleted and fall through to `session.resume(storedId)`
- resume paths must not call `session.create`
- if a session pop-out boots its session backend as the window primary gateway, `ensureGatewayProfile(ownerProfile)` can be harmless only if it no-ops because the active gateway is already tagged with that owner profile; reviewers should verify this rather than assume it

Useful hardening tests:

- active runtime id is bogus/stale, route id is stored id → `resumeSession(storedId, true)`
- cold pop-out resume with owner profile → `session.resume({ session_id: storedId, profile })`, no `session.create`
- stale cached runtime: `session.usage(staleRuntime)` 404 → full `session.resume(storedId)`
- request-level `connection closed` → reconnect uses the same session backend options and retries the original request

## Reviewer handling lessons

- If Codex and Gemini disagree, do not average the verdicts. Treat any concrete `changes_required` with source citations as a blocker and route a narrow Claude fix, then request closure review.
- Gemini may miss narrow reconnect/recovery-path gaps that Codex catches; ask both reviewers to inspect hidden recovery paths, not just happy-path route/boot code.
- In read-only Codex reviewer mode, Codex may be unable to write the requested checkpoint file. That is not a failure of the review: extract the `TRIAD_REVIEW` block from JSONL/final output and materialize it from Hermes/control-room.
- If Gemini needs triad checkpoint/log files outside the repo, add the triad directory to its workspace or embed excerpts directly. Piping a packet over stdin is not enough to grant file access.

## Windows/tooling patterns

- Claude/Codex/Gemini edits on Windows can reintroduce CRLF. If tests/typecheck pass and `git diff --check` flags every added TS/JS line, do a mechanical LF normalization of touched text files and rerun `git diff --check`; treat this as hygiene, not a semantic fix.
- Test fixtures that cast partial app-state objects to rich TypeScript interfaces are fragile. Prefer local fixture factories that populate the full required shape; this avoids runtime failures (missing `cwd.trim()`) and TS2352 casts.

## Task 9a model slice pattern

For a large UI/control task, split the first pass into a pure renderer model + status wiring slice before adding restart/reap IPC/UI controls.

A useful backend status foundation:

```ts
type BackendScope = 'primary' | 'profile' | 'session'
type BackendState = 'ready' | 'starting' | 'unresponsive' | 'failed' | 'restarting'

type BackendStatus = {
  scope: BackendScope
  profile: string | null
  sessionId?: string | null
  state: BackendState
  message?: string
  lastError?: string
  updatedAt: number
}
```

Use deterministic keys that match planned main-process identity, e.g. `primary`, `profile:<profile>`, `session:<profile>:<sessionId>`. A session failure should be distinguishable from a primary/global install failure at the model level before UI recovery controls exist.

Reviewer prompts for this slice should ask:

- Does `primary` vs `profile:<profile>` align with the future IPC scope?
- Should session ids/profile strings be escaped before forming keys?
- Is global boot failure UI still too broad for session pop-out failures, or acceptable until Task 9b/Task 10?

## Task 9a scope-alignment hard lesson

Do not let the renderer infer backend identity from URL/window intent when the main process owns the actual backend resolution policy.

In M4b/Task 9a, existing-session pop-outs pass `{ sessionId, isolation: 'auto' }`, but `auto` only becomes a real session backend when the main-process `desktop.backend_pool.backend_isolation` policy is `hybrid` or `session`. The default `profile` policy resolves that same request to the primary/profile backend. A renderer-side helper that blindly maps "existing-session pop-out" to `session:<profile>:<sessionId>` records status for a backend that does not exist and would make later restart/reap controls target the wrong process.

Best practice:

- make the main process return a structured resolved scope descriptor with the connection, for example `{ scope: 'primary' | 'profile' | 'session', profile, sessionId }`
- treat `resolveBackendTarget()` / equivalent main-process resolver as the source of truth
- record renderer status against the resolved descriptor, not against route intent
- before a connection is resolved, either omit status or use a conservative fallback that never invents session scope for `auto`
- keep future Task 10 IPC structured; do not parse raw `session:<profile>:<sessionId>` strings for control flow

Tests should cover both sides of the policy boundary:

- `auto` + default/profile isolation → primary/profile status, not session status
- `auto` + hybrid/session isolation + stored session id → session status
- explicit `session` isolation without a session id still throws clearly
- reconnect-restored `ready`, `failed`, and `unresponsive` states use the resolved or last-known scope

## Claude writer continuation and permission lessons

Claude print-mode can exit `0` while producing only a design/checkpoint in stdout, especially if file writes or commands were permission-gated. Do not assume exit `0` means the requested files were changed. Always inspect:

- the JSON result subtype and final text
- whether the requested checkpoint file actually exists
- targeted `git status --short` and symbol searches for expected implementation names
- whether the observed diff is new work or just accumulated branch context

If Claude reports permission-gated writes:

1. preserve the same Claude session id
2. send a narrow continuation packet titled as an apply/fix pass, not the whole milestone again
3. include explicit `--permission-mode acceptEdits` and a minimal `--allowedTools` set such as `Read,Edit,Write,Bash` when appropriate
4. repeat acceptance criteria and exact checkpoint path
5. after the continuation, inspect the tree before running expensive gates

If a command is interrupted (`exit 130` / `[Command interrupted]`), treat it as an unknown partial state: inspect logs and diffs before retrying or summarizing.

## Packet-writing best practices from M4b–Task 9a

- Put the precise blocker quote in the continuation packet so Claude fixes the source-cited problem rather than re-litigating the milestone.
- Include non-goals aggressively: no policy/default changes, no broad refactor, no Task 10 controls during Task 9a.
- Ask for tests that prove the reviewer’s failure mode, not just happy-path regression tests.
- If a prior packet was too broad, split the next pass by surface: main/preload type plumbing, renderer behavior, tests/checkpoint.
- Require a checkpoint even when tests are not run; Hermes can rerun gates, but reviewers need a stable summary and focus list.
- After any external-agent edit on Windows, run `git diff --check`; if only CRLF/trailing whitespace changed, normalize touched text files mechanically and rerun before reviewer dispatch.
