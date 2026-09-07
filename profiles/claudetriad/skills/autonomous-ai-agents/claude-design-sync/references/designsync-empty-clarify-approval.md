# DesignSync approval UX: empty clarify responses

Use this reference when a DesignSync upload/write gate is reached from Hermes and the approval UI may not be visible to Lake.

## Lesson

A `clarify` picker can return an empty/unanswered value even when the agent needs an explicit external-write decision. Treat empty, unanswered, or ambiguous picker output as **no approval**.

Do not infer DesignSync upload permission from prior generic language like “continue,” especially when the next step writes to an external Claude Design project. Instead, return a concise status in normal chat text and list the choices explicitly, for example:

```text
A — Recommended: upload the staged handoff to the existing Claude Design project under a new non-overwriting prefix.
B — skip Claude Design and proceed with code-review approval only.
C — keep the local package and provide a manual relay prompt.
D — pause.
```

Proceed only after Lake replies with an explicit choice.

## Why this matters

The user has previously missed or been unable to see picker/options UI. For DesignSync, that is not just a UX inconvenience: it is an external write boundary. A missing picker response must fail closed while still giving Lake readable text options.
