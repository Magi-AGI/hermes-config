# LedgeBoardGame CP053 Unity verification + DesignSync handoff lessons

Session pattern captured from CP053 visitor-overlay activation review.

## Unity MCP / Claude bridge verification lessons

- Verify the Unity MCP binding before trusting any runtime result: `Application.productName`, exact `Application.dataPath` including `/Assets`, active scene, `isCompiling`, and `isPlaying`.
- Entering Play Mode is asynchronous. A command that sets `EditorApplication.isPlaying = true` may immediately report edit-mode UI/object counts. Follow with a separate minimal poll after a short delay before concluding UI/boards are absent.
- Menu/lobby screenshots can masquerade as runtime evidence. Always visually inspect the actual screenshot and confirm it is on the intended gameplay surface before treating a capture as a visual gate.
- For hard-to-trigger board states, public runtime API injection is acceptable as **injected visual evidence** if clearly labeled: e.g. `BoardPresenter.ClearVisitor()` / `SetVisitor("Probe B", Color.magenta, 37)` plus active `VisitorPill` counts and a gameplay screenshot. Do not overclaim it as a full legal gameplay-flow validation.
- Use public APIs before private reflection through Unity MCP. Reflection-heavy `Unity_RunCommand` scripts can fail in the MCP bridge with null-reference/tool errors before in-script `try/catch` reports useful state.
- `Resources.FindObjectsOfTypeAll<Button>()` plus child TMP/UI.Text label collection is more reliable for menu/setup buttons than active-only `FindObjectsOfType<Button>(false)`, but still confirm active/interactable before invoking.
- Multi-step UI flow may require two async phases: invoke `Practice`, observe setup/lobby, then invoke `START PRACTICE GAME`, wait/poll for active `BoardPresenter` count.

## CP053 injected visual evidence minimum

For visitor-overlay style checks, a useful runtime packet includes:

1. active `BoardPresenter` count and names;
2. clear all visitors -> active `VisitorPill` count `0`;
3. set visitor A -> count `1`;
4. clear visitor A -> count `0`;
5. set visitor B on another presenter -> count `1`;
6. scrape active pill text if possible;
7. capture screenshot outside the repo;
8. visually inspect screenshot for actual board view, pill text/color/placement, tile glow, and collisions with HUD/status/action panels.

Phrase results as `partially_verified` unless an actual gameplay move path is exercised.

## Claude DesignSync handoff lessons

- For a DesignSync external write containing source/diff context, Claude Code may correctly refuse a packet until the user gives explicit per-upload approval in the current chat.
- If normal print-mode `finalize_plan` returns no `planId`, verify no `write_files` ran, then only use permission bypass after explicit user approval of exact paths, prefix, no overwrites, and no deletes.
- Permission-bypass retries must resume the **same Claude Code DesignSync session** that saw the approval and read-only checks. A fresh `--dangerously-skip-permissions` session may treat the packet’s claimed prior approval as prompt injection and refuse.
- Before the bypass write, re-run read-only `list_files` on the target prefix; if anything exists, stop as `blocked_existing_paths`.
- After write, run fresh read-only verification for exact expected paths and no extras. Record plan ID, written count, deletes `[]`, prefix, and remote paths.

## User-facing relay

After verified upload, give the user a short paste-ready Claude Design prompt naming the prefix and requesting a `TRIAD_DESIGN_REVIEW` block. Keep commit/PR gates pending until the review is pasted back and routed.

## Design approve-with-notes to PR-open gate

When Claude Design returns `approve_with_notes` with no visual blockers:

1. Record the pasted `TRIAD_DESIGN_REVIEW` verbatim in the checkpoint directory.
2. Relay it back to Claude for a `TRIAD_RESOLUTION` that classifies every design note as blocking vs carry-forward and answers design questions from source where possible.
3. If the notes require editing hard-excluded rendering files, keep them carry-forward; do not expand the branch late unless the user explicitly asks.
4. Ask the user for the repo-side action choice in plain text. If they choose “commit + push + open PR, do not merge,” route a commit packet through Claude with exact staging paths and an explicit no-merge constraint.
5. Independently verify the PR after Claude reports success:
   - `gh pr diff <n> --name-only`
   - `git diff --name-only origin/main...HEAD`
   - `git show --name-only --format='%H%n%s%n%b' --stat HEAD`
   - `gh pr view <n> --json number,url,state,isDraft,baseRefName,headRefName,mergeable,statusCheckRollup`
6. Treat `statusCheckRollup: []` / “no checks reported” as no CI signal, not a pass.
7. Record `OPEN` / not-merged state in triad state and leave merge as a separate explicit approval gate.