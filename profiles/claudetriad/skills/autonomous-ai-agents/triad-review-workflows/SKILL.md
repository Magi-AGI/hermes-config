---
name: triad-review-workflows
description: "Run source-grounded multi-agent review loops: Hermes control room, Claude drafter/orchestrator, Codex/Gemini adversarial reviewers, checkpointed packets, user gates, and final draft approval."
version: 1.0.0
author: Hermes Agent
license: MIT
platforms: [windows, linux, macos]
metadata:
  hermes:
    tags: [Multi-Agent, Review, Planning, Source-Grounded, Drafting, Claude, Codex, Gemini]
    related_skills: [claude-code, codex]
---

# Triad Review Workflows

Use this skill when a task needs careful source-grounded planning or draft authoring through multiple agents rather than immediate editing. Typical examples: wiki content ingestion, technical classification, public/private coverage decisions, architecture plans, repository triage, and any workflow where one agent drafts and others review for overclaim, missing evidence, or unsafe publication.

## Activation check

Before claiming that a Claude/Codex/Gemini triad is being used, verify the actual runtime state. `hermes profile list` showing `claudetriad` as selected does **not** by itself mean a persistent Claude-led drafter with Codex/Gemini reviewers has been spawned or is actively reviewing the artifact. If the user expects the triad workflow, explicitly either (a) start/attach the Claude drafter and Codex/Gemini reviewer sessions and record their outputs, or (b) say that the current response is single-agent analysis and that the triad has not yet been run. Do not let "profile active" blur into "review loop performed."

If the user asks whether work is still routed through the triad and the answer is no, **pause implementation immediately**. Do not keep coding just because the current task is technically clear. Create or update a checkpoint packet, hand ownership back to Claude first, route Claude's checkpoint to Codex and Gemini, then relay reviewer feedback back to Claude for a `TRIAD_RESOLUTION` before any more repo writes. Hermes is the control room in this recovery path, not the implementer.

## Core model

1. **Hermes is the control room**
   - Owns durable state, checkpoint packets, logs, transport status, and verification evidence.
   - In Claude-led triad mode, does **not** author substantive final/user-facing synthesis. Ask Claude Code for the user-facing response from verified facts and relay that response verbatim, adding only mechanical transport notes when necessary.
   - Writes every handoff to files so the workflow survives context compression.
   - Keeps a task-level state file with checkpoint IDs, packet paths, outputs, verdicts, accepted user decisions, and next steps.
   - Does not let reviewer self-reports substitute for verified artifacts; read back files/results before telling the user a stage is complete.

2. **Claude is the canonical drafter/orchestrator**
   - Receives self-contained packets with objective, constraints, source paths, accepted user decisions, and required output headings.
   - Produces classification plans, evidence ledgers, synthesis, or exact draft snippets.
   - Should be asked for read-only outputs until the user approves writes.

3. **Codex/Gemini are adversarial reviewers**
   - Review Claude's proposal or draft, not the whole task from scratch.
   - Must return structured verdicts: `approve`, `approve_with_notes`, or `changes_required`.
   - Use Codex especially for precise wording, source-citation drift, unsupported status/maturity claims, and public/private boundary checks.
   - Gemini reviewer transport is Antigravity agy, not the retired standalone Gemini CLI. Dispatch new Gemini-lane reviews with `antigravity-agy-worker.sh --mode plan --sandbox` using an explicit absolute packet file path (not stdin), and resume with the JSON `conversation_id` via `--conversation <conversation_id>`; there is no `--list-sessions` equivalent.
   - Treat any `changes_required` verdict as controlling until resolved.
   - For UI, UX, deck, screenshot, prototype, and visible artifact work, add a fourth Claude Design lane focused on visual hierarchy, density, accessibility, design-system/brand fit, slide legibility, and whether the artifact feels coherent. Treat it as a design-quality reviewer, not as a source-of-truth for runtime/build correctness.
   - Treat any `changes_required` verdict as controlling until resolved.

3. **User decisions are explicit gates**
   - If reviewers surface editorial/product decisions, stop and present compact choices.
   - Record the user's accepted choices in state before draft authoring.
   - Do not write external systems until the user has approved exact final snippets.
   - Distinguish response-only drafts from repo artifact writes. Creating audit docs, ledgers, JSON evidence files, or other `finance/audits/*`-style support files in the repo is still a write even when no workbook/source code changes occur; if write authorization is unclear, ask Claude for a response-only/Hermes-checkpoint draft first and present a separate approval gate to copy it into the repo.

## Recommended checkpoint sequence

A mature loop often looks like this:

### Non-code strategy/deck workstreams

Use the same triad protocol for strategic decks, investor narratives, wiki/business briefs, and other non-code artifacts. If the user asks whether the triad is active, or asks to "spin up" Claude-led development before continuing, do not answer from the active profile alone: actually start/attach the Claude lead and Gemini/Codex reviewers, write packets to the workstream state directory, and report only after you have recorded their outputs.

For deck/strategy work:
- Treat Claude as the canonical strategist/drafter, not a code writer; keep all sessions read-only until the user approves draft or file mutations.
- Give reviewers the governing brief/card links, attachment paths, extracted deck text, transcript excerpts, and the current conversation decision state.
- Add Claude Design as a fourth lane whenever there is a visible deck/prototype/screenshot artifact or when slide design/legibility is part of the question; provide slide previews, screenshots, brand guardrails, and exact visual-review criteria.
- Ask reviewers to challenge investor logic, overclaims, TAM methodology, unsupported stats, and whether wording drifts into a forbidden thesis.
- Ask Claude Design to challenge visual hierarchy, slide density, pacing, legibility, polish, design-system fit, and whether the face copy/talk track split is visually coherent.
- If any reviewer returns `changes_required`, send a resolution packet back to Claude before summarizing a consensus to the user. After a blocking review, require a narrow closure review before calling the artifact user-ready.
- When revising decks, protect locked structure: enumerate exact slide headings/order, counts, and fork/shared boundaries in the resolution packet; reject revisions that solve wording while changing slide jobs.
- Prefer class-level outputs: consensus framing, claims to cut/soften, affected spine slides, open user decisions, and verification needs — not finished slide copy unless requested.
- Preserve all packets/reviews/resolution in `profiles/<profile>/triads/<workstream-slug>/checkpoints/` and update `state.json` with actual CLI/session outputs.

