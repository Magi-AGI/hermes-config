# DesignSync consent and interrupted-upload handling

Use this reference when a user approves a Claude Design upload but the local orchestration or consent layer blocks before execution.

## Core lesson

Do not present a blocked upload as failed after external mutation unless you have verification. Distinguish three states:

1. **blocked before execution** — no upload attempt ran;
2. **ambiguous after tool/write call** — verify DesignSync read-only before reporting;
3. **verified uploaded** — exact paths were listed/read back.

When the tool or consent layer explicitly says not to retry in the same turn, respect it. Give the user the staged local path, planned target prefix, and a copy/paste snippet that is safe only after the upload is visible. If they want another attempt, ask for a fresh explicit instruction in a later turn.

## User-facing snippet pattern

If an upload is blocked before execution, say:

```text
Upload did not complete. The local package is staged at <path>. Planned prefix: <prefix>. Nothing was verified as uploaded. If you want me to retry, send a fresh retry instruction.
```

Then provide a Claude Design paste snippet with an explicit first line:

```text
First, confirm you can see <prefix>. If not, stop and tell me what is missing.
```

## What not to save as a rule

Do not encode the transient blocker itself as `DesignSync is broken` or `execute_code cannot upload`. The durable workflow is the state classification and verification discipline, not the one-off failure.
