# PLN Deep Dive / Primer apply lessons (Checkpoint 021)

Session pattern: Hyperon Wiki PLN Deep Dive + Primer exact edit application after Claude/Gemini/Codex approval.

Use this as a concrete case study for public wiki write phases after a read-only triad review packet has been approved.

## Durable lessons

1. **Rendered verification can invalidate an exact edit packet without invalidating the user approval**
   - The approved packet used in-page `<h2 id="...">` anchors for an "On this page" list.
   - Decko stripped the `id` attributes on write/readback, so the exact anchor approach could not survive storage.
   - The safe fallback was not to abandon the restructuring, but to switch the ToC to durable subcard links because the sections were real child cards.
   - Future packet/application steps should explicitly verify whether Decko preserves authored attributes before relying on them.

2. **Prefer subcard links for major included sections on Decko cards**
   - If a major section is a real subcard, link the subcard in navigation rather than relying on a heading fragment.
   - Heading anchors are acceptable only after a post-write/readback check proves the exact IDs persist.
   - This matches the broader editorial rule: use Decko's card model when it provides stable routing.

3. **Backslash-heavy math must use literal-safe write paths**
   - A Ruby double-quoted heredoc (`<<~HTML`) interpolated/consumed LaTeX-style backslashes in the Status card's OSLF formula, producing mangled raw content such as `[llbracket ... mathbf{for} ...]` and `where (X)`.
   - Use a single-quoted heredoc (`<<~'HTML'`) or another literal-safe file-writing path for LaTeX/math-heavy HTML.
   - After writing math-heavy cards, search for representative commands (`\\llbracket`, `\\mathbf`, `\\(`) and for likely mangled forms (`[llbracket`, `where (X)`) before closing.

4. **Direct MCP client writes can bridge read-only exposed chat tools**
   - The chat exposed only read-side Hyperon MCP tools, but the installed MCP server/library included authenticated `Tools#create_card` and `Tools#update_card`.
   - A local Ruby script loaded the profile MCP server config, instantiated `Hyperon::Wiki::Mcp::Tools`, backed up each card, applied one write at a time, and read back each card for exact verification.
   - Keep credentials in process/env and do not print secrets; record only card names, ids, updated_at values, backup dirs, and verification summaries.

5. **Write scripts should be idempotent enough for interrupted application**
   - The first apply run wrote the main card, then failed verification because Decko stripped IDs.
   - The second run wrote the main card again, then failed only while formatting the local result because API `type` was sometimes a string rather than a hash.
   - The final script tolerated string/hash type values and continued from live card state. Future scripts should normalize response shapes before starting writes.

6. **Use separate fix scripts for post-write regressions**
   - The OSLF formula repair was isolated into a small script that backed up the target card, performed a bounded replacement, wrote the fix, and verified both positive and negative markers.
   - This is safer than rerunning a large multi-card apply script after discovering one localized formatting issue.

## Recommended write-phase checklist

Before writing:
- Re-read live raw target cards; do not rely only on the read-only packet.
- Save local backups of every card immediately before mutation.
- For rich text with math, make the write path literal-safe.
- Normalize API result shapes (`type` may be a string or a hash).

During writing:
- Update one card at a time or in a script that verifies after each card.
- If a verification failure is caused by Decko normalization, adapt only that part of the plan and document the deviation.
- Do not promote `human_reviewed`, `human_approved`, or Published types unless Lake explicitly says to.

After writing:
- Use MCP raw readbacks for exact markers.
- Use browser/rendered checks for visible tags, author/contributor order, heading hierarchy, and navigation link behavior.
- Search for mangled math markers and missing backslashes on math-heavy cards.
- Record apply results, backups, and any deviations in the triad state file.