See `references/magi-pitch-deck-triad-pattern.md` for a concrete deck-strategy triad pattern and wording pitfalls from the Magi pitch-deck workstream. See `references/deck-draft-review-drift-control.md` for the checkpoint-049 lesson on rejecting revisions that fix reviewer wording but drift locked slide structure. See `references/deck-readaloud-convergence-and-no-verdict-gates.md` for read-aloud synthesis convergence packets, ratify-first gates, and quota-blocked Gemini/agy no-verdict handling. See `references/pitch-deck-readaloud-convergence.md` for the CP066 pattern: Return Packet-first synthesis, dual-spine P/S vs O/I handling, compact Lake decision packets, and Claude misroute-warning recovery. See `references/deck-readaloud-decision-application.md` for the follow-on pattern after Lake approves a compact path: scoped ratification records, read-only Claude application packets, all-slide fork maps, no-verdict waiver hygiene, and blocker-clearance review.

### Ledge Wheel / game-design cycle workstreams

Use the same triad protocol for delicate Magi/Ledge Wheel game-design work where the artifact is a conceptual cycle or vocabulary refinement rather than code. Before routing proposals, pull the broader cycle context (Cycles hub, Attribute, Modalities, Expressions, Role, Element, Ideals, Dimensional, Divine Aspects, relevant expression-cycle WIP/handoffs) in addition to the immediate handoff and color cards. Make the packet's trust hierarchy explicit: color cards > cycle body/structural cards > live Open Work > word-banks.

For Emotion Cycle work, watch the specific pitfall that **charge is not heat**: Lake's directive that every color carry full emotional charge does not mean every pole should become hot/Rha-like. Pfi/Quae/Vei can carry cold, sharp, tense, high-stakes felt affect. The durable filter is **felt affect vs standing state/trait/virtue/faculty/status**, not hot vs cold. Mirror-symmetry is a diagnostic, not proof that both poles must share temperature or arousal.

See `references/ledge-wheel-game-design-triad.md` for the concrete Ledge Wheel cycle-design triad pattern, including source-read order, reviewer questions, and the slot-15 charge-vs-heat lesson.

## Recommended checkpoint sequence

A mature loop often looks like this:

1. **Inventory packet** → Claude classifies the source universe and proposes scope.
2. **Reviewer packet** → Gemini/Codex challenge overreach, missing evidence, privacy/publication risks.
3. **Resolution packet** → Claude integrates reviewer feedback and names remaining decisions.
4. **Source-pass packet** → Claude synthesizes pinned source/card/transcript reads.
5. **Decision gate** → Hermes asks the user only for decisions that materially affect the next artifact.
6. **Draft-authoring packet** → Claude writes exact snippets, not just strategy.
7. **Focused Codex review** → Codex checks the exact snippets for unsupported claims, unsafe wording, and scope violations.
8. **Final user-review packet** → Hermes presents the cleaned snippets and waits for `APPROVE`, `REVISE`, or `HOLD`.
9. **Write + verify** → Only after approval, perform writes and read back the changed artifacts.

## Packet construction rules

### Full-fidelity relay rule

Default to **verbatim-first packets**. Accuracy and completeness outrank token efficiency in this profile.

- Include the full raw text of Lake's authoritative message, Claude checkpoints/resolutions, Codex/Gemini reviews, Claude Design paste-backs, locked decision ledgers, narration/transcript passages, and current artifact text whenever they affect the next decision. Do **not** send only a "suggested handoff," paraphrase, or executive summary as the authoritative relay.
- If a packet would be too large for a shell argument or one prompt, write the complete sources into checkpoint files and name them in a short index. The index is navigation only; the attached/verbatim source files are the authority.
- For reviewer/Claude CLIs that may not see Hermes profile paths, either copy the complete source bundle into an allowed `--add-dir` workspace or inline the relevant full text. A path reference that the child agent cannot read is not a valid full relay.
- Label summaries as `NON-AUTHORITATIVE INDEX`. Label complete raw sections as `AUTHORITATIVE VERBATIM SOURCE`. Downstream agents must resolve conflicts in favor of the verbatim source and latest Lake decision, not the summary.
- When context compression or UI display pressure forces a compact chat response, preserve the full packet/review/resolution on disk and ask Claude to write the Lake-facing response from that full bundle; Hermes relays Claude's text verbatim rather than re-summarizing.
- For deck/design work, repeat the latest locked slide order, slide jobs, fork/shared boundaries, and do-not-regress decisions in the authoritative bundle. Reject outputs that improve local wording while drifting those locks.

Every packet should be self-contained:

- Workstream name and checkpoint ID.
- Mode: e.g. `read-only`, `draft-authoring only`, `no wiki writes`, `no repo edits`.
- Paths to prior outputs and source artifacts.
- Accepted user decisions and unresolved decisions.
- Required response heading.
- Required output schema/sections.
- Prohibited claims and publication/privacy constraints.
- Whether to produce exact snippets or only analysis.
- For code-review packets, include `git status --short` and explicitly package untracked files. Plain `git diff` omits new files, so reviewers can miss load-bearing implementation modules or tests unless you include full file contents, `git diff --no-index /dev/null <file>` output, or an equivalent artifact.
- For stale-branch / WIP re-triage packets, label diff polarity explicitly. In `git diff main wip`, `-` lines are current main and `+` lines are WIP; do not ask reviewers to infer this from command order. For every quoted hunk, write `main:` / `WIP:` labels and verify surprising classifications against the live source before recommending branch archive/delete.
- Make reviewer packets self-contained when the cited artifacts live outside the reviewer CLI's allowed workspace (for example Hermes profile checkpoint paths under `C:/Users/.../AppData`). If a reviewer reports “path not in workspace” or returns a malformed/partial review because it could not read artifacts, do not count that as a valid review; reroute with the diff, verification summary, and final git state inlined in the packet or copied into an allowed temp/workspace path.

