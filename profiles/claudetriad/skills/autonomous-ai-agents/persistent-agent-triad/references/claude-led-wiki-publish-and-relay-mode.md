# Claude-led wiki publishing and relay-mode lessons

Session context: Domino's Fall Group 1 Session 14 Review cards were drafted locally, then published to Magi Archive through Claude Code after the user clarified that Hermes should be a minimal relay and Claude should author and lead substantive actions.

## Durable lessons

1. **Claude is the author of record in relay mode.** When the user asks for Claude-led operation, Hermes should pass the task to Claude Code and relay Claude-authored user-facing text verbatim. Hermes should avoid substantive reasoning/prose except for mechanical transport/status/error notices required by the runtime.

2. **For side-effecting wiki writes, give Claude a narrow publish packet.** Include:
   - exact local staging file paths;
   - exact remote staging directory;
   - allowed commands and forbidden scopes;
   - card names that may be touched;
   - cleanup rule after success;
   - required final report fields.

3. **Do not treat Claude Code `error_max_turns` as success or failure by itself.** Inspect or verify the external artifact. In this session, first Claude run hit max-turns; Hermes MCP readback showed cards missing, so Claude was resumed with a narrower continuation. The continuation completed and the cards then verified live.

4. **Magi Archive Decko runner over SSH may need the production env file.** A bare `ssh -T` shell may not inherit DB env vars. Claude resolved the runner by loading `~/magi-archive/.env.production` before `RAILS_ENV=production ~/.rbenv/shims/bundle exec decko runner ...`. Capture this as a Decko-runner pitfall: missing DB env in non-login/non-systemd SSH shells can look like a local Postgres/socket failure even though production uses RDS.

5. **Hermes verification remains useful in relay mode.** After Claude reports publication, Hermes can perform read-only verification (MCP `search_cards`/`get_card`, or a non-destructive SSH `test`) and report only mechanical evidence, not re-summarize the work.

## Suggested packet skeleton

```text
You are Claude Code acting as publisher/orchestrator. Hermes is only relaying.
User explicitly authorized the following side effects.

Goal: publish <cards> to Magi Archive using these exact local files: ...
Remote: ssh -T magi-archive, app ~/magi-archive, staging /tmp/<dir>.
Allowed: recreate staging dir, scp listed files, run Decko runner, cleanup after success.
Forbidden: repo edits, commits, any rm outside staging, any cards except listed names.
Final report: success/failure, exact runner output, cleanup status, verification, blockers.
```

## Follow-up pattern for GM verbal review addenda

When the user provides dictated/pasted verbal review, preserve the existing Session Review card structure and add a clearly marked `Lake — GM Verbal Review Addendum` section or subcard. Publish via the same Claude-led Decko runner flow, then verify live cards read back.
