# Hyperon Wiki card-by-card review loop

Session-derived reference for WS5-style public wiki finalization, where substantive Draft/Published cards are reviewed one at a time with Claude/Codex/Gemini plus Lake approval.

## Scope rules

- Prioritize substantive public cards of type `Draft`, `Published`, and their child/subcards.
- Index/navigation cards can be used as context and may receive cosmetic link/navigation fixes, but do not propose substantive rewrites to Index cards when their human authorship has already been verified.
- Deep Dive, Primer, Tutorial, Applications, Implementation Family, Ecosystem, Publication Map, and similar visible substantive cards deserve the main scrutiny; be flexible about effort by reader impact.
- Work one card family at a time. Do not continue to the next card until the current card has: source discovery, triad review, Lake feedback, final approved edit packet, write, and read-back verification.

## Review packet contents

For each card family, build a self-contained packet with:

1. target card name, type, ID, current raw/rendered content, and child/subcard list;
2. existing proposals/sidecars (`+AI`, `+proposal`, `+base`, `+provenance`, `+last_verified`) if present;
3. related cards, public publication/source cards, and local repository files needed to check claims;
4. prior editorial logs or checkpoint notes if relevant;
5. exact reviewer questions: broken links, dead anchors, unsupported claims, status maturity, public/private boundary, and suggested guideline lessons;
6. mode: read-only until Lake approves exact snippets.

Save packets and reviews under the workstream checkpoint directory so the loop survives context compaction.

## Source-veracity discipline

- Do not merely soften disputed claims. Investigate them against both wiki RawData/source cards and local repositories/reference folders.
- Treat model reviews as analyst reports, not evidence. Verify load-bearing claims directly with MCP/file/git tools before presenting a final edit packet.
- Distinguish evidence categories clearly:
  - running implementation / verified code surface;
  - adjacent component or lineage evidence;
  - design note / proposal;
  - historical aspiration;
  - planning discussion without a finalized plan;
  - not found in checked sources.
- Avoid `under development` unless there is current, concrete evidence. A design note, architecture synthesis, or chat question is not enough.

## Public prose rules for Draft/Published cards

- Keep `RawData` links and internal editorial pipeline terms out of public Draft/Published prose. Do not expose RawData cards as reader links.
- Link to public publication/source cards when they exist. If no public source card exists, name the source title in plain prose rather than linking RawData.
- Replace internal workflow phrases such as `RawData`, `raw-source archive`, `synthesis cards`, and `reader-facing publication cards` with public wording like `source materials`, `working drafts`, `recent related literature`, or `publication-card synthesis pending`.
- Do not broaden cleanup beyond the approved scope. If the user says broad public-reader sanitization is out of scope, record it as deferred rather than touching every provenance phrase.

## Link and status checks

- Primer/Tutorial/on-ramp links must target real, non-virtual cards. If a top-level Primer is virtual but an in-family Primer exists, link the in-family card.
- Manual TOCs require anchor verification: every `href="#fragment"` should have a matching raw/rendered `id="fragment"`.
- Recheck stale `wiki gap` claims. If a publication/source card now exists, replace the gap claim with the specific remaining gap, e.g. implementation source not located or synthesis pending.
- For implementation maturity, prefer explicit buckets: `Operational / verified`, `Adjacent / partially verified`, `Design-stage / proposal`, `Historical`, `Paused`, `Unverified`.

## Example: PLN Deep Dive lessons

The PLN Deep Dive pass produced these reusable patterns:

- Broken tutorial link should have pointed to the real in-family `PLN Primer`, not a missing sibling tutorial or a virtual top-level primer.
- `trueagi-io/PLN` local-rule `PLN.Derive` / `PLN.Query` was verified as an implementation surface, but FactorGraph PLN on MORK and MORK-native PLN backward chaining were design/proposal status after RawData and repo checks.
- PLN-ECAN integration had historical/Magi synthesis evidence, not proof of current Hyperon runtime integration.
- `PLN v1.0` evidence was only a planning question plus a promise of milestones, not a finalized milestone plan.
- Hyperon-miner existed as an adjacent PeTTa pattern miner, but runtime integration with production PLN was not verified.