For long prompts, write the packet to a file or use a CLI-supported file/session mechanism rather than embedding it in a shell command argument. This applies even when the CLI supports `-p`: avoid `tool -p "$(cat packet.md)"` for large review/resolution packets because shell/Node wrappers can hit argument-length limits. Current claudetriad Gemini-lane transport is Antigravity `agy` via `antigravity-agy-worker.sh`: direct stdin failed in verification (`agy -p '...' < packet.md` timed out), so pass an explicit absolute packet-file path in the prompt, use `--mode plan --sandbox --output-format json`, and resume with `--conversation <conversation_id>` when available. There is no `--list-sessions` equivalent; preserve the JSON `conversation_id`. Claude/Codex may still use stdin where their CLIs support it. For Codex reviewer continuity, preserve the JSONL `thread_id` and use `codex exec resume <thread-id> <prompt>` for closure reviews. In current Codex CLI, `codex exec resume` does not accept the usual `-s read-only` sandbox flag; pass the sandbox as a config override before the thread id, for example `codex exec resume -c 'sandbox_mode="read-only"' --json -o <review.md> <thread-id> <prompt>`.

## Source-grounded drafting discipline

- Separate public-facing snippets from internal provenance/source notes.
- Cite commit SHA + file path + line anchors when available.
- Use conservative maturity labels. Source code/config may justify `Implementation-backed`, but not `live`, `deployed`, `production`, or `Operational` unless a live/deployment check was performed.
- Suppress local filesystem paths, credential-card names, internal-only card paths, unpublished/private repo names, and private meeting/transcript details from public snippets.
- Avoid unsupported negative claims like “not integrated with X” unless a source pass actually established that absence.
- When a user says a repo/tooling family is future work, encode that as scope control in the draft, not as a broad technical impossibility.

### Public wiki card finalization loop

When reviewing public wiki cards, use a one-card-at-a-time loop: source discovery → Claude/Codex/Gemini review → Lake feedback → exact edit packet → user approval → write → read-back verification. Do not proceed to the next card family until the current one is closed or explicitly held.

Before moving from one reviewed card family to another, consider whether the session produced reusable editorial lessons. If it did, route a small checkpoint to update the class-level editorial guidelines / feedback ledger before starting the next topic. The guidelines should be human-readable for editors and checklist-shaped enough for AI reviewers; the detailed per-card feedback record belongs in a child ledger, not in the main guidelines. For Hyperon Wiki, this pattern is documented in `wiki-source-triangulation` → `references/hyperon-editorial-guidelines-port-and-ledger.md`.

- Scope the pass to substantive public cards of type `Draft`, `Published`, and their child/subcards. Use Index/navigation cards as context; avoid substantive Index rewrites after human authorship has been verified. Cosmetic cross-links or Primer/Deep Dive navigation fixes are acceptable if approved.
- Standard Draft/Published article bodies should use the discussion section as a titled inclusion: `{{+discussion|titled;title:Discussion}}`. This is encoded as loose editor guidance in `Draft+*type+*default` and `Published+*type+*default`; do not regress new cards to bare `{{+discussion}}`.
- Keep `RawData` links and internal editorial pipeline terms out of public Draft/Published prose. Link to public publication/source cards when they exist; otherwise use source titles in plain prose rather than exposing RawData cards.
- Do not merely soften disputed claims. Investigate them against wiki source cards and local repositories/reference folders, then classify them as verified implementation, adjacent/partially verified, design-stage/proposal, historical, paused, or unverified.
- Avoid `under development` unless current, concrete evidence supports it. A design note, architecture synthesis, or planning question is not enough.
- Verify on-ramp links and manual TOCs: Primer/Tutorial links must point to real non-virtual cards, and every `href="#fragment"` needs a matching anchor.
- Recheck stale `wiki gap` claims before preserving them; if a source/publication card now exists, name the specific remaining gap instead.
- When a Primer / Tutorial / on-ramp card is being created or reorganized, do not settle the outline from agent editorial synthesis alone. First run a documented on-ramp source pass across existing tutorials, examples, publication introductions, RawData expert explanations, study-group/transcript material, and relevant repos; then map each proposed Primer section to one or more source-backed explanations or examples.
- Treat broken tutorial/example links as source-discovery problems, not just link-cleanup bugs. Search likely current repos and legacy/archived surfaces for the intended example, HTTP-verify any replacement URL, and decide whether the recovered example belongs in Primer, Deep Dive, or both with different framing.
- If reviewers return `changes_required`, verify load-bearing reviewer claims directly before state updates, then send a resolution packet back to Claude; do not summarize a consensus until the controlling issues are acknowledged and resolved or explicitly gated for Lake.
- Treat a Codex/Gemini `changes_required` on editorial precision as controlling even when the other reviewer returns `approve_with_notes`; require Claude to produce a `TRIAD_RESOLUTION` that upgrades/downgrades each issue explicitly before moving to an exact edit packet.
- When exact edit packets will follow a review, require a read-only "old_string readiness" pass first: full raw target reads, family-wide stale-string search, rendered-link checks, and routing checks (Draft/Published/proposal) before drafting old_string/new_string pairs. Include current-source checks only for the facts you will actually claim; do not turn a Cargo.toml/member check into a README/build-success claim.
- Treat an exact edit packet as its own reviewable artifact. If Codex/Gemini find wording/source blockers after Claude drafts old_string/new_string pairs, route a resolution packet back to Claude before presenting choices to the user. A narrow follow-up review is enough when only one revised edit needs confirmation.
- For public wiki family edits with ambiguous `RichText` subcards, present the routing decision as a visible plain-text approval gate (for example direct `update_card` by precedent vs conservative `+proposal`) rather than silently choosing. Keep the full exact packet in a local checkpoint and show the user compact `Q=A/B` choices with recommendations.
- When updating state/recovery notes from shell, avoid `echo`/heredoc content that contains backticks or `$()` unless quoted safely; prefer `write_file`/Python file writes so reviewer session IDs and Markdown code spans are not interpreted by the shell.
- When closing human/editorial comments, distinguish **link existence** from **substantive resolution**. HTTP 200 only proves a URL loads; if the comment says an example/tool “does not lead to any page” or is not useful, also verify exact URL casing, read enough of the target to know what it is, and avoid claiming it resolves more than the target supports. Preserve the comment-resolution summary as a local Lake-review note unless Lake explicitly approves a public discussion reply.
- For tutorial/playground/run-it-now claims, test the exact command or endpoint before allowing it into public prose. If the exact run path fails, the write packet should say only what is verified (for example: source file and checked-in expected outputs are public) and move runtime enablement to a separate deferred infrastructure task. Do not let a source-backed example become a broken beginner instruction.
- Before marking a prior card update as resolving an external comment, re-read the live target card and verify the exact additions are present; do not rely on local apply reports alone. Reviewer challenges that force this readback are blocking until satisfied.
- Machine-check exact edit packets before approval: extract `old_string`/`new_string` pairs, confirm each `old_string` matches the current raw card exactly once, apply them to a local projected copy, and scan the projected card for known forbidden/overclaim phrases. Preserve exact raw encoding: smart quotes/entities can make a reviewed `old_string` miss even when the prose looks identical (for example straight quotes around `sinking` vs raw curly quotes); fix the specific `old_string` from a raw fetch rather than broadening the match.
- After reviewer approval-with-notes, revise the **local Lake/user review packet** before presenting it. Watch for claims that accidentally overstate scope, such as “comment resolved” when only the public content body is fixed while the original `+discussion` comment remains. Use wording like “content-side resolution” unless a public discussion reply is explicitly approved.
- Treat broken example/tutorial links as exact-link evidence problems: verify case-sensitive blob and raw URLs, inspect whether the linked target actually answers the label’s promise, and patch only the minimal href/label text needed. Do not infer pedagogical sufficiency from HTTP 200 alone.
- Do not update `+last_verified` for wording or link-casing cleanup. Reserve it for fresh source/status verification of the underlying implementation claim.

