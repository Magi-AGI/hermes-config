# GM / Tabletop Session Planning

Scope: live and asynchronous workflows for running and prepping a tabletop/GM-style campaign — steering a creative plan after user corrections, fast live narration/voice passes, single-scene/beat drafting under time pressure, and dual-purpose episode openers. Campaign-specific proper nouns have been stripped; only the generalizable patterns remain.

## Creative/GM planning follow-up after Lake's steering

Trigger: Lake says a provisional triad-reviewed plan is broadly reasonable, then gives detailed corrections/alternative story logic on a private GM/wiki/creative artifact.

### Procedure
1. Capture Lake's latest message full-fidelity as a checkpoint packet (exact user text + short non-authoritative index). Normalize speech-to-text/canon-name variants only in the requested *output*, never inside the quoted source.
2. Lake's latest text governs conflicts — earlier Codex/Gemini cautions are not immutable if Lake intentionally changes the design. Ask the lead model to name the conflict explicitly and preserve the underlying safety/continuity concern where possible rather than silently dropping it.
3. Ask the lead model (Claude) for two artifacts: (a) a revised Lake-facing plan/report, relay-ready, and (b) concise change notes — what changed from the prior checkpoint and which decisions remain open.
4. Reviewer packets should focus on the *new* risk introduced by the steering, not re-litigate the whole project. For GM finale-style planning, useful reviewer angles: pacing/closure realism, thread convergence vs. continuity drift, player spotlight balance, GM-only reveal safety, whether "open decisions" are actually load-bearing.
5. A quota-blocked reviewer (Codex/Gemini) is a **no-verdict**, not approval. Save raw JSON/error + conversation ID, record `no_verdict_quota_blocked`, and only continue if Lake waives the lane or the work class tolerates single-reviewer closure.
6. Relay an "approve with notes" verdict back to the lead model for a narrow resolution/final pass — not another full source rediscovery. The final artifact should end up shorter and more operational than the expansive provisional draft; keep appendices/reference material in the prior checkpoint rather than re-pasting them.
7. Track state: checkpoint paths, model session/thread/conversation IDs, reviewer verdicts, and which file supersedes which.

### Output shape that worked well (checkpoint file naming convention)
- `cp00N-lake-update-and-claude-prompt.md` — full Lake update + instructions
- `cp00N-claude-revised-*.md` — provisional revised plan
- `cp00N-claude-change-notes.md` — change log/open decisions
- `cp00N-reviewer-packet.md` — targeted review packet
- `cp00N-codex-review.md`, `cp00N-gemini-agy-review.json` — reviewer outputs
- `cp00N+1-claude-review-resolution.md` — point-by-point closure
- `cp00N+1-claude-final-*.md` — final plan of record

