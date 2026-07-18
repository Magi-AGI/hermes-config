# Session lane drift and re-anchoring lessons

Use when a long persistent triad session spans wiki planning, implementation checkpoints, PR lifecycle work, and unrelated background notifications.

## Durable lesson

A Hermes triad session can drift even when every individual step is locally plausible. In the GAIA DI / Tencent Ignis session, the original user goal was The Plan / Magi Archive / GAIA implementation planning. The session legitimately moved from planning cards into implementation checkpoints (T0-T5), but later became dominated by PR/CI mechanics and then reacted to unrelated Inkling `process.kill` notifications. The user had to ask why the session had switched tracks.

## Pitfalls to avoid

- Do not treat background process termination notices from another workstream as active task-routing instructions. Acknowledge only if necessary; do not inspect logs/processes unless the user asks or the killed process belongs to the current lane.
- Do not keep steering to the latest PR gate when the user asks about the broader Plan / implementation-plan track.
- After context compression, do not assume the preserved active todo is the same as the session's original strategic purpose. Compare it against the earliest user message or the latest explicit user correction.
- Avoid answer drift in summaries: when the user asks for a basic list, provide a short chronology first; do not over-justify or re-recommend unrelated gates.

## Re-anchor procedure

1. Identify the active session/workstream name and earliest user request before continuing. If current context is compressed, inspect session history/DB or prior checkpoint reports rather than relying on the most recent background notification.
2. Distinguish three categories explicitly:
   - original strategic goal (e.g. The Plan / Ignis / GAIA DI planning),
   - legitimate implementation continuation (e.g. T0-T5 scaffold work derived from the blueprint),
   - actual drift (e.g. unrelated Inkling process notices).
3. Reset todos to the intended lane only after explaining the drift.
4. Do not resume PR, Unity, deploy, or merge actions unless the user explicitly reselects that lane.

## Useful archeology pattern

For live/compressed Hermes sessions, indexed `session_search` may lag the current chat. If the user asks for session archeology, use the local profile `state.db` read-only to find recent sessions and earliest messages, then summarize the trajectory. Do not write state during archeology.