See `references/hyperon-wiki-card-review-loop.md` for the detailed WS5 card-review protocol and PLN Deep Dive lessons.
See `references/hyperon-wiki-checkpoint-018-lessons.md` for the Checkpoint 018 PLN Deep Dive exact-edit/review pattern: brittle claim removal, case-sensitive link repair, discussion-comment scope, and reviewer-note incorporation.
See `references/pln-primer-deep-dive-source-pass.md` for a compact case study of Primer/Deep Dive split decisions, broader on-ramp source-pass requirements, and Toothbrush-example recovery.
See `references/pln-primer-playground-prep.md` for the 016 PLN Primer example/playground-prep pattern: smoke-test live playground support, avoid broken run instructions, and split runtime enablement from public card edits.
See `references/hyperon-pln-deep-dive-checkpoint-018.md` for a follow-up PLN Deep Dive card-family review pattern: light cleanup vs restructure, reviewer-forced live readbacks, case-sensitive GitHub URL fixes, and resolving human comments without public discussion edits unless approved.
See `references/pln-deep-dive-primer-apply-lessons.md` for the Checkpoint 021 write-phase lessons: Decko stripping heading IDs, using durable subcard links for ToCs, literal-safe heredocs for LaTeX/math content, authenticated local MCP-client writes, and post-write rendered verification.
See `references/pln-fresh-source-followup-checkpoint-022.md` for the Checkpoint 022 fresh-source follow-up pattern: pause writes when the user says the pass feels stale, reread RawData/wiki/examples/reference repos, soften over-specific theory/runtime claims after reviewer challenges, and classify RawData-derived demo/performance ideas as backlog rather than public capability prose.
See `references/pln-checkpoint-023-exact-apply-lessons.md` for the Checkpoint 023 exact-edit/apply pattern: convert accepted recommendations into old_string/new_string packets, run reviewer exact-edit review, preflight one-match counts, apply dated source wording, and verify both raw MCP content and rendered Decko output.
See `references/mork-exact-edit-readiness-and-decision-gates.md` for the MORK checkpoint 020→021 pattern: read-only exact-edit readiness packets, stale-string inventory, RichText routing gates, reviewer resolution on exact snippets, and compact Lake-facing Q6/Q7/Q8 approval choices.

### Contract / SOW / commercial drafting workstreams

Use the triad pattern for high-stakes commercial/legal drafts such as contracts, SOWs, engagement letters, and milestone agreements. Treat Claude as the canonical drafter/writer and Gemini/Codex as adversarial reviewers for commercial-instruction fidelity, internal clause consistency, and negotiation risk.

For contract/SOW work:
- Source-discover from the explicit repo/wiki/card paths first. If a prior contract is referenced but not found in accessible sources, say so and draft a standalone replacement/update rather than inventing prior terms.
- Put the user’s business instructions into the Claude packet as hard constraints, then ask reviewers to challenge whether the draft’s legal mechanics actually implement them. Phrases like “paid on delivery,” “fixed cap,” “no monthly rate,” or “three-month cap” often have clause-level implications across payment, acceptance, tolling, termination, change control, and pass-through costs.
- If milestones structure scope rather than billing, label them delivery/acceptance gates or scope checkpoints, and use fee splits only as internal allocation for early termination/change-control math.
- In review packets, explicitly ask for exact redlines on payment trigger, cap leakage, tolling vs term cap, promotional-use/IP boundaries, impossible acceptance criteria, and stale references to external specs/plans.
- Run closure review after revisions and search the final draft for stale contradictory phrases before reporting completion.
- See `references/contract-drafting-triad-pattern.md` for the QCellect/Magi RAG contract pattern, including paid-on-delivery, absolute cap, promotional-use, and LLM evaluation acceptance pitfalls.

### Unity simulation and UI workstreams

Use the triad pattern for Unity simulation and UI work where source changes, serialized assets, active scene component values, runtime geometry, live playtest observations, and actual pixels can diverge. Treat C# defaults, asset YAML, scene YAML, and in-editor serialized values as separate evidence layers. After changing or adding `[SerializeField]` tuning fields, verify the active scene component value through Unity/SerializedObject before telling the user a playtest is using the new value. When a tuning knob shows diminishing returns, inspect authoring caps, runtime clamps, saturation math, downstream solver projection/dissipation, and storage precision before recommending larger values.