### Pitfalls
- Don't let the orchestrator (Hermes) author the substantive creative answer — it can build mechanical packets and relay, but the lead LLM should write the Lake-facing plan/report.
- Don't paste a huge final plus every appendix if a concise operational plan can reference the prior appendix file — keep runnable parts from being buried.
- Don't let an NPC-focus creative decision remove player agency: if an NPC becomes the emotional focus, add an explicit PC decision/intervention that determines the outcome.
- Don't let time-compression let an offscreen NPC solve the plot — even when a compressed/offscreen action (e.g. a ship executing an order) resolves something, the PCs should still supply the decisive asset, roll, order, clue, or setup.
- If a lead-model draft overclaims evidence/provenance (states something as confirmed when it's actually unconfirmed/speculative), send a narrow verifier correction back rather than silently relaying the overclaim, and rather than rerunning the entire creative pass.

## Live narration/voice pass

Trigger: Lake is minutes from running a session and wants dialogue/narration made more in-character/in-world/less-AI-sounding.

### Fast workflow
1. Do NOT start a full triad/reviewer loop — this is a live-use artifact; get a runnable text pass out now, review later only if it becomes a durable wiki/public version.
2. Use the existing lead-model session. Send a narrow prompt: current draft + active facts/guardrails + explicit character-voice notes. Ask it to write directly to a checkpoint file and return read-aloud text.
3. Keep the packet narrow — only the draft to rewrite, must-preserve facts, secrets to hold, a timing cap, and voice bullets. Don't re-summarize the whole planning history.
4. Ask for in-world output structure (e.g. quick GM run notes, cold open, captain's log, briefing, cue lines, fork/choice, hard-cut version).
5. Relay immediately — file link + pasted runnable text. Don't wait on other reviewers unless Lake explicitly wants a reviewed publication pass.

### Protocol-first rewrite rule for in-world formal records
When a read-aloud piece is a formal record type (captain's log, after-action addendum, briefing, mission report), first find/infer the document's institutional procedure before touching prose style — the speaker isn't just narrating for the audience, they're producing a record with a job. Working protocol skeleton for a Star-Trek-like captain's log / command record:
1. Header: log type, stardate, vessel/registry, location/status.
2. Link to the prior record if supplemental/addendum.
3. Summary of events / after-action findings.
4. Ship/personnel/department status, stated plainly.
5. Intelligence summary, with uncertainties entered as uncertainties (don't invent false certainty).
6. Political/command assessment only where operationally relevant.
7. One restrained personal/"for the record" line only if it materially reveals character judgment.
8. Assignment/briefing transition and formal close.

### Anti-AI-tell checklist
For "more in character, less AI-style" requests: cut tutorial phrasing, generic stakes prose, repeated rule-of-three cadence ("X, Y, and most importantly Z"), forced "not X, but Y" reframes, and explanatory headings inside spoken text. Keep hard lore constraints (canonical names, must-land facts, sealed spoilers, set-up-for-next-scene) explicit in the prompt regardless of voice work.

### Reusable prompt skeleton
```text
Urgency: Lake is waiting for a live session to start. Produce a runnable rewrite now; do not over-research.

Lake request: make the dialogue/narration more in character voice, more in world, less AI-style.

Author role: [lead model] is lead author. [Orchestrator] will relay the result.

Hard constraints:
- [canonical names / spelling]
- [timing cap]
- Must land: [3-5 facts]
- Do NOT reveal: [sealed spoilers]
- Set up: [choice / next scene]
- Strip AI tells: no bloated rule-of-three cadence, no tutorial-like signposting, no over-explaining.
- Character voices: [bullets]

Write to: checkpoints/<id>-live-voice-pass.md
Output structure: [sections]
Current draft to rewrite: [paste]
```

Guardrail: don't treat a live narration pass as locked/final just because it worked at the table. For wiki/public reuse, route a later review/publication pass and keep the live version marked as a runnable draft.

## Live scene-beat drafting

Trigger: high-level plan already exists; Lake asks for one specific room/encounter/recording/speech/beat right now ("now let's do the throne chamber scene", "what's the message on the recording loop").

### Pattern
1. Keep the artifact narrow and runnable — don't launch a full architecture-style triad cycle for a single room beat when Lake needs table prep now; use the persistent lead-model session to write one checkpoint artifact. Ask for practical table content: read-aloud, NPC voice, player choices, simple mechanics, consequences, evidence/residue, transition.
2. Ground from latest source handles: current planning card, relevant prior checkpoint snippets, map/VTT scene ID if one exists, any canon card just referenced. For lore with dual frames (objective vs subjective time, public vs GM-only truth, player-facing vs GM-facing canon), make the distinction explicit in the packet — don't compress a dual-frame fact (e.g. time dilation) into a single unqualified number.
3. Use the lead model as author, orchestrator as verifier/editor of mechanics only. If a CLI print-mode run exits nonzero or hits a max-turns error but the target file exists, read and verify the artifact before retrying — a missing CLI summary is not proof of failure. If only a narrow wording correction is needed from a user correction, apply a narrow patch and disclose it rather than rerunning the whole creative pass.
4. Don't over-document in the final chat — relay the usable scene/beat and the checkpoint path; keep reviewer lanes for later durable/wiki/public versions unless Lake asks for adversarial review or the beat will become a locked source.

### Good live scene-beat checkpoint artifact shape
- scene purpose and timing in the ladder
- map/scene reference if any
- one GM read-aloud block
- NPC/subsystem profile: directive, fear, what it wants, what it conceals
- visible rule/clock or simple obstacle mechanic
- 3-5 concrete player approaches with consequences
- what clue/fragment/evidence can be recovered
- death/reprint/residue notes if relevant
- hard transition into the next beat
- a checkpoint-ready marker for hand-off

## Dual-purpose episode opener pattern

(Generalized — campaign specifics stripped.)

When Lake asks for an opening record/log after a one-shot or side-episode, the opener must do BOTH jobs:
1. Give the table enough closure on the previous episode.
2. Set up the actual episode about to be played.

A pass that only recaps the prior episode is a common failure mode — it can be artistically interesting but fails the table function: it doesn't tell players why tonight starts, what orders are active, or what the first playable situation is.

### Approach for a Captain's-Log-style opening record
- Check prior same-class logs first and follow the institutional format (see log skeleton above under the narration-voice-pass section).
- If using an unusual narrator/POV character for the log, make that choice do active work (escort duty, sealed-knowledge boundary, repair status, mission handoff) rather than being arbitrary.
- Preserve only enough side-episode closure to orient the table — don't retell every subsystem/detail of the prior episode unless the new session needs it.
- Keep sealed/side-POV knowledge out of main-crew knowledge unless explicitly framed as a GM-only record/cutaway the characters don't receive.
- Pivot quickly into the new active situation with concrete constraints (what's fixed, what's still broken, what's ordered, what's not yet disclosed).

After the formal log, follow with a concrete shipboard/scene cut — preferably a status-report voice (engineer, medic, ops) that gives immediate playable texture rather than more exposition. Tie technical status to specific action constraints (what can/can't be done and why), and use a distinct character voice (terse, practical, physical-access perspective) rather than a narrator-neutral status dump.

### Bridge/day-in-the-life session structure correction
If an episode is meant to be a day-in-the-life/transit episode and the "real" investigation/plot hasn't started yet, don't front-load clue-hunt/investigation details. Have an authority figure state destination/assignment shape but save site-specific explanation until arrival; use transit checks, procedural resets, handoffs, repairs, and relationship scenes as the main content; deliver a full briefing only after the relevant handoff beat if the crew isn't meant to know all the orders yet.

### Character-departure handoff pattern
For a player's temporary/permanent absence needing an in-fiction pause: give the character an emotionally coherent off-ramp tied to their established competence; avoid making the departure a lore-dump or letting it solve the current plot offscreen; when the departure ties to a sensitive discovery, split public/official cover story from the private truth; keep any tempting related discovery as an explicit open option for the table to decide on rather than assuming it happens.

### Decision prompts worth surfacing for this class of live-prep correction
How much prior-episode closure belongs in the opener; whether a side-POV record is player-facing or GM-only/sealed; venue choice for a handoff scene; whether a character departure ties to a specific discovery or an independent thread; how a status/promotion change is handled; and what the end-of-session focus should be (relationship beat, dilemma, or arrival stinger).
