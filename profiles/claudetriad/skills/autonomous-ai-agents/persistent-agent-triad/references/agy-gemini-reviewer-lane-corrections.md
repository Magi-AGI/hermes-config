# Antigravity agy Gemini reviewer-lane corrections

Use this note when a triad session discovers that a review was routed through the retired standalone Gemini CLI after the claudetriad Gemini lane had moved to Antigravity `agy`.

## Durable rule

A backend/user transport correction is controlling. Do not treat a review produced by the retired Gemini CLI as current closure evidence after the correction is known.

## Recovery pattern

1. Keep the old review artifact, but label it historical/superseded for the current checkpoint.
2. Rerun the Gemini-equivalent lane through Antigravity `agy`:
   - worker/template: `antigravity-agy-worker.sh`; if it is not on PATH, use the profile template path under `skills/autonomous-ai-agents/hermes-subscription-provider-routing/templates/antigravity-agy-worker.sh` rather than falling back to Gemini CLI
   - read-only posture: `--mode plan --sandbox`
   - packet passing: explicit absolute packet file path named in the prompt, not stdin; do not pipe packet text into agy's stdin for new reviewer dispatch
   - workspace: add packet/state directories via `--add-dir` or equivalent worker env when outside repo
   - persistence: pass the prior JSON `conversation_id` with `--conversation <conversation_id>` / `AGY_CONVERSATION`; no old Gemini `session_id` should be reused as an agy conversation
   - credentials: unset `GOOGLE_API_KEY`, `GEMINI_API_KEY`, and `GOOGLE_GENAI_API_KEY` so the lane uses the subscription/OAuth path, not metered keys
3. Save both the raw JSON and extracted review block.
4. Record the JSON `conversation_id` in the workstream state; resume future Gemini-lane reviews with `--conversation <conversation_id>`.
5. There is no `--list-sessions` equivalent. If the ID is lost/rejected, run a fresh fully self-contained packet and record that continuity was lost.
6. Update downstream packets/handoffs that cite reviewer status so they point at the agy-based review.
7. If a Claude Design / external handoff was already uploaded with the old review, prefer a new non-colliding prefix over overwriting unless the user explicitly authorizes overwrite.

## CP050 example

In the LedgeBoardGame CP050 slice, the backend corrected the lane after a standalone Gemini CLI review had already approved the source. The control-room recovery was:

- run an agy smoke test and capture `conversation_id`;
- rerun the CP050 source-review packet through agy using an explicit absolute packet path;
- save `cp050-agy-gemini-source-review.md` and the raw agy JSON;
- mark the earlier CLI review historical/superseded;
- update `state.json` with the agy conversation ID;
- replace the handoff's `gemini-source-review.md` with the agy review;
- upload a new DesignSync prefix ending in `-agy/` rather than overwriting the old prefix.