For visible Unity UI slices, add a real screenshot/visual sanity pass before Claude Design handoff. Runtime metrics can prove that a panel exists and has non-zero bounds, but they can miss row/button overlap, clipping, background bleed-through, placeholder artifacts, unreadable density, or an unrelated canvas still rendering on top of the gameplay state. Treat screenshots as untrusted until pixel-inspected; if a capture is wrong, quarantine it and rerun with proof that both the gameplay state and visible canvas stack are correct. If a screenshot reveals a visual blocker after Gemini/Codex source approval and the source is patched, reroute a focused source-review packet because the previous approvals are stale. Package any new `.cs`/`.meta` files explicitly with `git diff --no-index /dev/null <file>` or full contents; plain `git diff` omits untracked files.

For Unity interaction-feel slices, do not stop at source review: use narrow Play Mode harnesses with temporary GameObjects and InputSystem events to prove the changed gesture path and adjacent invariants, then still gate commit/PR on the user's hands-on feel check. Keep the distinction explicit: harnesses can prove mechanics such as "wheel scales container, not child," "Comparison mode suppresses zoom," and "middle/right drag still pans the hovered board," but they cannot prove that the feel is desirable. See `references/unity-interaction-feel-harnesses.md` for the CP058 pattern.

When Claude Design returns `approve_with_notes`, classify each note before acting: blocking visual issues and explicit `recommended_before_commit` items must be resolved or user-gated; ordinary carry-forward polish should be recorded in the PR/checkpoint and not allowed to expand a scoped branch late when Design's final recommendation says to commit. If Design asks a factual question with a concrete threshold (for example an alpha floor), verify the source constants first and route that evidence to Claude for resolution instead of reflexively patching. If the commit lane's persistent Claude session has expired, use a fresh Claude Code invocation with a self-contained exact-stage-path commit packet rather than letting Hermes perform normal repo writes directly.

For fire/fluid simulations, use direct reaction impulse as a Tier-0 feel prototype, but prefer a heat/energy scalar feeding buoyancy, curl/vorticity, turbulence, and optional controlled divergence for a more physically motivated model. Raw pressure injection in an incompressible projection solver is often cancelled unless the solver deliberately accepts a divergence source.

For temperature-baseline simulation changes, verify every writer to the heat/temperature field, including local package shaders, not just the kernel under active development. If `neutralTemperature` becomes the clear/relaxation target, keep a separate `minTemperature` clamp floor and add tests proving sub-neutral temperatures survive transport. When adding injection-scoped heat/temperature stamps, treat them as one-shot initial conditions, upload all kernel-read uniforms in the queue path if it runs before solver constants, swap heat ping-pong immediately after writes, and distinguish typed circular injection paths from texture-stamp paths that may resolve ink type per pixel. Add stale-uniform regression checks for manual compute-shader test helpers because Unity `ComputeShader` uniforms persist between dispatches. When a reviewer finds blockers in package dependencies, send the closure packet back to Claude with explicit access to every touched repo, then rerun `diff --check`, repo status, scene/asset hash checks, source/CPU tests, GPU smokes, and reviewer closure before committing. Unity relay `Unity_RunCommand` is editor-side; if it manually advances `[UnityTest]` enumerators, require zero console errors and fix shared GPU-resource disposal paths rather than treating edit-mode `Destroy` errors as harmless.

For reviewer gates on Unity simulation checkpoints, route meaningful `approve_with_notes` findings back to Claude for a `TRIAD_RESOLUTION` before committing. If a reviewer lane is quota-blocked, present a user gate before commit rather than treating the transport failure as approval: waive for this checkpoint, wait for quota reset, or add narrower verification first. Be explicit when current tests are direct kernel + source-wiring checks rather than full runtime composition smokes.

When a Unity compile error is reported after agent edits but disk readback no longer shows the defect, do not assume either side is wrong. First verify the exact current source region and ask Claude for a narrow compile-fix checkpoint if needed; then trigger a fresh compile through the project-pinned Unity relay and log `Application.dataPath`, active scene, `scriptCompilationFailed`, and console/error text. If a native MCP tool is pinned to a different open Unity project, discard that evidence and rerun through the target project's `relay_win.exe --mcp --project-path .../Assets` path. See `references/inkling-cp8h-stale-compile-and-reviewer-quota.md`.

When Unity simulation playtest feedback follows a compile-error checkpoint, treat C#/shader/asset state as potentially skewed rather than continuing blind tuning. Unity may keep running the last good C# assembly while edited assets and HLSL/package shaders are live; a new shader uniform can therefore read as zero if the C# upload never compiled. Verify a fresh compile and source/runtime pins before accepting or rejecting the feel report. For solid heat transport, do not overclaim advection into obstacle cells whose velocity is zeroed; heat enters ice/solids by conduction. Encode solid-conduction invariants in both shader fallback logic and host dispatch guards, then reroute any cheap reviewer robustness note to Claude for a narrow closure before handoff. See `references/inkling-cp8m-compile-skew-solid-conduction.md`.

