#!/usr/bin/env bash
set -euo pipefail

# DEPRECATED (2026-07-12) — HISTORICAL GEMINI CLI WRAPPER. DO NOT USE FOR NEW WORK.
#
# The `gemini` CLI path is dead for this profile. The Gemini reviewer lane is still
# conceptually "Gemini", but its transport is now the Antigravity CLI (`agy`).
# Use templates/antigravity-agy-worker.sh instead.
#
# This file is retained on purpose: it preserves the exact old invocation (flags,
# MCP allowlist, trust env) for rollback and for reading historical session lessons
# that reference these flags. agy has no --skip-trust and no
# --allowed-mcp-server-names equivalent; see the new worker for the mapping.
#
# Historical Gemini CLI OAuth worker for Hermes (deprecated).
# Historical: uses the local Gemini CLI OAuth account (~/.gemini), not GOOGLE_API_KEY/GEMINI_API_KEY.
# Usage:
#   printf 'task' | gemini-ultra-worker.sh [workdir]
#   gemini-ultra-worker.sh [workdir] 'task text'

WORKDIR="${1:-$PWD}"
if [[ $# -gt 0 ]]; then shift || true; fi

if [[ ! -d "$WORKDIR" ]]; then
  echo "gemini-ultra-worker: workdir does not exist: $WORKDIR" >&2
  exit 2
fi

PROMPT="${*:-}"
if [[ -z "$PROMPT" ]]; then
  PROMPT="$(cat)"
fi
if [[ -z "$PROMPT" ]]; then
  echo "gemini-ultra-worker: prompt required via stdin or args" >&2
  exit 2
fi

cd "$WORKDIR"

# Force subscription/OAuth path and avoid accidentally using metered API keys inherited from Hermes/.env.
unset GOOGLE_API_KEY GEMINI_API_KEY GOOGLE_GENAI_API_KEY
export GEMINI_CLI_TRUST_WORKSPACE=true
export NO_COLOR=1
export TERM="${TERM:-xterm-256color}"

# Set GEMINI_ALLOWED_MCP to a comma-separated allowlist when the worker needs local MCP tools.
# Use __none__ to suppress all configured MCP servers for fast/simple calls.
GEMINI_ALLOWED_MCP="${GEMINI_ALLOWED_MCP:-__none__}"

# Historical/deprecated Gemini CLI invocation preserved verbatim below.
exec gemini \
  --skip-trust \
  --allowed-mcp-server-names "$GEMINI_ALLOWED_MCP" \
  --output-format text \
  --prompt "$PROMPT"
