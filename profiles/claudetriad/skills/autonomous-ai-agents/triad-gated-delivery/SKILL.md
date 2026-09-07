---
name: triad-gated-delivery
description: Run gated triad reviews into push/PR delivery.
version: 0.1.0
author: Lake, Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Multi-Agent, Review, GitHub, Gates, Delivery]
    related_skills: [persistent-agent-triad, github-pr-workflow, codex, claude-code]
---

# Triad Gated Delivery

Use this skill when a persistent Claude/Gemini/Codex triad has produced a local checkpoint and the next question is whether to prepare, push, or open a PR. It fills the operational seam between triad review and remote delivery: exact approval boundaries, reviewer-output validation, and honest PR evidence.

This skill does not replace `persistent-agent-triad`, `github-pr-workflow`, or `codex`. Load those too when they are available. If this skill overlaps them, prefer their domain rules and use this as the gate/delivery checklist.

## When to Use

- The user asks "what next?" after a local triad commit or checkpoint **and the next plausible action is push, PR creation, merge, deploy, restart, or another externally visible mutation.** If the next plausible action is more local work (another commit, another review round, more implementation), just continue — this skill is not the default answer to "what next?".
- The user approves a prep-only gate such as push/PR prep.
- A remote action is likely next, but push, PR creation, merge, deploy, or restart is not yet authorized.
- Codex/Gemini reviewer outputs must be validated before presenting a next gate.

Do not use this for ordinary solo GitHub PR work with no triad or exact approval boundary, and do not use it to manufacture a stop-and-ask point for routine local work that has no externally visible mutation coming next.

## Procedure

1. **Name the gate and scope.** State plainly what this step will and won't do — e.g. "I'll prep the PR (inspect + draft), not push or open it." Prep gates may inspect local state and refresh remote-tracking metadata; they do not push, create PRs, merge, deploy, restart, edit wiki cards, mutate MCP repos, or rewrite history. A plain "yes" / "go ahead" from the user authorizes exactly the scope just stated — no special phrase required. Reserve a stricter confirmation (asking the user to name the specific action back) for genuinely irreversible or wide-blast-radius steps: force-push, merge/push to a shared branch, deploy, restart, or delete.
2. **Capture prep evidence.** Record current branch, HEAD, `origin/main`, merge-base, ahead/behind, upstream, clean status, changed file list, diff stat, and `git diff --check`. Probe remote branch and PR existence read-only with `git ls-remote --heads` and `gh pr list --state all`.
3. **Ask Claude for the packet.** Claude authors the substantive prep packet: intended PR scope, draft title/body, test evidence, caveats, what the next step will authorize, exclusions, and blockers.
4. **Route reviewer closure.** Send the same packet and evidence to persistent Gemini/agy and Codex. Preserve their conversation/session IDs. Treat quota/no-verdict as no verdict, not approval.
5. **Validate reviewer outputs before counting them.** For agy, parse the JSON response and extract the current `TRIAD_REVIEW`. For Codex JSONL runs, confirm the result file matches the current prompt, the JSONL has the agent message and `turn.completed`, and stderr is empty or classified. If a Codex PTY wrapper lingers after `turn.completed`, kill only the wrapper after saving the valid result. If the result is stale or topic-drifted, mark it invalid and retry/correct in the same Codex thread.
6. **Report the boundary.** Relay Claude’s Lake-facing report after reviewers clear blockers. State plainly what the next step will do and what it deliberately leaves alone. Keep summaries honest about which tests were freshly run versus carried from earlier artifacts.
7. **If the user approves push/PR execution, re-check before acting.** Re-fetch `origin/main`; abort if the base moved. Rerun required tests against the exact commit to be pushed. Then perform only the approved non-force push and PR creation, and report the PR URL. Merge, deploy, restart, force-push, branch deletion, and unrelated mutations remain separate gates.

## Pitfalls

- **Prep is not execution.** "push-PR prep" does not authorize push or `gh pr create`.
- **Dirty same-file WIP can make path-scoped staging unsafe.** If approved work is inside files that already contain unrelated dirty hunks, do not `git add <path>` blindly. Build an LF-only index patch from `HEAD` that includes only the approved slice, run `git apply --cached --check`, test an isolated `HEAD + patch` temp tree where feasible, verify the staged diff and forbidden added-line needles, then commit. If a generated patch is written with CRLF, `git apply --cached` can fail against the LF index even when a worktree patch appears to apply.
- **Stale base windows.** A branch that is 0-behind during prep can become stale before execution. Re-fetch inside the execution gate.
- **Pre-commit tests are not fresh PR tests.** If earlier tests ran against byte-identical content, say that; still prefer a final test rerun against the exact commit before push.
- **Codex result files can be stale or wrappers can linger.** Validate the JSONL `turn.completed` and current-topic result before counting a verdict.
- **Opening a PR is not merging or deploying.** A PR against `main` does not change production and does not authorize service restarts.
- **Remote branch cleanup is separate.** Do not delete redundant remote branches as part of a push/PR gate unless explicitly approved.

## Verification Checklist

- [ ] The gate's scope (what it will and won't do) was stated plainly before acting.
- [ ] Branch/base/ahead-behind evidence is fresh for the gate.
- [ ] Working tree is clean or every dirty path is accounted for.
- [ ] Remote branch and PR existence were probed without mutation.
- [ ] Claude authored the packet and both reviewers returned valid current-topic verdicts.
- [ ] All blockers are resolved or reported before asking for execution approval.
- [ ] The next step's authorizations and exclusions are both clear.
- [ ] Final report includes direct PR URL after PR creation, if execution was approved.

## References

- `references/dirty-worktree-and-hunk-staging.md` — classifying an occupied/dirty repo, preserving pre-existing WIP with byte-identity checks, staging only approved hunks, honest lint/test caveat reporting, and verifying whether local commits are already upstream.
- `references/push-pr-merge-and-prod-gates.md` — prep/execution evidence commands, base-moved aborts and rebase-refresh, skipped-check classification, merging (including multiple PRs in sequence), why "continue" isn't merge approval, and the three-layer local/GitHub/production separation.
- `references/reviewer-verdict-validation-and-transport.md` — when a reviewer verdict actually counts (hash/topic binding, no-output-isn't-approval, stale-verdict retry), parsing verdicts out of reviewer output, and Codex/agy CLI transport gotchas.
- `references/ci-lint-baseline-triage.md` — triaging a red-but-narrow PR caused by a repo-wide CI default task or pre-existing lint debt, and how to recommend an ordering without deciding it unilaterally.