See `references/inkling-unity-simulation-tuning.md` for the concrete Inkling fire/plant tuning pattern: Unity MCP verification, scene-override shadowing, authoring-vs-runtime caps, reaction impulse saturation, and the heat/buoyancy/curl design direction.
See `references/inkling-cp8a-neutral-temperature-review-closure.md` for CP8a neutral-temperature review-closure lessons: heat writer inventory across Inkling/InkTools, min-vs-neutral clamp tests, Unity relay cleanup pitfalls, and multi-repo verification.
See `references/inkling-cp8b-injection-temperature-review.md` for CP8b injection temperature lessons: one-shot Fire/Water/Ice heat stamping, queue-path uniform uploads, stale compute-shader uniform guards, typed injection vs texture-stamp scope, and quota-blocked reviewer gates.
See `references/inkling-unity-relay-verification-recovery.md` for the recovery pattern when Unity batchmode is blocked by an open project or the live editor relay/MCP pipe needs ad-hoc probing and restart-gated verification.
See `references/inkling-contact-quench-and-relay-timeout.md` for CP8e lessons on contact chemistry vs thermal phase change, Fire+Water→Steam affinity group slot constraints, obstacle heat-diffusion tuning, near-max plant heat ignition thresholds, and the relay state where MCP connects but all Unity tool calls time out.
See `references/inkling-cp8h-gentle-steam-condensation.md` for CP8h lessons on gentle Steam condensation: tune rates rather than thresholds, keep shipped CP8 defaults separate from CP7 fixtures, pin exact 0.15/0.85 behavior, update code/context/inspector/scene layers, and treat empty agy quota failures as no verdict.
See `references/inkling-cp8i-ice-temperature-intensity.md` for CP8i lessons on coupling solid/cold ink intensity to temperature: remove passive fade/blur paths, preserve formation-only cold, and verify heat-diffusion-into-ice followed by heat-budgeted melt.
See `references/inkling-cp8j-freeze-melt-boundary.md` for CP8j lessons on eliminating freeze/melt dead bands: set shipped melt to the freeze boundary when ice must not persist above freezing, rely on hot/cold gate strictness to avoid churn, tune `meltRate`/`meltHeatCost` rather than reopening the gap, run focused plus broad filtered Unity verifiers after test renames, and treat quota-blocked agy/Gemini as no verdict rather than approval.
See `references/inkling-cp8k-thermal-balance-and-verification.md` for CP8k lessons on cold-ratchet thermal audits, obstacle heat advection, neutral non-special ink injection, explicit Fire-decay design gates, and Unity verifier lifecycle/assembly pitfalls.
See `references/unity-ui-triad-runtime-visual-review.md` for the Unity UI triad pattern: untracked file packaging, screenshot-after-metrics review, post-approval source fold-in rerouting, and layout pitfalls around `ContentSizeFitter`/`VerticalLayoutGroup`.

### Financial workbook / Excel model update workstreams

Use the triad pattern for versioned financial-model workbook changes where source cards or handoffs specify new tabs, model assumptions, scenario toggles, or audit/reconciliation requirements. Treat workbook edits as repo writes even when the artifact is “just Excel”: preserve the prior workbook byte-identically, create a new version, and verify with real Excel recalculation when formula caches matter.

For `.xlsx` financial models:
- Read the governing card(s) and handoff(s) first; extract exact inputs, sanity targets, rationale to preserve in notes, and out-of-scope items.
- Follow **version, don’t mutate**: copy latest workbook to the next version, hash the source before/after, and report the new destination hash.
- Prefer a self-contained assumptions tab plus one or more linked output/model tabs. Mark editable inputs distinctly from derived cells; use dropdowns for scenario toggles where useful.
- Keep financing assumptions adjustable in cells. Do not hardcode raise sizes, valuations, pool sizes, dilution percentages, voting ratios, or scenario choices inside formulas.
- Separate economic ownership from control/voting power in cap-table work; if governance/legal mechanics are out of scope, preserve them as notes rather than embedding legal conclusions in the math.
- If source-card sanity targets are rounded planning shorthand, show a visible reconciliation block or explicit editable knob instead of hiding an unexplained formula adjustment.
- Use Excel COM / `win32com.client` for surgery when cached formula values matter; run `CalculateFullRebuild()` and `SaveAs(..., FileFormat=51)`. Use `openpyxl` only for read-only structural/ZIP/formula/cached-value checks unless you plan to recalc and save with Excel afterward.
- Watch for stale verification processes holding workbook locks on Windows. If reruns fail with a file-in-use error, identify stale `openpyxl`/Python/Excel verification processes, terminate only the task-specific stale process tree, and confirm lock release with a rename round-trip before rerunning.
- Preserve a reproducible patch script and audit JSON/Markdown summary alongside the workbook.

See `references/financial-workbook-excel-modeling.md` for the concrete checklist and v1.1.11 cap-table lessons.

### Hardware/mobile RC verification workstreams

Use the triad pattern for hardware-backed mobile/coordinator release-candidate work where source changes can be built locally but final truth depends on a physical device or emulator. Keep code plausibility, build success, and hardware sign-off as separate states.

- Re-ground stale handoffs against live sibling repos before planning: `git status --short --branch`, `git log -1 --oneline`, cheap build/test gates, and the governing wiki/card test plan.
- If a repo depends on a dirty sibling via `file:../...`, note the dirty state and decide whether it is in-scope before starting the dev server.
- Do not declare a hardware symptom fixed from tests/APK build alone. Require device evidence and record exact log lines/screenside observations that satisfy the RC plan.
- If a test plan explicitly requires temporary debug logs, keep them through that test and strip afterward in a dedicated logging-only commit.
- Distinguish transpile-only dev runners from type-check/build gates. A type-only `tsc` failure may not block a dev-server hardware test if runtime smoke passes, but it remains a merge/readiness blocker.
- For mobile event streams, prefer event semantics (`SharedFlow`/channel) over state semantics for rapid frames, but inspect sequence/resync recovery before treating possible buffer drops as correctness blockers.
- When a reviewer flags a protocol loss path, ask Claude to resolve it with source citations: initial full-frame handling, delta `baseSeq` mismatch behavior, resync request path, and hardware evidence still needed.

See `persistent-agent-triad` reference `references/magi-assistant-mobile-coordination.md` for a concrete Magi coordinator/glasses example, including xterm-headless v6 type/import triage, Android SharedFlow/resync lessons, and Windows CLI path pitfalls.

### Visible artifact handoff for deck/design work

For deck work that will move into a hosted design surface (Claude Design, PowerPoint, etc.), distinguish **strategy drafts** from **visible slide artifacts**. If the user provides a design-session URL but Hermes cannot directly edit it, the control-room workflow should still produce routable artifacts:

- a markdown draft/spec with slide face copy, talk track, design notes, and verification notes;
- a visible local preview when useful (for example, a simple HTML slide deck) and a readback/visual sanity check;
- a paste-ready design handoff prompt with hard rules not to invent metrics, proof points, partner claims, screenshots, or logos;
- on Windows, copy the handoff prompt to clipboard with `clip.exe` when available.

