#!/usr/bin/env bash
set -euo pipefail

# Claude Max OAuth worker for Hermes.
# Uses the local Claude Code CLI OAuth account (~/.claude), not ANTHROPIC_API_KEY.
# Usage:
#   printf 'task' | claude-max-worker.sh [workdir]
#   claude-max-worker.sh [workdir] 'task text'

WORKDIR="${1:-$PWD}"
if [[ $# -gt 0 ]]; then shift || true; fi

if [[ ! -d "$WORKDIR" ]]; then
  echo "claude-max-worker: workdir does not exist: $WORKDIR" >&2
  exit 2
fi

PROMPT="${*:-}"
if [[ -z "$PROMPT" ]]; then
  PROMPT="$(cat)"
fi
if [[ -z "$PROMPT" ]]; then
  echo "claude-max-worker: prompt required via stdin or args" >&2
  exit 2
fi

cd "$WORKDIR"

# Force Claude Code OAuth path and avoid accidentally using metered Anthropic API keys inherited from Hermes/.env.
unset ANTHROPIC_API_KEY ANTHROPIC_TOKEN CLAUDE_CODE_OAUTH_TOKEN

exec claude -p "$PROMPT" \
  --allowedTools 'Read,Write,Edit,Bash' \
  --max-turns 12 \
  --output-format json
