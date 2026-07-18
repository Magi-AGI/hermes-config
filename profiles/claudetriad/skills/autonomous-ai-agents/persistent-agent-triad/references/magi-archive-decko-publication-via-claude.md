# Magi Archive Decko publication via Claude Code

Use this when publishing Magi Archive / Hyperon Wiki cards from staged files and the user wants Claude Code to lead while Hermes stays a thin control plane.

## Pattern

1. Hermes may prepare or verify staging artifacts, but once the user says Claude should lead/publish, hand the side-effecting publish operation to Claude Code in a narrow packet.
2. Packet must name exact files, exact card names, exact remote staging directory, allowed commands, and forbidden scope.
3. Let Claude perform the remote `ssh`/`scp`/`decko runner` sequence; Hermes verifies afterward via MCP/readback and reports evidence.
4. Do not route publication through Gemini/Codex unless the user explicitly changes their read-only reviewer role.

## Decko runner environment pitfall

A bare `ssh -T magi-archive 'cd ~/magi-archive && RAILS_ENV=production ~/.rbenv/shims/bundle exec decko runner ...'` may fail because the SSH shell does not inherit the production DB env from systemd.

Claude fixed this by loading the app's production env file before invoking runner:

- App directory: `~/magi-archive`
- Env file used by service: `~/magi-archive/.env.production`
- Bundle path: `~/.rbenv/shims/bundle`

Preferred runner shape in a Claude packet:

```bash
ssh -T magi-archive 'cd ~/magi-archive && set -a && . ./.env.production && set +a && RAILS_ENV=production ~/.rbenv/shims/bundle exec decko runner /tmp/<stage>/make_cards.rb'
```

If `.env.production` contains values that could be shell-expanded, have Claude load it safely per-line rather than echoing secrets. Do not print env values.

## Verification

- Runner scripts should re-fetch each card after write and print type + stored byte count + OK/EMPTY or row-count comparison. For multi-card updates, prefer a byte-for-byte staged-vs-stored check (`BYTES_MATCH`) for every changed card.
- Hermes should still verify from outside Claude with Magi Archive MCP: `search_cards` for the exact card family plus targeted `find_in_card` / `get_card` checks for the root and the changed child cards. Verify both structural markers (headings/sections) and at least one high-risk content point.
- Clean remote staging only after runner success, then verify `test ! -e /tmp/<stage>`.
- If the update intentionally leaves a sibling card unchanged (for example `Plan vs Actual`), verify its `updated_at` remains old while the changed cards have fresh timestamps; this catches accidental broad writes.

## Name-audit / review-card update pattern

When a review-card update includes transcript-derived names:

1. Audit names against canonical cards first (for this campaign, the `Selith Sector Name Roster` is authoritative for Selith arc spellings) and only use transcript/Whisper text as secondary evidence.
2. Correct obvious Whisper drift in the body (`Komath Vrhokel`, `Eosharin Linmera`, `Vennor·Sutaro`) but keep old spellings only inside an explicit "Name audit" / "offline Whisper normalizations" section.
3. Do not silently resolve ambiguous transcript artifacts. Flag them for GM confirmation instead, e.g. whether `Kiral Feth Skraith` is a distinct companion or a phonetic split of the Trader's true name `Qiral-Kveth-Skraekv`, or whether table-voiced pronouns intentionally differed from prior canon.
4. For GM verbal addenda, keep them clearly marked as GM assessment rather than transcript inference; then thread the consequences into the relevant concern / carried-forward cards.

## Claude Code continuation and permission pitfalls

If `claude -p --resume <session-id> '<prompt>'` fails with `No deferred tool marker found`, write a small continuation packet and pipe it through stdin:

```bash
cat continue.md | claude -p --resume <session-id> --output-format json --max-turns 10 --allowedTools 'Read,Bash'
```

If Claude exits with `error_max_turns`, do not assume publication succeeded. Mechanically inspect:

- whether staged files were created locally;
- whether remote staging exists;
- whether target cards' `updated_at` changed;
- whether the expected headings/markers appear in the live cards.

Then resume the same Claude session with a narrow finish packet rather than redoing the whole audit. Include the exact current state, exact remaining files, exact target cards, and allowed tools. If Claude hit permission denials on file edits, include `Edit` in `--allowedTools` on the continuation; otherwise Claude may spin on a simple staged-file patch.

This preserves the Claude-led workflow without asking Hermes to take over the side effect.