When a read-aloud transcript or private review supersedes a prior clean handoff, do **not** upload raw transcript material or silently overwrite the old design prefix. Stage a new sanitized package with updated narration, `design-constraints.md`, `visual-brief.md`, `design-review-prompt.md`, preview, and manifest; scan design-facing files for raw transcript/path leakage before any DesignSync upload. See `claude-design-sync` → `references/transcript-driven-deck-handoff.md` for the package shape.

If the user says they “do not see the slides,” treat that as a routing failure: create/render/route a visible artifact instead of continuing to iterate only on markdown.

### Pitch/deck voice calibration

For investor decks, strategy decks, and other high-stakes editorial artifacts, treat user corrections about tone and legibility as source material equal to the brief. Put the user’s exact latest correction into the next Claude packet and ask reviewers to test whether the draft sounds like the founder or like “deck jargon wearing casual clothes.”

- Lead with concrete audience/player behavior before naming abstractions. Translate terms like `multi-modal`, `adaptive runtime`, `franchise engine`, or `unified game grammar` into plain examples first, then introduce shorthand only if it earns its place.
- Split outputs into **slide face copy**, **presenter talk track**, and **supporting proof/speaker notes**. A passage can be excellent aloud but too long or too statistical for a slide.
- Keep human problem slides human. Do not let market stats, TAM comps, or proof tables interrupt the emotional/problem frame; move them to Why Now, market, or appendix slides.
- Soften absolute category claims when adjacent examples exist. Prefer “most digital games still can’t hold this well” over “digital games have not built this.”
- Close the problem slide on the missing capability, not just supply scarcity. Supply proof belongs later unless the slide’s job is explicitly market proof.
- If the user says a generated deck has drifted or that slide copy and narration are bleeding together, **stop full-deck generation**. Switch to a one-slide-at-a-time manual-edit loop: user describes the slide, Hermes/Claude suggests what belongs on face vs talk track, offers 1–3 sparse rewrites, and the user implements manually in PowerPoint. Only route a narrow triad packet for the specific slide/problem, not another whole-deck draft.
- See `references/magi-pitch-deck-voice-calibration.md` for a concrete Magi deck example and reusable translation table.

## User-facing approval protocol

For final snippets, ask the user to reply with:

```text
APPROVE
REVISE [Draft A/B/C] ...
HOLD [Draft A/B/C]
```

Never treat implicit encouragement to “continue” as permission to mutate external systems if exact final snippets have not yet been approved.

## Verification and state-update pitfalls

