# Packet templates and patterns for triad review workflows

This reference captures reusable patterns from a multi-agent source-grounded wiki-ingestion workflow. Adapt names/paths to the current project.

## Directory shape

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

State should include at minimum:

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

## Claude packet skeleton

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

Return a structured response headed exactly:

```text
TRIAD_PACKET_NNN_<KIND>
```

Include:
1. `status`
2. `<task-specific sections>`
3. `source_notes`
4. `privacy_and_scope_screen`
5. `reviewer_focus`

## Constraints

- No external writes.
- Public text must not include private paths, secrets, credential card names, or unapproved links.
- Separate public snippets from internal provenance.
```

## Reviewer packet skeleton

```markdown
# TRIAD REVIEW PACKET NNN — Review <Claude output>

Mode: read-only adversarial review. Do not edit files. Do not write external systems.

## Draft/proposal to review

```text
logs/NNN_claude_result.md
```

## Known decisions and requirements

- User decision A.
- User decision B.
- Prohibited claims.
- Required labels.

## Review task

Return a structured response headed exactly:

```text
TRIAD_PACKET_NNN_CODEX_REVIEW
```

Include:
1. `verdict`: `approve`, `approve_with_notes`, or `changes_required`.
2. `blocking_fixes`: exact fixes needed before presenting to user.
3. `draft_a_review`, `draft_b_review`, ...
4. `safe_revised_snippets`: exact replacement snippets if not approve.
5. `presentation_to_user`: what is safe to present.
```

## Resolution packet skeleton

```markdown
# TRIAD RESOLUTION PACKET NNN — Apply reviewer fixes

Codex/Gemini reviewed:

```text
logs/NNN_codex_review.result.md
logs/NNN_gemini_review.result.md
```

Reviewer verdicts:
- Codex: changes_required
- Gemini: approve_with_notes

Apply the controlling fixes exactly:
1. ...
2. ...

Return a structured response headed exactly:

```text
TRIAD_PACKET_NNN_FINAL_DRAFTS
```

Include final snippets only; no new invention unless necessary to apply fixes.
```

## Codex non-interactive review command

Use stdin to avoid command-line length limits:

```bash
packet='/path/to/reviewer_packet.md'
out='/path/to/logs/codex_review.result.md'
jsonl='/path/to/logs/codex_review.stdout.jsonl'
err='/path/to/logs/codex_review.stderr.txt'

cat "$packet" | timeout 420s codex exec resume --all --skip-git-repo-check \
  --json -o "$out" <codex-session-id> - > "$jsonl" 2> "$err"
```

If starting a fresh review rather than resuming, use `codex exec --skip-git-repo-check --json -o "$out" -` and add `-s read-only` where supported.

## Claude CLI packet command pattern

Passing a long prompt as a shell argument may hit command-length limits. Prefer a short Python wrapper that reads packet text and invokes Claude, or use stdin if the CLI mode supports it in the current version. Always write stdout/stderr/result files.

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

## Public-draft safety checks

Before presenting final snippets, search the final draft file for:

- `production`, `deployed`, `live`, `powers <domain>` when liveness was not checked.
- Local paths like `E:/`, `/home/<user>`, `C:\Users\...`.
- Credential/password/token/key words.
- Internal card/archive paths that were not explicitly approved.
- Unwanted target names: e.g. reference/index cards, standalone entries, or other surfaces the user excluded.

The lesson is not “never use these words”; it is “only use them when source evidence or user approval justifies them.”

## User approval packet

End by presenting exact snippets and asking for:

```text
APPROVE
REVISE [Draft A/B/C] ...
HOLD [Draft A/B/C]
```

Do not perform writes until the user approves exact text.
