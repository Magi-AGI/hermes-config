# Wiki ingestion card/transcript pass case study

Use this reference when running a source-grounded wiki/meta-plan workflow where public snippets must be triangulated across repositories, internal cards, and RawData/transcripts.

## Pattern that worked

1. **Repo-first pass**
   - Classify public repos and pin source evidence with commit SHAs.
   - Use conservative maturity language: `Implementation-backed` for source-confirmed tooling; avoid `live`, `deployed`, `production`, or `Operational` unless a live check was performed.

2. **Card pass**
   - Read internal/project cards as planning/design/proposal context, not automatically public evidence.
   - Build an evidence ledger per card: name, ID/type/date, evidence grade (`implementation`, `proposal`, `design intent`, `internal/private risk`), and draft impact.
   - Explicitly log conflicts between repo evidence, card language, and the user's latest directive.

3. **RawData/transcript pass**
   - Use `search_cards` for candidate discovery, then `find_in_card` for exact snippets before reading full transcripts.
   - Expect many FTS candidates to be false positives. Record zero-match probes too; they prevent future broad rereads.
   - Treat transcript snippets as context/provenance unless they are clearly public-safe and source-worthy.

4. **Draft reconciliation**
   - Do not finalize snippets until repo + card + transcript passes agree or conflicts are explicitly resolved by user directive.
   - Keep public snippet text separate from internal provenance notes.
   - If an existing public card contains overclaims but is a RichText/Published parent, prefer a `+AI` Draft proposal child rather than direct parent edits unless the user explicitly approves direct mutation.

## `+AI` proposal convention observed

For a RichText parent that needs a correction proposal:

- Create a `Parent+AI` Draft child rather than editing the parent directly.
- Include an italic opening provenance paragraph naming the target card and why the proposal exists.
- Include: `Summary of proposed correction`, `Proposal P-AI-1`, target card, current content quote, proposed replacement, rationale, and notes for human reviewer.
- Include authorship/provenance and `{{+tags|titled;title:Tags}}` / `{{+discussion|titled;title:Discussion}}` inclusions.
- Create `Parent+AI+tag` as a Pointer containing `ai_generated` when/if writing is approved.

## Wording pitfalls from the Magi/HERMES pass

- If the user corrects a relationship such as “AIRIS-like traces, not direct AIRIS traces,” encode the corrected phrasing immediately in draft/state and require downstream agents to use it.
- Older proposal cards may describe direct integration that the owner has superseded. Treat these as historical/proposal context, not controlling public wording.
- Avoid milestone labels (`M2/M3/M4`, Phase/PATCH labels) in public snippets when the user asks for technical differences. Translate milestones into features instead.
- Distinguish “current LLM/MCP runtime tooling” from “future Hyperon/MAGUS reasoning infrastructure.” Do not erase existing tool maturity; correct only the neuro-symbolic/Hyperon overclaim.
- Suppress local paths, private card paths/IDs, credential/admin details, internal strategy cards, and private meeting details from public wiki snippets.

## Verification pitfall

A resumed Claude Code session may output useful synthesis while also reporting path confusion (for example, saying a checkpoint directory does not exist even though Hermes wrote it). Treat child output as a report to verify, not as proof. Before updating state, spot-check the decisive claims with Hermes' direct MCP/file/git tools and record what was independently verified.