- **Do not use broad Windows home-directory searches for repo discovery.** In this profile, `search_files` is ripgrep-backed and scanning `C:/Users/Lake`, Documents, Desktop, OneDrive, or Dropbox can hydrate cloud-only files and lock the machine. Use explicit repo paths, Project paths, exact triad state paths, or clone known GitHub repos into `C:/Users/Lake/repos/`. Load `windows-safe-file-search` before any uncertain local file discovery.
- **Confirm the active session profile, not just the sticky default.** `hermes profile list` and `hermes config path` may show the future/sticky profile while the already-running Hermes GUI/TUI session was initialized under another profile. If the system prompt/tool guards disagree with CLI profile state, do not mutate profile-scoped skills/memory casually. Continue only with explicit `profiles/<target>/...` paths, note the mismatch in the checkpoint, and restart/new-session before relying on active-profile-scoped operations.
- **Do not let local checkpoint artifacts become the durable plan when the wiki is the planning surface.** For Magi Archive implementation-planning workstreams, triad checkpoint files are working artifacts; after review/approval, publish a dedicated child implementation-plan/blueprint card and add a minimal link from the strategic parent before starting code. If the user asks why the plan is local instead of on Magi Archive, treat it as a workflow correction and fix the canonical card structure first.
- **Reviewer packets must contain valid verification evidence, not failed command scaffolding.** When Hermes builds reviewer packets by programmatically running shell commands, inspect the generated packet for quoting/heredoc failures before routing it. If reviewers flag malformed verification output, rerun the checks with shell-safe commands, then route the corrected evidence through Claude resolution rather than declaring consensus directly.
- **Do not trust child-agent source claims unverified.** Claude/Gemini/Codex outputs are analyst reports. Before recording durable state or presenting a source-supported conclusion, Hermes should spot-check the load-bearing claims with direct source tools: MCP `get_card`/`find_in_card`, file reads, `git`/`gh`, or other primary-source commands.
- **Architecture specs need runtime-path anchoring, not similarly named helpers.** When reviewers challenge provider routing, privacy guards, exception propagation, or fallback behavior, ask Claude to trace the actual call path used by the feature under review. A setup/status helper with a similar name can have different precedence and may produce false claims. Reviewer packets for these specs should explicitly ask whether sentinels can be swallowed by broad `except Exception` handlers, fallback chains, or retry-to-main-model paths.
- **Resolve meaningful `approve_with_notes` before finalizing reviewed artifacts.** If a nonblocking note exposes ambiguity in the final spec/draft and a small clarification would remove it, route a narrow Claude revision and quick closure review so the file the user receives is exactly the file reviewers approved.
- **Verify after context/workdir boundaries.** If packets/logs live under a Hermes profile directory while Claude runs from a repo `workdir`, the child agent may report path confusion or synthesize from conversation context. Check that packet/log files exist from Hermes and independently verify key evidence before treating the stage as complete.
- **Record user corrections as draft constraints immediately.** If the user corrects public framing (for example, “AIRIS-like traces, not direct AIRIS integration”), update the checkpoint draft/state before starting the next source pass so later agents inherit the correction.
- **Schema/replay reconciliation needs adversarial closure.** For protobuf/game-harness work, require reviewers to challenge field-name lookalikes, branch-specific generated schemas, hidden-information leakage in replay logs, MDP vs POMDP framing, legal-action oracle completeness, and maturity labels. If reviewers block, send a revision packet back to Claude and do not report triad closure until the revised checkpoint has been read and re-reviewed.
- **External reference pulls after checkpoint require a closure note.** When the user asks to pull latest upstream/reference changes (for example AIRIS/Berick after an Elowyn/DI checkpoint), write a concise pull note with commits and maturity implications, compare the integrated copy when relevant, then route the pull note together with the revised checkpoint to the existing Codex/Gemini reviewers. Treat “accept with wording nuance” as a normal closure path; do not let fresh reference commits silently bypass the triad.
- **Production go-live plans need readiness gates, not just activation order.** For live mirror/sidecar activations, ask reviewers to challenge every read path and restart path, not only the write hook. A deploy-safety env gate may protect saves while no-wait or aggregate reads still serve stale/partial data. Route any reviewer finding about read readiness, fail-closed restart/rebuild, socket/user topology, or provenance durability back to Claude for `TRIAD_RESOLUTION` before requesting user approval for prod actions.
- **Destructive live-worktree updates need set-based clobber review.** When a deploy runbook uses `git reset --hard` or similar on a live dirty worktree, require reviewers to model untracked **and ignored** live-only material, not just tracked dirt. Prefer `NEW_TARGET_TRACKED = TARGET_TRACKED - LIVE_TRACKED` for protected-root checks so already-tracked files like `tmp/.keep` do not false-HALT, while newly target-tracked paths under `.env*`, service scripts, `.bundle`, `vendor`, generated assets, `log`, or `tmp` still halt. Treat server-side `git fetch` as metadata-writing mutation unless explicitly approved; if a pre-approval advisory check is needed, combine read-only live `git status` metadata with a local clean target tree. Do not claim `schema_migrations_count` proves full DB immutability; it proves no migration was applied. See `references/live-deploy-reset-hard-p9-review-lessons.md`.
- **Large asset catalogs need reconcile closure, not just census completion.** After a multi-root media/VTT census, require a separate reconciler pass and adversarial closure over `files`, `containers`, `master_catalog`, QA, rights defaults, and metadata joins. Treat false enrichment from fuzzy/normalized metadata matching as a blocking correctness issue: exact matches consume source rows; ambiguous or reused normalized matches become QA, not copied titles/tags/provenance. Before byte-reading/hashing, add a CSV-only Stage 0 classifier that emits structured, scope-hashed pilot manifests and IO budgets for explicit user approval. If the user re-scopes to a practical Foundry/EC2 upload pass, park ML/dedup processing and switch to subset selection plus read-only remote space/organization audit before any sync; then load `foundry-vtt-asset-operations` for the operational upload/cost/Foundry-layout workflow. See `references/large-local-asset-catalog-triad-pattern.md` for the full checklist and `references/vtt-asset-catalog-phase1-phase2-lessons.md` for the detailed VTT asset Phase 1→2 and Foundry re-scope pattern from this session.
- **External-compile data-file mods need selection-surface review before scaling.** For Hero Lab Classic / PF1e staged modding, Hermes cannot run the final compile oracle; use small user-run compile checkpoints and inspect shipped data idioms before writing eval logic. Do not assume a resource/panellink exposes user-selectable picks: reviewers should challenge the actual UI selection surface (`Configure`, `.dat` portal/table, existing compset picker, etc.) separately from resource accounting. If integrating with an existing subsystem such as Spheres drawbacks/boons, quarantine lookalike accounting until a dedicated review proves it will not corrupt upstream bookkeeping. See `references/herolab-oaths-staged-modding-triad.md`.
- **Reviewer transport failures are no verdicts, not approvals.** If a Codex/Gemini/Design lane returns quota exhaustion, timeout, malformed output, path-not-in-workspace, or any result without the required `TRIAD_REVIEW`/closure block, record it as `no_verdict` in state. Route any available `changes_required` review to Claude for a `TRIAD_RESOLUTION`, then present a visible user gate: waive the missing reviewer for a narrow low-risk slice, wait/reset, use a substitute reviewer, or pause. Do not silently treat a missing reviewer as consensus.
- **Do not overclaim source-level bridges.** Bridge code plus stub-backed tests is a prototype/source-level implementation unless a live run was exercised. Use `prototype bridge` / `source-level bridge` rather than `working integration` until runtime evidence exists.

## References

- See `references/packet-templates-and-patterns.md` for concrete packet templates, command patterns, and reviewer checklists distilled from a full multi-agent wiki-ingestion session.
- See `references/gaia-di-harness-reconciliation.md` for protobuf/game-harness reconciliation pitfalls: branch schema drift, `PlayerState` vs `PlayerStateInGame`-style lookalikes, replay privacy/MDP-vs-POMDP, legal-action oracle completeness, and prototype bridge maturity labels.
- See `references/gaia-di-reanchor-and-g4-slice.md` for GAIA DI implementation re-anchor after PR-lifecycle drift, including task-label reconciliation (`T4 hardening` vs blueprint `T4 schema pin`), parked PR handling, Claude session continuity-loss recovery, Gemini/agy no-verdict gates, and the safe G4 AtomSpace lane skeleton acceptance/verification shape.
- See `references/compaction-queue-root-coordinator-pattern.md` for Hermes-style cross-profile coordinator work: root-scoped SQLite path Gate 0, avoiding profile-local `state.db` silent no-ops, negative-control tests, typed fail-open slot outcomes, diagnostic side-effect checks, and default-dark rollout discipline.
- See `references/wiki-ingestion-card-transcript-pass.md` for a compact case study of repo → card → RawData/transcript triangulation, `+AI` proposal conventions, and public/private wording corrections.
- See `references/large-local-asset-catalog-triad-pattern.md` for a VTT/media/dataset asset-catalog triad pattern: local catalog writes as mutations, output dirs outside scan roots, stat-only first pass, Windows reparse/last-access checks, file/asset/container schema split, and rights gates before remote sync or ML training.
- See `references/herolab-oaths-staged-modding-triad.md` for Hero Lab PF1e staged data-file modding: external compile checkpoints, shipped-data idiom discovery, Configure-as-selection-surface vs resources-as-ledger, quarantined SoP drawback integration, and missing-reviewer gates.
