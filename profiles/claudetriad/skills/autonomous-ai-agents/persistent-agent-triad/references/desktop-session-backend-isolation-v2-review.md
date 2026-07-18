# Desktop session backend isolation v2 triad review notes

Session-derived reference for reviewing a revised Hermes Desktop same-profile session isolation plan before Gate 0.

## Scenario

The user wanted up to 10 concurrent isolated sessions under the same profile (`claudetriad`) while preserving Magi MCP access (`magi-archive`, `hyperon-wiki`). Confirmed product decisions before review:

- hybrid Desktop isolation; pop-outs / secondary windows first;
- profile-backend MCP broker/proxy, not duplicated full MCP stacks per session;
- required Magi MCP tools: `magi-archive` and `hyperon-wiki`;
- non-MCP provider OAuth: cross-process file lock + re-read;
- max session backends per profile: 10;
- guarded spawn concurrency target: 10;
- browser-control MCP only if per-session contexts are supported; otherwise defer/disable for isolated sessions;
- Gate 0 tests before implementation.

## Triad result

The v2 plan review produced:

```text
Claude checkpoint: ready_for_review
Gemini review:     changes_required
Codex review:      changes_required
Claude resolution: needs_plan_revision
Readiness:         ready_after_plan_revision
```

Do **not** start Gate 0 when reviewers return `changes_required`; first revise the plan and report back.

## Durable architecture lessons

### MCP registry fidelity is a hard requirement

For Hermes MCP proxy/broker designs, do not invent catalog fields. Direct-export the existing registry representation when possible.

Verified current registry details from the review:

- tool names use `mcp_<sanitized_server>_<sanitized_tool>`;
- schema key is `parameters`, not `input_schema`;
- toolset is `mcp-<server>`;
- raw server name aliases map to `mcp-<server>`;
- Gate 0 should assert utility tools, include/exclude filtering, collision skips, aliases, names, and schemas match native registration exactly.

### MCP broker concurrency is per-server serialized today

Current MCP calls serialize per server via a per-server `_rpc_lock`. A slow `magi-archive` call can queue sibling `magi-archive` calls, while separate servers such as `hyperon-wiki` can proceed independently.

Correct Gate 0 expectation:

- same-server calls may serialize by design;
- cross-server calls should not starve each other;
- queue wait must be reported distinctly from transport failure;
- per-call timeouts must isolate callers;
- do not assert false same-server parallelism unless the implementation deliberately changes server concurrency semantics.

### MCP broker IPC should be reusable

A profile-backend MCP broker introduces IPC. Treat `mcp.catalog`, `mcp.call`, and `mcp.status` as a forward-compatible substrate for a future worker architecture, not as a throwaway Desktop-only shim. This does not mean full worker architecture is already built; worker mode still needs prompt/turn streaming, token deltas, interrupts, lifecycle control, and broader state management.

### Magi/Hyperon duplication risk should be framed accurately

For the reviewed setup, `magi-archive` and `hyperon-wiki` were stdio Ruby/Bundler clients over a remote Decko HTTP API. Duplicating them per session is primarily:

- RAM/process-count overhead;
- increased secret exposure surface because more processes hold credentials;
- startup latency/noise.

It is not necessarily a local singleton/port correctness failure. A direct per-session spawn can remain an interim fallback if the broker slips, but broker centralization is still preferred for efficiency and secret minimization.

### Provider OAuth Option B needs provider-by-provider audit

Codex/xAI/Nous paths were consistent with lock/re-read assumptions, but Qwen's external token file path (`~/.qwen/oauth_creds.json`) was not covered by the same lock/re-read contract in the reviewed code. For any external-token-file provider enabled in isolated session backends:

- add a provider-specific cross-process lock;
- re-read under lock before network refresh;
- verify with a race test that N processes cause at most one network refresh;
- scope the provider out of MVP if not enabled/needed.

### Windows reaper ownership cannot be env-only

Post-restart Windows process inspection can reliably use PID/create-time/cmdline, but not arbitrary child environment variables. For Desktop backend reaping, require a non-secret observable marker, such as:

- an argv marker visible in command line; and/or
- a child-written verifiable sidecar.

Keep auth tokens out of argv, registry, and logs. Fail closed when marker/start-time/install-root/profile/session ownership cannot be verified.

### Registry ownership path

Pin the Desktop backend registry to the Electron-root Hermes runtime directory, not profile-rehomed child `HERMES_HOME`. Store profile/session scope inside each record.

## CLI relay pitfalls discovered

- Claude Code `--allowedTools/--allowed-tools` is variadic. If a large prompt follows it without `--`, Claude may parse prompt text as tool rules. Use a comma string and terminate options before the prompt, e.g. `--allowedTools 'Read,Grep,Glob' -- "$(cat packet.md)"`.
- Large Claude packets can hit shell argument length limits. Prefer stdin: `cat packet.md | claude -p --resume <session> ...`.
- Historical Gemini CLI note: the old CLI required `--resume <session-id>` for an existing session, and reusing an existing ID with `--session-id` errored with “Session ID already exists”. Current claudetriad Gemini-lane transport is Antigravity `agy`: resume with `--conversation <conversation_id>` when known; there is no verified list-sessions equivalent, so lost/rejected IDs require a fresh fully embedded review packet plus an explicit continuity-loss note.

## Recommended review flow for similar plans

1. Produce a consolidated v2/v3 plan artifact rather than only appending chat decisions.
2. Claude checkpoint first; ask it to verify load-bearing code assumptions.
3. Gemini/Codex adversarial review independently.
4. Relay both to Claude for a resolution.
5. If either reviewer says `changes_required` or `blocked`, update the plan before Gate 0.
6. Report user decisions separately from engineering revisions; do not start implementation until the user approves the revised plan/Gate 0 start.
