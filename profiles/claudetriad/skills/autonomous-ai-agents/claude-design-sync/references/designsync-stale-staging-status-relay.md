# DesignSync stale staging status in relayed prompts

Use this reference when a local Claude Design handoff package is staged, uploaded after one or more retries, and then the user relays a paste prompt into the hosted Claude Design session.

## Lesson

Local staging files often contain true pre-upload language such as `local_staged_not_uploaded`, `not uploaded`, or `no DesignSync write performed`. If those files are uploaded unchanged after a successful retry, the remote file set can be correct while the package text still tells Claude Design the opposite.

Do not solve this by silently overwriting the uploaded manifest or README. That is a second external write and needs explicit overwrite approval.

## Reliable pattern

1. Before upload, make upload-facing manifests time-scoped so they remain true after upload, or generate a separate remote manifest.
2. Scan README, upload notes, and manifest JSON for stale current-status language, not only the main prompt.
3. If stale status survives into a verified upload, report it as a caveat, not an upload failure.
4. Put the caveat directly into the user's paste prompt to Claude Design:
   - name the independently verified prefix;
   - say that `local_staged_not_uploaded` or `not uploaded` language is stale;
   - instruct Claude Design to trust the visible prefix and the latest Hermes verification instead.
5. If the stale status would materially confuse the work and the user wants it corrected, stage a one-file manifest/README correction and ask for exact overwrite approval for only that path.

## Retry boundary

If Hermes or Claude Code hits a consent/approval gate that explicitly says not to retry the same upload in the current turn, stop. A later fresh user message can start a new upload attempt. Treat the new attempt as authorized only for the exact project, prefix, file set, no-overwrite policy, and `deletes: []` scope stated in that new request or packet.

## Claude Code session nuance

A resumed Claude Code session may inherit a prior restricted tool state and refuse to read the upload packet. If that happens, rerun with the needed safe tool set explicitly restored, for example `--tools default` plus `--disallowedTools 'Bash,Edit,Write'`, rather than expanding the upload scope. Keep DesignSync as the only external write path.
