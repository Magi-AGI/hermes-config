# Wiki editorial packet templates and write-gates

General-purpose wiki/content-editorial triad mechanics that apply across any wiki workstream (not
specific to Hyperon/PLN — see `references/hyperon-wiki-pln-mork-card-review-case-studies.md` for
that domain's worked examples, and
`references/magi-archive-workshop-readiness-program-coordination.md` for the umbrella workshop-
readiness program these often feed into).

## Directory shape and state file

```text
<triad-root>/
  state.json
  checkpoints/
    001_inventory_packet.md
    001_reviewer_packet.md
    001_resolution_packet.md
    002_source_pass_packet.md
    005_lake_review_drafts.md
  logs/
    001_claude_result.md
    001_codex_review.result.md
    001_gemini_review.result.md
    001_claude_resolution.result.md
```

`state.json` should carry at minimum a checkpoint counter, current status, and a per-checkpoint
record of packet paths, output paths, verdicts, and the next step:

```json
{
  "checkpoint_counter": 5,
  "current_status": "ready_for_user_review",
  "checkpoints": [
    {
      "id": 5,
      "status": "ready_for_user_review",
      "packets": {"draft_authoring": "checkpoints/005_...md"},
      "outputs": {"codex_review": "logs/005_codex_...md"},
      "verdicts": {"codex_review": "changes_required"},
      "next_step": "Ask user to approve/revise/hold exact snippets."
    }
  ]
}
```

## Packet skeletons

**Drafter packet:**

```markdown
# TRIAD PACKET NNN — <title>
Workstream: <name>
Mode: read-only / draft-authoring only. Do not edit repo files. Do not write external systems.

## Context
- Prior packet/result paths.
- Source artifacts.
- Accepted user decisions.
- Current blockers or reviewer comments.

## Required output
Return a structured response headed exactly: `TRIAD_PACKET_NNN_<KIND>`
Include: 1. status  2. <task-specific sections>  3. source_notes
4. privacy_and_scope_screen  5. reviewer_focus

## Constraints
- No external writes.
- Public text must not include private paths, secrets, credential card names, or unapproved links.
- Separate public snippets from internal provenance.
```

**Reviewer packet:**

```markdown
# TRIAD REVIEW PACKET NNN — Review <Claude output>
Mode: read-only adversarial review. Do not edit files. Do not write external systems.

## Draft/proposal to review
`logs/NNN_claude_result.md`

## Known decisions and requirements
- User decision A. / User decision B. / Prohibited claims. / Required labels.

## Review task
Return a structured response headed exactly: `TRIAD_PACKET_NNN_CODEX_REVIEW`
Include: 1. verdict (`approve` | `approve_with_notes` | `changes_required`)
2. blocking_fixes  3. draft_a_review, draft_b_review, ...
4. safe_revised_snippets  5. presentation_to_user
```

**Resolution packet:**

```markdown
# TRIAD RESOLUTION PACKET NNN — Apply reviewer fixes
Codex/Gemini reviewed: logs/NNN_codex_review.result.md, logs/NNN_gemini_review.result.md
Reviewer verdicts: Codex: changes_required | Gemini: approve_with_notes

Apply the controlling fixes exactly: 1. ...  2. ...

Return a structured response headed exactly: `TRIAD_PACKET_NNN_FINAL_DRAFTS`
Include final snippets only; no new invention unless necessary to apply fixes.
```

## CLI transport patterns for these packets

Codex non-interactive review via stdin (avoids command-length limits):

```bash
packet='/path/to/reviewer_packet.md'
out='/path/to/logs/codex_review.result.md'
jsonl='/path/to/logs/codex_review.stdout.jsonl'
err='/path/to/logs/codex_review.stderr.txt'

cat "$packet" | timeout 420s codex exec resume --all --skip-git-repo-check \
  --json -o "$out" <codex-session-id> - > "$jsonl" 2> "$err"
```

For a fresh review rather than a resume: `codex exec --skip-git-repo-check --json -o "$out" -`,
adding `-s read-only` where supported.

For the Claude CLI, avoid passing a long prompt as a shell argument (command-length limits);
prefer a short Python wrapper that reads packet text from a file and invokes the CLI, writing
stdout/stderr/result to separate files:

```python
from pathlib import Path
import subprocess, json

base = Path(r"C:\path\to\triad")
packet = base / "checkpoints" / "005_packet.md"
logdir = base / "logs"
prompt = packet.read_text(encoding="utf-8")

cmd = [
    "claude", "-p", "--resume", "<claude-session-id>",
    "--add-dir", str(base), "--output-format", "json", prompt,
]
cp = subprocess.run(cmd, text=True, capture_output=True, timeout=580)
(logdir / "005_claude.stdout.json").write_text(cp.stdout, encoding="utf-8")
(logdir / "005_claude.stderr.txt").write_text(cp.stderr, encoding="utf-8")
try:
    data = json.loads(cp.stdout)
    result = data.get("result") or data.get("message") or cp.stdout
except Exception:
    result = cp.stdout
(logdir / "005_claude.result.md").write_text(result, encoding="utf-8")
```

## Public-draft safety screen

Before presenting final snippets, search the draft for: `production`, `deployed`, `live`,
`powers <domain>` when liveness was never actually checked; local paths (`E:/`, `/home/<user>`,
`C:\Users\...`); credential/password/token/key words; internal card/archive paths not explicitly
approved; and any target name the user excluded (reference/index cards, standalone entries, other
excluded surfaces). The lesson isn't "never use these words" — it's "only use them when source
evidence or explicit user approval justifies them."

