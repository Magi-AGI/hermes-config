# CP050 agy reviewer reroute + DesignSync handoff lesson

Session pattern from LedgeBoardGame CP050 (end-game takeover visual polish).

## Trigger

A backend/user transport update arrived mid-checkpoint after a historical Gemini CLI source review had already been produced:

- Gemini reviewer lane is now Antigravity `agy`, not standalone `gemini` CLI.
- Use `antigravity-agy-worker.sh`.
- Read-only posture: `--mode plan --sandbox`.
- Packet passing: explicit absolute packet file path, not stdin.
- Persistence: resume with JSON `conversation_id` via `--conversation`.
- No list-sessions equivalent.

## Correct recovery pattern

1. Treat the existing Gemini CLI review as **historical/superseded**, not as current closure evidence.
2. Smoke-test agy if needed, then capture the returned `conversation_id` from JSON.
3. Rerun the current checkpoint source-review packet through agy:
   - keep the packet self-contained;
   - name the absolute packet path in the prompt;
   - grant the checkpoint dir with `--add-dir` / `AGY_EXTRA_ADD_DIRS` if the packet is outside the repo workdir;
   - unset Google/Gemini API-key env vars so OAuth/subscription routing is used.
4. Save the agy response as the authoritative Gemini-lane review artifact.
5. Update the workstream state with `transport=antigravity_agy`, `worker`, `conversation_id`, packet-passing mode, and verdict.
6. If the design handoff had already been uploaded with the historical review, do **not** overwrite it. Upload a new non-colliding DesignSync prefix (for example add `-agy/`) containing the corrected review bundle.
7. Record the old prefix as untouched/historical and the new prefix as the one to send to Claude Design.

## Verification artifacts to preserve

- agy raw JSON result, including `conversation_id`, `status`, and response.
- extracted `TRIAD_SOURCE_REVIEW` markdown.
- DesignSync upload result for the new prefix with exact file count, no extras, and `deletes: []`.
- final closure note naming which review superseded which.

## Pitfall

Do not simply edit the local README/manifest and keep using the old DesignSync prefix. The remote handoff must match the actual current review packet. Use a new non-overwriting prefix so the audit trail remains clear.
