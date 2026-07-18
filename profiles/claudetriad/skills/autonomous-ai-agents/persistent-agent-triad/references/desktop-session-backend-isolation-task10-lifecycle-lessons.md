# Desktop Session Backend Isolation — Task 10 Lifecycle Lessons

Use this reference when a triad task hardens backend/process lifecycle APIs, especially Electron main-process restart/stop/recovery code.

## Core lesson: reviewer closure can expand the real fault surface

Task 10 began as explicit management IPC (`backendStatus`, `restartBackend`, `stopBackend`, `reconcileBackends`). Review did not stop at those handlers: Codex found that even after the management path was safe, non-management flows (`bootstrap:repair`, later `bootstrap:reset`) could still call a lower-level reset helper directly and bypass the new safety invariant.

When a reviewer finds a lifecycle blocker, route follow-up packets to audit the **class of bypasses**, not only the named function.

## Patterns that mattered

1. **Fail closed on unconfirmed teardown.**
   - A `confirmed: false` process teardown is not success.
   - Restart must not spawn a replacement after an unconfirmed teardown.
   - Stop should return an explicit failed shape, e.g. `ok:false`, `confirmed:false`, `error:'teardown-unconfirmed'`.

2. **Do not equate a nulled process handle with confirmed exit.**
   - `resetHermesConnection()` nulled `hermesProcess` before exit confirmation.
   - A later retry saw `hermesProcess === null` and could treat the old process as gone.
   - Durable fix: latch the specific child/process whose exit was unconfirmed and re-check/re-wait that child on later attempts.

3. **Start gates must run before cached-connection reuse or spawn.**
   - If a primary/unconfirmed latch is active, `startHermes()` / primary getConnection must refuse before `connectionPromise` reuse or a new spawn.

4. **Status should reflect blocked state.**
   - While an unconfirmed teardown latch is active, status must not show `missing`; report `failed`/blocked so UI and recovery logic do not assume the backend is simply gone.

5. **Audit all direct low-level reset callers.**
   - After fixing `restartBackend` / `stopBackend`, inspect every call to helpers like `resetHermesConnection()`.
   - Allow direct calls only in explicitly safe contexts, e.g. the confirmed-teardown helper itself or remote-only cache drop paths with no local child.
   - Add a regression guard that enumerates call sites and fails if a new local-primary rehome path calls the low-level reset helper directly.

6. **Closure review packet focus.**
   Ask reviewers:
   - Does any non-management path bypass the new invariant?
   - Are repeated calls safe after the first failure?
   - Does status remain failed/blocked while the old process may still be alive?
   - Does the latch/self-healing behavior clear only after confirmed/observed exit?
   - Are direct reset/kill helpers confined by tests?

## Recommended test shapes

- Pure unit test for the latch/state machine.
- Static guard for main-process wiring when the Electron file is hard to import.
- Regression guard for direct low-level reset helper call sites.
- Repeated-sequence test: first unconfirmed teardown, second restart/stop/getConnection attempt, then eventual child exit.
- Remote/no-child test to prove remote primary paths do not falsely latch.

## Packet-writing tip

When a reviewer reports a lifecycle bug, the next Claude packet should explicitly say: “fix this blocker and audit all sibling paths that can bypass the same invariant.” This prevents a whack-a-mole loop where closure reviews repeatedly discover one more direct reset/restart path.