End with an explicit user approval gate — do not write until approved:

```text
APPROVE
REVISE [Draft A/B/C] ...
HOLD [Draft A/B/C]
```

## `+AI` proposal convention (for correcting a RichText/Published parent)

Prefer a `Parent+AI` Draft child over editing a RichText/Published parent directly, unless the user
explicitly approves direct mutation. Include: an italic opening provenance paragraph naming the
target card and why the proposal exists; `Summary of proposed correction`; `Proposal P-AI-1` with
target card, current-content quote, proposed replacement, rationale, and notes for the human
reviewer; authorship/provenance; and `{{+tags|...}}`/`{{+discussion|...}}` inclusions. Create
`Parent+AI+tag` as a Pointer containing `ai_generated` only once/if writing is approved.

## Repo-first / card-pass / transcript-pass triangulation

For a source-grounded wiki workflow that must triangulate public repos, internal cards, and
RawData/transcripts:

1. **Repo-first pass:** classify public repos and pin source evidence with commit SHAs; use
   conservative maturity language (`Implementation-backed` for source-confirmed tooling — avoid
   `live`, `deployed`, `production`, `Operational` unless a live check was actually performed).
2. **Card pass:** read internal/project cards as planning/design/proposal context, not automatic
   public evidence; build an evidence ledger per card (name, ID/type/date, evidence grade, draft
   impact); explicitly log conflicts between repo evidence, card language, and the user's latest
   directive.
3. **RawData/transcript pass:** use `search_cards` for candidate discovery, then `find_in_card` for
   exact snippets before reading full transcripts — expect many false positives from full-text
   search, and record zero-match probes too so future passes don't re-run them. Treat transcript
   snippets as context/provenance only, not automatically public-safe.
4. **Draft reconciliation:** don't finalize snippets until repo + card + transcript passes agree or
   conflicts are explicitly resolved by user directive; keep public snippet text separate from
   internal provenance notes.

Wording pitfalls from this class of pass: if the user corrects a relationship (e.g. "X-like traces,
not direct X traces"), encode the corrected phrasing immediately and require downstream agents to
use it; treat older proposal cards describing since-superseded direct integration as historical/
proposal context, not controlling public wording; avoid internal milestone labels (`M2/M3/M4`,
Phase/PATCH) in public snippets when the user asks for technical differences — translate milestones
into features instead; distinguish "current tooling" from "future/aspirational infrastructure"
without erasing existing tool maturity; suppress local paths, private card paths/IDs, credential/
admin details, internal strategy cards, and private meeting details from public snippets.

**Verification pitfall:** a resumed session may output useful synthesis while also reporting path
confusion (e.g. claiming a checkpoint directory doesn't exist even though it was actually written).
Treat child/session output as a report to verify, not proof — spot-check the decisive claims with
direct MCP/file/git tools before updating state, and record what was independently verified.

## Read-only-first / write-gate split

When a handoff combines non-mutating research/drafting with later mutating publication (card
create/update, TOC edits), especially one with explicit stop lines ("do Task A/B, report before
Task C"):

1. **Read-only/draft phase first.** Dispatch the drafter with read-only tools/profile/access and
   ask for exact card bodies plus an exact TOC-patch proposal. Do not include broad writer
   authority or bypass-permissions modes just to do reconnaissance and author draft text.
2. **Independent verification.** Read back the local packet/card bodies, check protected-card
   guardrails, ensure required sections are present, and spot-check load-bearing claims against
   primary sources.
3. **Write phase second**, only after exact bodies exist and the user has approved the mutating
   scope (or a foreground approval prompt is actually available). Keep this packet narrow: named
   target cards, exact type, exact body, exact TOC insertion, no restructuring.
4. **Consent-gate handling.** If the runtime returns a consent gate with explicit no-retry language,
   treat it as an approval boundary, not a tool failure to route around — stop, report the exact
   gated action, and let a later user message start a fresh attempt rather than silently retrying
   in the same blocked turn.
5. **Long-running print-mode hygiene.** A CLI in print mode may leave stdout/stderr empty until it
   exits even while doing real MCP/wiki writes — poll/read-only-check external targets before
   concluding it's stuck; a card can be created before the final JSON report appears.
6. **Interrupted-run recovery.** If the app/backend interrupts mid-run, check current process state,
   local output files, and target wiki readbacks before rerunning — the previous attempt may have
   partially or fully completed.
7. **Stop-line preservation.** If the handoff says stop before a later task, write/verification
   packets should carry an explicit "do not touch <later task>" line, and final reporting should
   verify the later-task target remains absent/untouched.

Post-write verification checklist: new/updated cards read back via MCP with expected type and
status line; TOC contains only the intended link additions, no restructuring; protected source
cards retain their prior `updated_at`/status (no evidence of mutation by this run); parent draft
status unchanged unless promotion was explicitly authorized; later-task output card remains absent/
untouched; final CLI JSON/result saved when available; reviewer lanes not run before a required stop
point are reported as `no_verdict`, not approval.

This split matters because it lets a team complete source-grounded reconnaissance and prepare
reviewable exact snippets without prematurely asking for broad live-write consent, and it makes
user approval more legible — the user approves a concrete card body and a concrete TOC delta, not
an open-ended writer session.
