# Transcript-derived DesignSync handoff workflow

This reference captures a successful Claude Design upload through Claude Code DesignSync from a Hermes-managed triad session.

## Scenario

The user had a Claude Design URL like:

```text
https://claude.ai/design/p/<projectId>
```

They expected the agent to route a deck handoff into that project. A first pass incorrectly checked only `claude --help`, plugins, and MCP servers and concluded no route existed. The correction was that DesignSync is a built-in Claude Code tool that can appear only inside an appropriately scoped Claude Code session.

## Successful sequence

1. Probe in print mode:

```bash
claude -p "Check whether DesignSync is available. If so, list_projects and get_project <uuid> read-only; do not write." --output-format json --max-turns 5
```

2. If the probe reports missing design authorization, start interactive Claude Code.

3. Run:

```text
/design-login
```

4. Claude Code may show an auth URL and wait at:

```text
Paste code here if prompted >
```

Open/copy the URL for the user. When the user provides the returned code, feed it into the waiting Claude Code session and submit with carriage return.

Expected success text:

```text
Design-system access authorized. /design-sync can now reach your claude.ai/design projects.
```

5. Use DesignSync read-only to confirm:

- project name
- owner/type
- current file tree
- whether planned target paths already exist

6. For a handoff upload, stage files locally, for example:

```text
<workstream>/designsync_upload/version_b_v0_3/
  README.md
  preview.html
  deck-draft.md
  claude-design-handoff-prompt.md
```

7. Use a fresh non-colliding prefix, for example:

```text
handoff/version-b-v0-3/
```

8. Ask Claude Code to:

- check every target path first
- stop on conflict
- `finalize_plan` with exactly the intended writes
- set `deletes: []`
- run `write_files`
- list the target prefix afterward

9. Accept the DesignSync confirmation only after verifying it says the expected number of files will upload.

10. Verify from a fresh read-only session:

```bash
claude -p "Use DesignSync read-only. Verify project <uuid> contains <paths>. Do not write/delete anything." --output-format json --max-turns 5
```

## Successful verification wording

A good final report should include:

- project ID and name
- exact target prefix
- exact uploaded paths
- whether overwrites/deletes occurred
- verification method and log/checkpoint path if available
- caveat if project type is `PROJECT_TYPE_PROJECT` rather than `PROJECT_TYPE_DESIGN_SYSTEM`

## Common pitfalls

- **False negative:** checking only CLI flags/plugins/MCP and claiming Claude Design sync is unavailable.
- **Auth confusion:** normal Claude Code auth is not the same as DesignSync design-system authorization.
- **Project type confusion:** a regular Claude Design project can receive files, but it will not render as design-system component cards.
- **Unsafe pathing:** writing into existing v5/live deck paths instead of a new handoff prefix.
- **Leaving sessions running:** temporary interactive Claude Code sessions should be exited or killed once upload/verification is complete.
